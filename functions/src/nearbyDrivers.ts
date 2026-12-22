import {Timestamp, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {geohashQueryBounds} from "geofire-common";
import {
  DriverCandidate,
  NEARBY_DRIVERS_RADIUS_M,
  parseNearbyDriversInput,
  selectNearbyDrivers,
} from "./nearbyDriversLogic";

/**
 * Online drivers of one vehicle type within 5 km of a point, for the customer
 * booking map. Reads `rider_locations` by geohash ranges.
 *
 * Request: {lat, lng, vehicleType: "bike"|"wheel"|"car"}
 * Response: {count, drivers: [{lat, lng}]} — max 20, jittered 100–200 m.
 */
export const nearbyDrivers = onCall({region: "asia-south1"}, async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Sign in first.");
  }
  const input = parseNearbyDriversInput(request.data);
  if (!input) {
    throw new HttpsError("invalid-argument", "lat, lng and vehicleType are required.");
  }
  const db = getFirestore();
  const bounds = geohashQueryBounds([input.lat, input.lng], NEARBY_DRIVERS_RADIUS_M);
  const snaps = await Promise.all(bounds.map(([start, end]) =>
    db.collection("rider_locations")
      .where("vehicleType", "==", input.vehicleType)
      .where("online", "==", true)
      .orderBy("geohash")
      .startAt(start)
      .endAt(end)
      .limit(100)
      .get()));
  const seen = new Set<string>();
  const candidates: DriverCandidate[] = [];
  for (const snap of snaps) {
    for (const doc of snap.docs) {
      if (seen.has(doc.id)) continue;
      seen.add(doc.id);
      const d = doc.data();
      const ts = d.locationUpdatedAt;
      candidates.push({
        lat: Number(d.latitude),
        lng: Number(d.longitude),
        updatedAtMs: ts instanceof Timestamp ? ts.toMillis() : null,
      });
    }
  }
  return selectNearbyDrivers(candidates, input, Date.now());
});
