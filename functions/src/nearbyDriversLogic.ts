import {distanceBetween} from "geofire-common";

export const NEARBY_DRIVERS_RADIUS_M = 5000;
export const NEARBY_DRIVERS_STALE_MS = 90 * 1000;
export const NEARBY_DRIVERS_MAX = 20;
export const JITTER_MIN_M = 100;
export const JITTER_MAX_M = 200;
export const DRIVER_VEHICLE_TYPES = ["bike", "wheel", "car"] as const;

export interface DriverCandidate {
  lat: number;
  lng: number;
  /** Milliseconds since epoch of the last GPS beat, or null if missing. */
  updatedAtMs: number | null;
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

/** Moves a point 100–200 m in a random direction and rounds to 4 decimals. */
export function jitter(
  lat: number,
  lng: number,
  rand: () => number = Math.random,
): {lat: number; lng: number} {
  const angle = rand() * 2 * Math.PI;
  const m = JITTER_MIN_M + rand() * (JITTER_MAX_M - JITTER_MIN_M);
  const dLat = (m * Math.cos(angle)) / 111_320;
  const dLng = (m * Math.sin(angle)) / (111_320 * Math.cos((lat * Math.PI) / 180));
  return {
    lat: Math.round((lat + dLat) * 1e4) / 1e4,
    lng: Math.round((lng + dLng) * 1e4) / 1e4,
  };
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
  rand: () => number = Math.random,
): {count: number; drivers: {lat: number; lng: number}[]} {
  const kept = candidates
    .filter((c) => Number.isFinite(c.lat) && Number.isFinite(c.lng))
    .filter((c) => c.updatedAtMs !== null && nowMs - c.updatedAtMs <= NEARBY_DRIVERS_STALE_MS &&
      c.updatedAtMs <= nowMs + 60_000)
    .map((c) => ({c, km: distanceBetween([c.lat, c.lng], [center.lat, center.lng])}))
    .filter((x) => x.km * 1000 <= NEARBY_DRIVERS_RADIUS_M)
    .sort((a, b) => a.km - b.km)
    .slice(0, NEARBY_DRIVERS_MAX);
  const drivers = kept.map(({c}) => jitter(c.lat, c.lng, rand));
  return {count: drivers.length, drivers};
}
