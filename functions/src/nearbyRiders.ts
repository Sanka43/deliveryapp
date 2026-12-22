import {getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import {isPresenceFresh} from "./riderPresence";
import {
  NEARBY_RADIUS_KM,
  RateState,
  RiderPoint,
  checkRateLimit,
  isValidLatLng,
  latitudeBand,
  selectNearbyRiders,
} from "./nearbyRidersLogic";

/**
 * Salt for the per-rider fuzz direction. Required in production: a guessable
 * salt (like the project id) would let callers undo the fuzz. Only the
 * emulator falls back to a fixed value.
 */
export function fuzzSalt(env: NodeJS.ProcessEnv = process.env): string {
  const salt = (env.NEARBY_FUZZ_SALT ?? "").trim();
  if (salt) return salt;
  if (env.FUNCTIONS_EMULATOR === "true") return "mnd-nearby-emulator";
  throw new HttpsError("failed-precondition", "Nearby drivers is not configured.");
}

/**
 * Online riders within 3 km of a pickup point, for the customer's booking
 * map. Returns only vehicle type and a fuzzed (100–200 m, rounded) position:
 * no rider ids, names or exact coordinates. Rate-limited per user.
 *
 * Request: {lat: number, lng: number, vehicleType?: "bike"|"wheel"|"car"}
 * Response: {riders: [{vehicleType, lat, lng}], radiusKm: 3, count}
 */
export const getNearbyRiders = onCall(
  {region: "asia-south1"},
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError("unauthenticated", "Sign in first.");
    }
    const lat = request.data?.lat;
    const lng = request.data?.lng;
    if (!isValidLatLng(lat, lng)) {
      throw new HttpsError("invalid-argument", "lat and lng are required.");
    }
    const rawType = request.data?.vehicleType;
    const vehicleType = typeof rawType === "string" ? rawType.trim().toLowerCase() : "";
    if (vehicleType && !["bike", "wheel", "car"].includes(vehicleType)) {
      throw new HttpsError("invalid-argument", "Unknown vehicleType.");
    }

    const db = getFirestore();
    const nowMs = Date.now();
    const limitRef = db.collection("rate_limits").doc(uid);
    const allowed = await db.runTransaction(async (tx) => {
      const snap = await tx.get(limitRef);
      const prev = (snap.get("nearbyRiders") as RateState | undefined) ?? null;
      const result = checkRateLimit(prev, nowMs);
      if (result.allowed) {
        tx.set(limitRef, {nearbyRiders: result.next}, {merge: true});
      }
      return result;
    });
    if (!allowed.allowed) {
      throw new HttpsError("resource-exhausted", "Too many requests. Try again shortly.", {
        retryAfterMs: allowed.retryAfterMs,
      });
    }

    const band = latitudeBand(lat, NEARBY_RADIUS_KM);
    let query = db.collection("rider_locations")
      .where("online", "==", true)
      .where("latitude", ">=", band.min)
      .where("latitude", "<=", band.max);
    if (vehicleType) {
      query = db.collection("rider_locations")
        .where("online", "==", true)
        .where("vehicleType", "==", vehicleType)
        .where("latitude", ">=", band.min)
        .where("latitude", "<=", band.max);
    }
    const snap = await query.limit(200).get();
    const riders: RiderPoint[] = [];
    for (const doc of snap.docs) {
      const d = doc.data();
      if ("locationUpdatedAt" in d && !isPresenceFresh(d.locationUpdatedAt, nowMs)) continue;
      riders.push({
        riderId: doc.id,
        latitude: Number(d.latitude),
        longitude: Number(d.longitude),
        vehicleType: String(d.vehicleType ?? ""),
      });
    }
    const out = selectNearbyRiders({
      riders,
      pickupLat: lat,
      pickupLng: lng as number,
      vehicleType,
      nowMs,
      salt: fuzzSalt(),
    });
    logger.debug("getNearbyRiders", {scanned: snap.size, returned: out.length});
    return {riders: out, radiusKm: NEARBY_RADIUS_KM, count: out.length};
  },
);
