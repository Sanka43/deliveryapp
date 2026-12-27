/**
 * Pure logic for peak-hour alerts to offline riders (no Firestore here so it
 * is unit-testable). The scheduled job in peakAlerts.ts feeds it data.
 *
 * Cells: a fixed lat/lng grid of CELL_DEG degrees (~2.2 km in Sri Lanka).
 */
import {haversineKm} from "./rideFare";
import {RiderLocale, riderText} from "./riderMessages";

export const CELL_DEG = 0.02;
export const COLOMBO_OFFSET_MIN = 330; // UTC+05:30, no DST

export interface PeakAlertConfig {
  enabled: boolean;
  /** demand / max(supply, 1) must reach this. */
  threshold: number;
  /** Minimum absolute demand before a cell can be peak. */
  minDemand: number;
  /** Offline riders within this distance of the cell centre are targeted. */
  radiusKm: number;
  cooldownMin: number;
  dailyCap: number;
  /** Local (Asia/Colombo) hours; quiet if hour >= start or hour < end. */
  quietStartHour: number;
  quietEndHour: number;
  /** Demand look-back window. */
  windowMin: number;
  /** Safety cap on pushes per run. */
  maxSendsPerRun: number;
}

export const DEFAULT_PEAK_CONFIG: PeakAlertConfig = {
  enabled: true,
  threshold: 2,
  minDemand: 3,
  radiusKm: 5,
  cooldownMin: 45,
  dailyCap: 4,
  quietStartHour: 23,
  quietEndHour: 6,
  windowMin: 15,
  maxSendsPerRun: 300,
};

function num(raw: unknown, fallback: number, min: number, max: number): number {
  const n = Number(raw);
  if (raw === null || raw === undefined || raw === "" || !Number.isFinite(n)) {
    return fallback;
  }
  if (n < min || n > max) return fallback;
  return n;
}

/** Merges a Firestore config doc over the defaults, rejecting bad values. */
export function readPeakConfig(raw: Record<string, unknown> | undefined): PeakAlertConfig {
  const d = DEFAULT_PEAK_CONFIG;
  const r = raw ?? {};
  return {
    enabled: r.enabled === false ? false : true,
    threshold: num(r.threshold, d.threshold, 0.1, 100),
    minDemand: Math.round(num(r.minDemand, d.minDemand, 1, 1000)),
    radiusKm: num(r.radiusKm, d.radiusKm, 0.5, 50),
    cooldownMin: num(r.cooldownMin, d.cooldownMin, 0, 24 * 60),
    dailyCap: Math.round(num(r.dailyCap, d.dailyCap, 0, 50)),
    quietStartHour: Math.round(num(r.quietStartHour, d.quietStartHour, 0, 23)),
    quietEndHour: Math.round(num(r.quietEndHour, d.quietEndHour, 0, 23)),
    windowMin: num(r.windowMin, d.windowMin, 1, 180),
    maxSendsPerRun: Math.round(num(r.maxSendsPerRun, d.maxSendsPerRun, 1, 5000)),
  };
}

export interface CellId {
  id: string;
  latIdx: number;
  lngIdx: number;
  centerLat: number;
  centerLng: number;
}

export function cellFor(lat: number, lng: number): CellId {
  const latIdx = Math.floor(lat / CELL_DEG);
  const lngIdx = Math.floor(lng / CELL_DEG);
  return {
    id: `c_${latIdx}_${lngIdx}`,
    latIdx,
    lngIdx,
    centerLat: (latIdx + 0.5) * CELL_DEG,
    centerLng: (lngIdx + 0.5) * CELL_DEG,
  };
}

export interface GeoItem {
  lat: number;
  lng: number;
  /** Optional human label (pickup area) used in the push text. */
  label?: string;
}

export interface CellStat {
  cell: CellId;
  demand: number;
  supply: number;
  ratio: number;
  peak: boolean;
  label?: string;
}

const validPoint = (p: GeoItem) =>
  Number.isFinite(p.lat) && Number.isFinite(p.lng) && !(p.lat === 0 && p.lng === 0);

/**
 * Buckets demand and online supply into cells. A cell is peak when
 * demand >= minDemand and demand / max(supply, 1) >= threshold.
 */
export function computeCellStats(
  demand: GeoItem[],
  supply: GeoItem[],
  cfg: Pick<PeakAlertConfig, "threshold" | "minDemand">,
): CellStat[] {
  const map = new Map<string, {cell: CellId; demand: number; supply: number; labels: Map<string, number>}>();
  const get = (p: GeoItem) => {
    const cell = cellFor(p.lat, p.lng);
    let e = map.get(cell.id);
    if (!e) {
      e = {cell, demand: 0, supply: 0, labels: new Map()};
      map.set(cell.id, e);
    }
    return e;
  };
  for (const p of demand) {
    if (!validPoint(p)) continue;
    const e = get(p);
    e.demand += 1;
    const l = p.label?.trim();
    if (l) e.labels.set(l, (e.labels.get(l) ?? 0) + 1);
  }
  for (const p of supply) {
    if (!validPoint(p)) continue;
    const cell = cellFor(p.lat, p.lng);
    const e = map.get(cell.id);
    if (e) e.supply += 1; // supply-only cells are never peak; skip them
  }
  const out: CellStat[] = [];
  for (const e of map.values()) {
    const ratio = e.demand / Math.max(e.supply, 1);
    let label: string | undefined;
    let best = 0;
    for (const [l, n] of e.labels) {
      if (n > best) {
        best = n;
        label = l;
      }
    }
    out.push({
      cell: e.cell,
      demand: e.demand,
      supply: e.supply,
      ratio,
      peak: e.demand >= cfg.minDemand && ratio >= cfg.threshold,
      label,
    });
  }
  return out.sort((a, b) => b.ratio - a.ratio || b.demand - a.demand);
}

/** Local Asia/Colombo hour (0-23) and day key (YYYY-MM-DD). */
export function colomboClock(nowMs: number): {hour: number; dayKey: string} {
  const d = new Date(nowMs + COLOMBO_OFFSET_MIN * 60_000);
  return {hour: d.getUTCHours(), dayKey: d.toISOString().slice(0, 10)};
}

export function isQuietHour(
  nowMs: number,
  cfg: Pick<PeakAlertConfig, "quietStartHour" | "quietEndHour">,
): boolean {
  const {hour} = colomboClock(nowMs);
  const s = cfg.quietStartHour;
  const e = cfg.quietEndHour;
  if (s === e) return false;
  return s < e ? hour >= s && hour < e : hour >= s || hour < e;
}

export interface RiderAlertCandidate {
  riderId: string;
  lat: number;
  lng: number;
  online: boolean;
  status: string;
  cashHoldActive: boolean;
  peakAlertsEnabled: boolean;
  hasToken: boolean;
  /** Per-rider send state. */
  lastSentAtMs?: number;
  dayKey?: string;
  dayCount?: number;
}

export type SkipReason =
  | "online" | "not_approved" | "cash_hold" | "opted_out" | "no_token"
  | "no_location" | "too_far" | "cooldown" | "daily_cap";

/** Why a rider should not get an alert for this cell, or null if eligible. */
export function skipReason(
  r: RiderAlertCandidate,
  cell: CellId,
  nowMs: number,
  cfg: Pick<PeakAlertConfig, "radiusKm" | "cooldownMin" | "dailyCap">,
): SkipReason | null {
  if (r.online) return "online";
  const st = r.status.trim().toLowerCase();
  if (st !== "approved" && st !== "active") return "not_approved";
  if (r.cashHoldActive) return "cash_hold";
  if (!r.peakAlertsEnabled) return "opted_out";
  if (!r.hasToken) return "no_token";
  if (!validPoint({lat: r.lat, lng: r.lng})) return "no_location";
  if (haversineKm(r.lat, r.lng, cell.centerLat, cell.centerLng) > cfg.radiusKm) {
    return "too_far";
  }
  if (r.lastSentAtMs !== undefined && nowMs - r.lastSentAtMs < cfg.cooldownMin * 60_000) {
    return "cooldown";
  }
  const {dayKey} = colomboClock(nowMs);
  if (r.dayKey === dayKey && (r.dayCount ?? 0) >= cfg.dailyCap) return "daily_cap";
  return null;
}

export interface PlannedAlert {
  riderId: string;
  cell: CellStat;
  distanceKm: number;
}

/**
 * Assigns each eligible rider to at most one peak cell (the nearest), up to
 * maxSendsPerRun. Peak cells should be pre-filtered/sorted by caller.
 */
export function planAlerts(
  riders: RiderAlertCandidate[],
  peakCells: CellStat[],
  nowMs: number,
  cfg: PeakAlertConfig,
): PlannedAlert[] {
  if (!cfg.enabled || isQuietHour(nowMs, cfg)) return [];
  const out: PlannedAlert[] = [];
  for (const r of riders) {
    let best: PlannedAlert | null = null;
    for (const c of peakCells) {
      if (!c.peak) continue;
      if (skipReason(r, c.cell, nowMs, cfg) !== null) continue;
      const d = haversineKm(r.lat, r.lng, c.cell.centerLat, c.cell.centerLng);
      if (!best || d < best.distanceKm) best = {riderId: r.riderId, cell: c, distanceKm: d};
    }
    if (best) out.push(best);
  }
  out.sort((a, b) => a.distanceKm - b.distanceKm);
  return out.slice(0, cfg.maxSendsPerRun);
}

/** Next per-rider state after a send. */
export function nextRiderState(
  prev: {dayKey?: string; dayCount?: number},
  nowMs: number,
): {lastSentAtMs: number; dayKey: string; dayCount: number} {
  const {dayKey} = colomboClock(nowMs);
  const dayCount = prev.dayKey === dayKey ? (prev.dayCount ?? 0) + 1 : 1;
  return {lastSentAtMs: nowMs, dayKey, dayCount};
}

export function peakAlertText(
  label: string | undefined,
  locale: RiderLocale = "en",
): {title: string; body: string} {
  const area = label?.trim() ? label.trim() : riderText("peak.area_default", locale);
  return {
    title: riderText("peak.title", locale, {area}),
    body: riderText("peak.body", locale),
  };
}

// ---------------------------------------------------------------------------
// Phase 2: rider-facing nearby zones, admin stats/conversion, manual broadcast
// ---------------------------------------------------------------------------

/** A rider counts as "converted" if they go online within this window. */
export const CONVERSION_WINDOW_MIN = 30;
/** zone_stats older than this are ignored by the rider app. */
export const ZONE_FRESH_MIN = 15;

export interface ZoneStatRow {
  cellId: string;
  centerLat: number;
  centerLng: number;
  demand: number;
  supply: number;
  ratio: number;
  peak: boolean;
  label?: string | null;
  updatedAtMs: number;
}

export interface NearbyZone {
  cellId: string;
  lat: number;
  lng: number;
  label: string | null;
  demand: number;
  ratio: number;
  distanceKm: number;
}

/** Fresh peak cells within maxKm of the rider, nearest first. */
export function nearbyPeakZones(
  rows: ZoneStatRow[],
  lat: number,
  lng: number,
  nowMs: number,
  maxKm: number,
  limit = 10,
): NearbyZone[] {
  if (!validPoint({lat, lng})) return [];
  const out: NearbyZone[] = [];
  for (const r of rows) {
    if (!r.peak) continue;
    if (!(nowMs - r.updatedAtMs <= ZONE_FRESH_MIN * 60_000) || r.updatedAtMs > nowMs + 60_000) continue;
    const d = haversineKm(lat, lng, r.centerLat, r.centerLng);
    if (d > maxKm) continue;
    out.push({
      cellId: r.cellId, lat: r.centerLat, lng: r.centerLng, label: r.label ?? null,
      demand: r.demand, ratio: r.ratio, distanceKm: Math.round(d * 10) / 10,
    });
  }
  out.sort((a, b) => a.distanceKm - b.distanceKm);
  return out.slice(0, limit);
}

export function isConversion(sentAtMs: number, onlineAtMs: number,
  windowMin = CONVERSION_WINDOW_MIN): boolean {
  return onlineAtMs >= sentAtMs && onlineAtMs - sentAtMs <= windowMin * 60_000;
}

export interface PeakLogRow {
  sentAtMs: number;
  wentOnlineAtMs?: number;
  source?: string;
  riderId: string;
}

export interface PeakStatsBucket {
  sent: number;
  converted: number;
  /** 0..1, or null when nothing was sent. */
  conversionRate: number | null;
  uniqueRiders: number;
  manual: number;
}

export interface PeakStatsSummary {
  today: PeakStatsBucket;
  last7d: PeakStatsBucket;
  /** Per Colombo day (oldest first), 7 entries. */
  daily: Array<{dayKey: string; sent: number; converted: number}>;
}

/** Aggregates logs into today / last-7-days numbers (Asia/Colombo days). */
export function summarizePeakLogs(logs: PeakLogRow[], nowMs: number): PeakStatsSummary {
  const today = colomboClock(nowMs).dayKey;
  const days: string[] = [];
  for (let i = 6; i >= 0; i--) days.push(colomboClock(nowMs - i * 86_400_000).dayKey);
  const daySet = new Set(days);
  const mk = () => ({sent: 0, converted: 0, riders: new Set<string>(), manual: 0});
  const t = mk();
  const w = mk();
  const perDay = new Map(days.map((d) => [d, {sent: 0, converted: 0}]));
  for (const l of logs) {
    const dk = colomboClock(l.sentAtMs).dayKey;
    if (!daySet.has(dk)) continue;
    const conv = l.wentOnlineAtMs !== undefined && isConversion(l.sentAtMs, l.wentOnlineAtMs);
    const manual = l.source === "manual";
    for (const b of dk === today ? [t, w] : [w]) {
      b.sent += 1;
      if (conv) b.converted += 1;
      if (manual) b.manual += 1;
      b.riders.add(l.riderId);
    }
    const pd = perDay.get(dk)!;
    pd.sent += 1;
    if (conv) pd.converted += 1;
  }
  const fin = (b: ReturnType<typeof mk>): PeakStatsBucket => ({
    sent: b.sent,
    converted: b.converted,
    conversionRate: b.sent > 0 ? Math.round((b.converted / b.sent) * 1000) / 1000 : null,
    uniqueRiders: b.riders.size,
    manual: b.manual,
  });
  return {
    today: fin(t),
    last7d: fin(w),
    daily: days.map((d) => ({dayKey: d, ...perDay.get(d)!})),
  };
}

export interface ManualBroadcastInput {
  lat: number;
  lng: number;
  radiusKm: number;
  label?: string;
  title?: string;
  body?: string;
}

/** Validates the admin's manual broadcast request; throws Error(message). */
export function parseManualBroadcast(raw: unknown, cfg: PeakAlertConfig): ManualBroadcastInput {
  const r = (raw ?? {}) as Record<string, unknown>;
  const lat = Number(r.lat);
  const lng = Number(r.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || lat < -90 || lat > 90 ||
    lng < -180 || lng > 180 || (lat === 0 && lng === 0)) {
    throw new Error("Valid lat/lng required.");
  }
  const radiusKm = r.radiusKm === undefined || r.radiusKm === null || r.radiusKm === "" ?
    cfg.radiusKm : Number(r.radiusKm);
  if (!Number.isFinite(radiusKm) || radiusKm < 0.5 || radiusKm > 30) {
    throw new Error("radiusKm must be 0.5–30.");
  }
  const str = (v: unknown, max: number, name: string) => {
    if (v === undefined || v === null) return undefined;
    const s = String(v).trim();
    if (!s) return undefined;
    if (s.length > max) throw new Error(`${name} too long (max ${max}).`);
    return s;
  };
  return {
    lat, lng, radiusKm,
    label: str(r.label, 40, "label"),
    title: str(r.title, 80, "title"),
    body: str(r.body, 180, "body"),
  };
}

/**
 * Manual broadcast targeting: same eligibility as auto alerts (offline,
 * approved, no cash hold, opted in, has token, within radius, daily cap) but
 * the cooldown and quiet hours are skipped because an admin chose to send.
 */
export function planManualBroadcast(
  riders: RiderAlertCandidate[],
  input: ManualBroadcastInput,
  nowMs: number,
  cfg: PeakAlertConfig,
): Array<{riderId: string; distanceKm: number}> {
  const cell = {...cellFor(input.lat, input.lng), centerLat: input.lat, centerLng: input.lng};
  const out: Array<{riderId: string; distanceKm: number}> = [];
  for (const r of riders) {
    const why = skipReason(r, cell, nowMs, {
      radiusKm: input.radiusKm, cooldownMin: 0, dailyCap: cfg.dailyCap,
    });
    if (why !== null) continue;
    out.push({riderId: r.riderId, distanceKm: haversineKm(r.lat, r.lng, input.lat, input.lng)});
  }
  out.sort((a, b) => a.distanceKm - b.distanceKm);
  return out.slice(0, cfg.maxSendsPerRun);
}
