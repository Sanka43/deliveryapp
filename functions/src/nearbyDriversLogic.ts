import {createHash} from "node:crypto";
import {distanceBetween} from "geofire-common";

export const NEARBY_DRIVERS_RADIUS_M = 5000;
export const NEARBY_DRIVERS_STALE_MS = 90 * 1000;
export const NEARBY_DRIVERS_MAX = 20;
export const JITTER_MIN_M = 100;
export const JITTER_MAX_M = 200;
/** Jitter direction/distance stays fixed per rider for this long. */
export const JITTER_BUCKET_MS = 5 * 60 * 1000;
/** Heartbeat keeps a still rider listed, but only if its GPS fix is younger than this. */
export const NEARBY_DRIVERS_MAX_FIX_AGE_MS = 10 * 60 * 1000;
export const NEARBY_DRIVERS_RATE_LIMIT = 6;
export const NEARBY_DRIVERS_RATE_WINDOW_MS = 60 * 1000;
export const DRIVER_VEHICLE_TYPES = ["bike", "wheel", "car"] as const;

export interface DriverCandidate {
  riderId: string;
  lat: number;
  lng: number;
  /** Milliseconds since epoch of the last GPS beat, or null if missing. */
  updatedAtMs: number | null;
  /** Milliseconds since epoch of the last presence heartbeat, or null. */
  heartbeatAtMs?: number | null;
}

export interface NearbyDriversInput {
  lat: number;
  lng: number;
  vehicleType: string;
}

/** Validates callable input; returns null when invalid. */
export function parseNearbyDriversInput(data: unknown): NearbyDriversInput | null {
  const d = (data ?? {}) as Record<string, unknown>;
  const {lat, lng} = d;
  const vehicleType = typeof d.vehicleType === "string" ? d.vehicleType.trim().toLowerCase() : "";
  if (typeof lat !== "number" || typeof lng !== "number" ||
    !Number.isFinite(lat) || !Number.isFinite(lng) ||
    lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  if (!(DRIVER_VEHICLE_TYPES as readonly string[]).includes(vehicleType)) return null;
  return {lat, lng, vehicleType};
}

/** Two stable numbers in [0,1) from salt, rider id and time bucket. */
function seeded(riderId: string, bucket: number, salt: string): [number, number] {
  const h = createHash("sha256").update(`nearbyDrivers|${salt}|${riderId}|${bucket}`).digest();
  return [h.readUInt32BE(0) / 2 ** 32, h.readUInt32BE(4) / 2 ** 32];
}

/**
 * Moves a point 100–200 m in a direction that is the same for one rider
 * within one 5-minute bucket, so averaging repeated calls cannot recover the
 * true position. Rounds to 4 decimals. The rider id is never returned.
 */
export function jitter(
  lat: number,
  lng: number,
  riderId: string,
  nowMs: number,
  salt: string,
): {lat: number; lng: number} {
  const [a, b] = seeded(riderId, Math.floor(nowMs / JITTER_BUCKET_MS), salt);
  const angle = a * 2 * Math.PI;
  const m = JITTER_MIN_M + b * (JITTER_MAX_M - JITTER_MIN_M);
  const dLat = (m * Math.cos(angle)) / 111_320;
  const dLng = (m * Math.sin(angle)) / (111_320 * Math.cos((lat * Math.PI) / 180));
  return {
    lat: Math.round((lat + dLat) * 1e4) / 1e4,
    lng: Math.round((lng + dLng) * 1e4) / 1e4,
  };
}

/**
 * Fresh when the newest of GPS fix / heartbeat is within 90 s (and not in the
 * future), and the GPS fix itself is at most 10 min old — so a rider whose GPS
 * died is not shown forever at the last point by heartbeats alone.
 */
export function isDriverFresh(c: DriverCandidate, nowMs: number): boolean {
  const fix = c.updatedAtMs;
  if (fix === null || !Number.isFinite(fix)) return false;
  if (fix > nowMs + 60_000 || nowMs - fix > NEARBY_DRIVERS_MAX_FIX_AGE_MS) return false;
  const hb = c.heartbeatAtMs ?? null;
  const beat = hb !== null && Number.isFinite(hb) && hb <= nowMs + 60_000 ? Math.max(fix, hb) : fix;
  return nowMs - beat <= NEARBY_DRIVERS_STALE_MS;
}

/**
 * Drops drivers beyond the radius (on true positions) or with a stale/missing
 * GPS beat, keeps the closest [NEARBY_DRIVERS_MAX], jitters each, and returns
 * only `{lat, lng}` — no id, name or phone can leak because none is copied.
 */
export function selectNearbyDrivers(
  candidates: DriverCandidate[],
  center: {lat: number; lng: number},
  nowMs: number,
  salt: string,
): {count: number; drivers: {lat: number; lng: number}[]} {
  const kept = candidates
    .filter((c) => Number.isFinite(c.lat) && Number.isFinite(c.lng))
    .filter((c) => isDriverFresh(c, nowMs))
    .map((c) => ({c, km: distanceBetween([c.lat, c.lng], [center.lat, center.lng])}))
    .filter((x) => x.km * 1000 <= NEARBY_DRIVERS_RADIUS_M)
    .sort((a, b) => a.km - b.km)
    .slice(0, NEARBY_DRIVERS_MAX);
  const drivers = kept.map(({c}) => jitter(c.lat, c.lng, c.riderId, nowMs, salt));
  return {count: drivers.length, drivers};
}
