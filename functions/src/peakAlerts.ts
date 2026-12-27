import {Timestamp, getFirestore} from "firebase-admin/firestore";
import {getMessaging} from "firebase-admin/messaging";
import {onSchedule} from "firebase-functions/v2/scheduler";
import * as logger from "firebase-functions/logger";
import {pickLocale, RiderLocale} from "./riderMessages";
import {
  CellStat,
  GeoItem,
  RiderAlertCandidate,
  computeCellStats,
  nextRiderState,
  peakAlertText,
  planAlerts,
  readPeakConfig,
} from "./peakAlertsLogic";

/**
 * Peak-hour alerts for offline riders (Phase 1).
 *
 * Every 5 min: bucket recent demand (new trips, no-driver cancels, orders
 * waiting for a rider) and online supply into ~2 km cells; cells with
 * demand/supply >= threshold are "peak". Nearby offline, approved riders
 * (not on cash hold, not opted out) get one FCM nudge, rate-limited by
 * cooldown + daily cap and silenced in quiet hours.
 *
 * Firestore:
 *   platform_config/peak_alerts   – config (defaults in peakAlertsLogic.ts)
 *   zone_stats/{cellId}           – latest per-cell stats (server-only)
 *   peak_alert_state/{riderId}    – cooldown/daily counters (server-only)
 *   peak_alert_logs/{autoId}      – one row per send (server-only)
 */
const REGION = "asia-south1";

function coord(v: unknown): number {
  if (v === null || v === undefined || v === "") return NaN;
  const n = Number(v);
  return Number.isFinite(n) && n !== 0 ? n : NaN;
}

function shortLabel(address: unknown): string | undefined {
  const s = String(address ?? "").split(",")[0]?.trim();
  if (!s || s.length > 40 || s.toLowerCase() === "sri lanka") return undefined;
  return s;
}

async function loadDemand(sinceTs: Timestamp): Promise<GeoItem[]> {
  const db = getFirestore();
  const seen = new Set<string>();
  const out: GeoItem[] = [];
  const addTrip = (doc: FirebaseFirestore.QueryDocumentSnapshot) => {
    if (seen.has(`t/${doc.id}`)) return;
    seen.add(`t/${doc.id}`);
    const p = doc.data().pickup as {lat?: unknown; lng?: unknown; address?: unknown} | undefined;
    out.push({lat: coord(p?.lat), lng: coord(p?.lng), label: shortLabel(p?.address)});
  };
  const [newTrips, cancelledTrips, openOrders, newOrders] = await Promise.all([
    db.collection("trips").where("createdAt", ">=", sinceTs).get(),
    db.collection("trips").where("cancelledAt", ">=", sinceTs).get(),
    db.collection("orders").where("status", "==", "ready")
      .where("openForRiders", "==", true).get(),
    db.collection("orders").where("createdAt", ">=", sinceTs).get(),
  ]);
  newTrips.docs.forEach(addTrip);
  cancelledTrips.docs
    .filter((d) => d.data().cancelReason === "no_driver_found")
    .forEach(addTrip);
  const addOrder = (doc: FirebaseFirestore.QueryDocumentSnapshot) => {
    const d = doc.data();
    if (seen.has(`o/${doc.id}`)) return;
    if (String(d.fulfillmentMode ?? "delivery") === "selfPickup") return;
    if (String(d.assignedRiderId ?? d.riderId ?? "").trim()) return;
    seen.add(`o/${doc.id}`);
    out.push({lat: coord(d.pickupLatitude), lng: coord(d.pickupLongitude)});
  };
  openOrders.docs.forEach(addOrder);
  newOrders.docs.forEach(addOrder);
  return out;
}

async function loadSupply(): Promise<GeoItem[]> {
  const snap = await getFirestore().collection("rider_locations")
    .where("online", "==", true).get();
  return snap.docs.map((d) => ({lat: coord(d.data().latitude), lng: coord(d.data().longitude)}));
}

export async function loadOfflineRiders(): Promise<RiderAlertCandidate[]> {
  const db = getFirestore();
  const snap = await db.collection("riders")
    .where("status", "in", ["approved", "active"]).get();
  const riders = snap.docs.filter((d) => d.data().online !== true);
  if (riders.length === 0) return [];
  const stateRefs = riders.map((d) => db.collection("peak_alert_state").doc(d.id));
  const states = new Map<string, FirebaseFirestore.DocumentData>();
  for (let i = 0; i < stateRefs.length; i += 300) {
    const got = await db.getAll(...stateRefs.slice(i, i + 300));
    for (const s of got) if (s.exists) states.set(s.id, s.data() ?? {});
  }
  return riders.map((doc) => {
    const d = doc.data();
    const loc = d.currentLocation as {latitude?: number; longitude?: number} | undefined;
    const s = states.get(doc.id);
    const last = s?.lastSentAt;
    return {
      riderId: doc.id,
      lat: Number.isFinite(coord(d.latitude)) ? coord(d.latitude) : coord(loc?.latitude),
      lng: Number.isFinite(coord(d.longitude)) ? coord(d.longitude) : coord(loc?.longitude),
      online: false,
      status: String(d.status ?? ""),
      cashHoldActive: d.cashHoldActive === true,
      peakAlertsEnabled: d.peakAlertsEnabled !== false,
      hasToken: String(d.fcmToken ?? "").trim().length > 0,
      lastSentAtMs: last instanceof Timestamp ? last.toMillis() : undefined,
      dayKey: typeof s?.dayKey === "string" ? s.dayKey : undefined,
      dayCount: typeof s?.dayCount === "number" ? s.dayCount : undefined,
      _token: String(d.fcmToken ?? "").trim(),
      _locale: pickLocale(d),
    } as RiderAlertCandidate & {_token: string; _locale: RiderLocale};
  });
}

async function writeZoneStats(stats: CellStat[], nowMs: number): Promise<void> {
  const db = getFirestore();
  const at = Timestamp.fromMillis(nowMs);
  const top = stats.slice(0, 400);
  for (let i = 0; i < top.length; i += 400) {
    const batch = db.batch();
    for (const s of top.slice(i, i + 400)) {
      batch.set(db.collection("zone_stats").doc(s.cell.id), {
        cellId: s.cell.id,
        centerLat: s.cell.centerLat,
        centerLng: s.cell.centerLng,
        demand: s.demand,
        supply: s.supply,
        ratio: Math.round(s.ratio * 100) / 100,
        peak: s.peak,
        label: s.label ?? null,
        updatedAt: at,
      });
    }
    await batch.commit();
  }
}

/**
 * Sends one peak_alert push, then records per-rider state (cooldown, daily
 * count, lastLogId for conversion tracking) and a peak_alert_logs row.
 */
export async function sendPeakPush(args: {
  rider: {riderId: string; dayKey?: string; dayCount?: number};
  token: string;
  text: {title: string; body: string};
  zoneId: string;
  lat: number;
  lng: number;
  nowMs: number;
  log: Record<string, unknown>;
}): Promise<boolean> {
  const db = getFirestore();
  const {rider, text, zoneId} = args;
  try {
    await getMessaging().send({
      token: args.token,
      notification: {title: text.title, body: text.body},
      data: {
        type: "peak_alert",
        zoneId,
        lat: String(args.lat),
        lng: String(args.lng),
        title: text.title,
        body: text.body,
      },
      android: {priority: "high"},
      apns: {payload: {aps: {sound: "default"}}},
    });
  } catch (err) {
    logger.warn("peak alert FCM failed", {err, riderId: rider.riderId, zoneId});
    return false;
  }
  const next = nextRiderState(rider, args.nowMs);
  const logRef = db.collection("peak_alert_logs").doc();
  const batch = db.batch();
  batch.set(db.collection("peak_alert_state").doc(rider.riderId), {
    lastSentAt: Timestamp.fromMillis(next.lastSentAtMs),
    dayKey: next.dayKey,
    dayCount: next.dayCount,
    lastZoneId: zoneId,
    lastLogId: logRef.id,
  });
  batch.set(logRef, {
    riderId: rider.riderId,
    zoneId,
    ...args.log,
    sentAt: Timestamp.fromMillis(args.nowMs),
  });
  try {
    await batch.commit();
  } catch (err) {
    logger.error("peak alert sent but log/state write failed", {err, riderId: rider.riderId});
  }
  return true;
}

export async function runPeakAlerts(nowMs: number = Date.now()): Promise<{
  cells: number; peakCells: number; sent: number; failed: number;
}> {
  const db = getFirestore();
  const cfgSnap = await db.collection("platform_config").doc("peak_alerts").get();
  const cfg = readPeakConfig(cfgSnap.data());
  if (!cfg.enabled) return {cells: 0, peakCells: 0, sent: 0, failed: 0};

  const since = Timestamp.fromMillis(nowMs - cfg.windowMin * 60_000);
  const [demand, supply] = await Promise.all([loadDemand(since), loadSupply()]);
  const stats = computeCellStats(demand, supply, cfg);
  await writeZoneStats(stats, nowMs);
  const peaks = stats.filter((s) => s.peak);
  if (peaks.length === 0) return {cells: stats.length, peakCells: 0, sent: 0, failed: 0};

  const riders = await loadOfflineRiders();
  const plan = planAlerts(riders, peaks, nowMs, cfg);
  const tokenOf = new Map(riders.map((r) => [r.riderId, (r as RiderAlertCandidate & {_token: string})._token]));
  const localeOf = new Map(riders.map((r) => [r.riderId, (r as RiderAlertCandidate & {_locale: RiderLocale})._locale]));
  const stateOf = new Map(riders.map((r) => [r.riderId, r]));

  let sent = 0;
  let failed = 0;
  for (const p of plan) {
    const ok = await sendPeakPush({
      rider: stateOf.get(p.riderId) ?? {riderId: p.riderId},
      token: tokenOf.get(p.riderId) ?? "",
      text: peakAlertText(p.cell.label, localeOf.get(p.riderId) ?? "en"),
      zoneId: p.cell.cell.id,
      lat: p.cell.cell.centerLat,
      lng: p.cell.cell.centerLng,
      nowMs,
      log: {
        source: "auto",
        distanceKm: Math.round(p.distanceKm * 100) / 100,
        demand: p.cell.demand,
        supply: p.cell.supply,
        ratio: Math.round(p.cell.ratio * 100) / 100,
      },
    });
    if (ok) sent += 1;
    else failed += 1;
  }
  return {cells: stats.length, peakCells: peaks.length, sent, failed};
}

export const sendPeakAlerts = onSchedule(
  {schedule: "every 5 minutes", region: REGION, timeZone: "Asia/Colombo", timeoutSeconds: 240},
  async () => {
    const r = await runPeakAlerts();
    logger.info("peak alerts run", r);
  },
);
