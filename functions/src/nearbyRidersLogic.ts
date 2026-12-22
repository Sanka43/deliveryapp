import {createHash} from "node:crypto";
import {haversineKm} from "./deliveryFee";

/** Riders farther than this from pickup are not shown. */
export const NEARBY_RADIUS_KM = 3;
/** Max riders returned in one call. */
export const NEARBY_MAX_RESULTS = 20;
/** Fuzz offset range in metres. */
export const FUZZ_MIN_M = 100;
export const FUZZ_MAX_M = 200;
/** Fuzz direction/distance stays fixed per rider for this long, so repeated calls can't be averaged out. */
export const FUZZ_BUCKET_MS = 10 * 60 * 1000;
/** Output coordinates are rounded to this many decimals (~11 m). */
export const FUZZ_DECIMALS = 4;

/** Rate limit: at most this many calls per window per user. */
export const NEARBY_RATE_LIMIT = 12;
export const NEARBY_RATE_WINDOW_MS = 60 * 1000;

export const RIDE_VEHICLE_TYPES = ["bike", "wheel", "car"] as const;

export interface RiderPoint {
  riderId: string;
  latitude: number;
  longitude: number;
  vehicleType: string;
}

export interface FuzzedRider {
  vehicleType: string;
  lat: number;
  lng: number;
}

function round(value: number, decimals: number): number {
  const f = 10 ** decimals;
  return Math.round(value * f) / f;
}

/** Two stable pseudo-random numbers in [0,1) from rider id, time bucket and salt. */
function seeded(riderId: string, bucket: number, salt: string): [number, number] {
  const h = createHash("sha256").update(`${salt}|${riderId}|${bucket}`).digest();
  return [h.readUInt32BE(0) / 2 ** 32, h.readUInt32BE(4) / 2 ** 32];
}

/**
 * Moves a point 100–200 m in a direction that is stable for one rider within
 * one 10-minute bucket, then rounds. The true point is never returned.
 */
export function fuzzPoint(
  lat: number,
  lng: number,
  riderId: string,
  nowMs: number,
  salt: string,
): {lat: number; lng: number} {
  const bucket = Math.floor(nowMs / FUZZ_BUCKET_MS);
  const [a, b] = seeded(riderId, bucket, salt);
  const angle = a * 2 * Math.PI;
  const meters = FUZZ_MIN_M + b * (FUZZ_MAX_M - FUZZ_MIN_M);
  const dLat = (meters * Math.cos(angle)) / 111_320;
  const dLng = (meters * Math.sin(angle)) / (111_320 * Math.cos((lat * Math.PI) / 180));
  return {lat: round(lat + dLat, FUZZ_DECIMALS), lng: round(lng + dLng, FUZZ_DECIMALS)};
}

/** Latitude band to query Firestore with (padded), for a radius around pickup. */
export function latitudeBand(lat: number, radiusKm = NEARBY_RADIUS_KM): {min: number; max: number} {
  const d = (radiusKm / 111.32) * 1.05;
  return {min: lat - d, max: lat + d};
}

export function isValidLatLng(lat: unknown, lng: unknown): lat is number {
  return typeof lat === "number" && typeof lng === "number" &&
    Number.isFinite(lat) && Number.isFinite(lng) &&
    lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
}

/**
 * Keeps riders within the radius (measured on true positions), optionally of
 * one vehicle type, fuzzes them and strips everything except vehicle type and
 * fuzzed coordinates. Output is sorted by fuzzed coordinates, not distance,
 * so order leaks nothing either.
 */
export function selectNearbyRiders(input: {
  riders: RiderPoint[];
  pickupLat: number;
  pickupLng: number;
  vehicleType?: string | null;
  nowMs: number;
  salt: string;
  radiusKm?: number;
  maxResults?: number;
}): FuzzedRider[] {
  const radius = input.radiusKm ?? NEARBY_RADIUS_KM;
  const max = input.maxResults ?? NEARBY_MAX_RESULTS;
  const type = (input.vehicleType ?? "").trim().toLowerCase();
  const seen = new Set<string>();
  const near = input.riders
    .filter((r) => {
      if (!r.riderId || seen.has(r.riderId)) return false;
      seen.add(r.riderId);
      if (!isValidLatLng(r.latitude, r.longitude)) return false;
      if (!(RIDE_VEHICLE_TYPES as readonly string[]).includes(r.vehicleType)) return false;
      if (type && r.vehicleType !== type) return false;
      return haversineKm(input.pickupLat, input.pickupLng, r.latitude, r.longitude) <= radius;
    })
    .map((r) => ({
      km: haversineKm(input.pickupLat, input.pickupLng, r.latitude, r.longitude),
      r,
    }))
    .sort((x, y) => x.km - y.km)
    .slice(0, max);
  return near
    .map(({r}) => ({vehicleType: r.vehicleType, ...fuzzPoint(r.latitude, r.longitude, r.riderId, input.nowMs, input.salt)}))
    .sort((x, y) => x.lat - y.lat || x.lng - y.lng);
}

export interface RateState {
  windowStartMs: number;
  count: number;
}

/** Fixed-window rate limit. Returns whether this call is allowed and the state to store. */
export function checkRateLimit(
  prev: RateState | null,
  nowMs: number,
  limit = NEARBY_RATE_LIMIT,
  windowMs = NEARBY_RATE_WINDOW_MS,
): {allowed: boolean; next: RateState; retryAfterMs: number} {
  if (!prev || !Number.isFinite(prev.windowStartMs) || nowMs - prev.windowStartMs >= windowMs ||
    nowMs < prev.windowStartMs) {
    return {allowed: true, next: {windowStartMs: nowMs, count: 1}, retryAfterMs: 0};
  }
  if (prev.count >= limit) {
    return {allowed: false, next: prev, retryAfterMs: prev.windowStartMs + windowMs - nowMs};
  }
  return {allowed: true, next: {windowStartMs: prev.windowStartMs, count: prev.count + 1}, retryAfterMs: 0};
}
