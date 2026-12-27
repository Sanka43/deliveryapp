import {Timestamp, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {onDocumentUpdated} from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";
import {assertAdmin} from "./adminAuth";
import {loadOfflineRiders, sendPeakPush} from "./peakAlerts";
import {RiderLocale} from "./riderMessages";
import {
  CONVERSION_WINDOW_MIN,
  RiderAlertCandidate,
  ZONE_FRESH_MIN,
  ZoneStatRow,
  isConversion,
  nearbyPeakZones,
  parseManualBroadcast,
  peakAlertText,
  planManualBroadcast,
  readPeakConfig,
  summarizePeakLogs,
} from "./peakAlertsLogic";

/**
 * Peak alerts Phase 2:
 *  - getNearbyPeakZones   (approved rider) fresh peak cells near the rider.
 *    zone_stats stays admin-read in rules; a callable only reveals cells
 *    near the caller, so riders can't scrape the whole demand map.
 *  - getPeakAlertStats    (admin) today / 7-day sends + 30-min conversion.
 *  - sendManualPeakAlert  (admin) area broadcast, audited source:'manual'.
 *  - onRiderOnlinePeakConversion  stamps wentOnlineAt on the rider's last
 *    alert log when they go online within 30 min of it.
 */
const REGION = "asia-south1";
const NEARBY_MAX_KM = 15;

function toMs(v: unknown): number | undefined {
  return v instanceof Timestamp ? v.toMillis() : undefined;
}

export const getNearbyPeakZones = onCall({region: REGION}, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  const db = getFirestore();
  const riderSnap = await db.collection("riders").doc(request.auth.uid).get();
  const rider = riderSnap.data();
  const status = String(rider?.status ?? "").toLowerCase();
  if (!rider || (status !== "approved" && status !== "active")) {
    throw new HttpsError("permission-denied", "Approved riders only.");
  }
  const d = (request.data ?? {}) as Record<string, unknown>;
  let lat = Number(d.lat);
  let lng = Number(d.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    lat = Number(rider.latitude ?? rider.currentLocation?.latitude);
    lng = Number(rider.longitude ?? rider.currentLocation?.longitude);
  }
  const nowMs = Date.now();
  const snap = await db.collection("zone_stats").where("peak", "==", true).get();
  const rows: ZoneStatRow[] = snap.docs.map((doc) => {
    const z = doc.data();
    return {
      cellId: doc.id,
      centerLat: Number(z.centerLat),
      centerLng: Number(z.centerLng),
      demand: Number(z.demand) || 0,
      supply: Number(z.supply) || 0,
      ratio: Number(z.ratio) || 0,
      peak: z.peak === true,
      label: typeof z.label === "string" ? z.label : null,
      updatedAtMs: toMs(z.updatedAt) ?? 0,
    };
  });
  const zones = nearbyPeakZones(rows, lat, lng, nowMs, NEARBY_MAX_KM, 10);
  return {zones, freshMin: ZONE_FRESH_MIN};
});

export const getPeakAlertStats = onCall({region: REGION}, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  await assertAdmin(request.auth.uid);
  const nowMs = Date.now();
  const since = Timestamp.fromMillis(nowMs - 8 * 86_400_000);
  const snap = await getFirestore().collection("peak_alert_logs")
    .where("sentAt", ">=", since).get();
  const logs = snap.docs.map((doc) => {
    const l = doc.data();
    return {
      riderId: String(l.riderId ?? ""),
      source: typeof l.source === "string" ? l.source : "auto",
      sentAtMs: toMs(l.sentAt) ?? 0,
      wentOnlineAtMs: toMs(l.wentOnlineAt),
    };
  }).filter((l) => l.sentAtMs > 0);
  return {...summarizePeakLogs(logs, nowMs), conversionWindowMin: CONVERSION_WINDOW_MIN};
});

export const sendManualPeakAlert = onCall(
  {region: REGION, timeoutSeconds: 240},
  async (request) => {
    if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
    await assertAdmin(request.auth.uid);
    const db = getFirestore();
    const cfg = readPeakConfig((await db.collection("platform_config").doc("peak_alerts").get()).data());
    let input;
    try {
      input = parseManualBroadcast(request.data, cfg);
    } catch (e) {
      throw new HttpsError("invalid-argument", (e as Error).message);
    }
    const nowMs = Date.now();
    const riders = await loadOfflineRiders();
    const plan = planManualBroadcast(riders, input, nowMs, cfg);
    const byId = new Map(riders.map((r) => [
      r.riderId, r as RiderAlertCandidate & {_token: string; _locale?: RiderLocale},
    ]));
    // Admin-typed title/body go out as typed; the default text follows each rider's locale.
    const textFor = (locale: RiderLocale | undefined) => {
      const base = peakAlertText(input.label, locale ?? "en");
      return {title: input.title ?? base.title, body: input.body ?? base.body};
    };
    const zoneId = `manual_${nowMs}`;
    let sent = 0;
    let failed = 0;
    for (const p of plan) {
      const r = byId.get(p.riderId)!;
      const text = textFor(r._locale);
      const ok = await sendPeakPush({
        rider: r, token: r._token, text, zoneId, lat: input.lat, lng: input.lng, nowMs,
        log: {
          source: "manual",
          sentBy: request.auth.uid,
          label: input.label ?? null,
          title: text.title,
          distanceKm: Math.round(p.distanceKm * 100) / 100,
          radiusKm: input.radiusKm,
        },
      });
      if (ok) sent += 1;
      else failed += 1;
    }
    logger.info("manual peak broadcast", {by: request.auth.uid, zoneId, eligible: plan.length, sent, failed});
    return {zoneId, eligible: plan.length, sent, failed};
  },
);

export const onRiderOnlinePeakConversion = onDocumentUpdated(
  {document: "riders/{riderId}", region: REGION},
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after || before.online === true || after.online !== true) return;
    const riderId = event.params.riderId;
    const db = getFirestore();
    const state = (await db.collection("peak_alert_state").doc(riderId).get()).data();
    const sentAtMs = toMs(state?.lastSentAt);
    const logId = typeof state?.lastLogId === "string" ? state.lastLogId : "";
    const nowMs = Date.now();
    if (!logId || sentAtMs === undefined || !isConversion(sentAtMs, nowMs)) return;
    const ref = db.collection("peak_alert_logs").doc(logId);
    await db.runTransaction(async (tx) => {
      const log = await tx.get(ref);
      if (!log.exists || log.data()?.wentOnlineAt) return;
      tx.update(ref, {
        wentOnlineAt: Timestamp.fromMillis(nowMs),
        minutesToOnline: Math.round((nowMs - sentAtMs) / 6000) / 10,
      });
    });
  },
);
