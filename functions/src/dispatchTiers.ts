import {getFirestore} from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";
import {haversineKm} from "./rideFare";

/**
 * Tiered dispatch: a new ride / delivery job is pushed to the nearest
 * riders first, then the ring widens. Riders already notified in an
 * earlier tier are never pushed twice, and still see the job.
 *
 *   tier 1: 0–2 km   → wait TIER_DELAY_MS
 *   tier 2: 2–5 km   → wait TIER_DELAY_MS
 *   tier 3: 5–10 km  (stays open until someone accepts)
 *
 * The current ring is written to the job doc as `dispatchRadiusKm`, and the
 * rider app hides jobs whose pickup is farther than that ring.
 */
export const DISPATCH_TIERS_KM = [2, 5, 10] as const;
export const TIER_DELAY_MS = 15_000;
export const MAX_DISPATCH_RADIUS_KM =
  DISPATCH_TIERS_KM[DISPATCH_TIERS_KM.length - 1];

export interface RiderCandidate {
  riderId: string;
  distanceKm: number;
}

/** Riders inside `radiusKm` not yet notified, nearest first. Pure. */
export function ridersForTier(
  candidates: RiderCandidate[],
  radiusKm: number,
  notified: Set<string>,
): RiderCandidate[] {
  return candidates
    .filter((c) => c.distanceKm <= radiusKm && !notified.has(c.riderId))
    .sort((a, b) => a.distanceKm - b.distanceKm);
}

/** Online riders (optionally one vehicle type) with distance to pickup. */
export async function loadCandidates(input: {
  pickupLat: number;
  pickupLng: number;
  vehicleType?: string;
}): Promise<RiderCandidate[]> {
  let q = getFirestore()
    .collection("rider_locations")
    .where("online", "==", true);
  if (input.vehicleType) {
    q = q.where("vehicleType", "==", input.vehicleType);
  }
  const snap = await q.get();
  const out: RiderCandidate[] = [];
  for (const doc of snap.docs) {
    const d = doc.data();
    const lat = Number(d.latitude);
    const lng = Number(d.longitude);
    if (!Number.isFinite(lat) || !Number.isFinite(lng)) continue;
    const distanceKm = haversineKm(lat, lng, input.pickupLat, input.pickupLng);
    if (distanceKm > MAX_DISPATCH_RADIUS_KM) continue;
    out.push({riderId: doc.id, distanceKm});
  }
  return out;
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/**
 * Runs the 2 → 5 → 10 km rings for one job. `stillOpen` is re-checked
 * before every ring so an accepted / cancelled job stops widening.
 */
export async function runTieredDispatch(input: {
  docPath: string;
  pickupLat: number;
  pickupLng: number;
  vehicleType?: string;
  stillOpen: (data: FirebaseFirestore.DocumentData) => boolean;
  push: (riderId: string) => Promise<unknown>;
  delayMs?: number;
}): Promise<void> {
  const ref = getFirestore().doc(input.docPath);
  const delay = input.delayMs ?? TIER_DELAY_MS;
  const notified = new Set<string>();

  for (let i = 0; i < DISPATCH_TIERS_KM.length; i++) {
    const radius = DISPATCH_TIERS_KM[i];
    const snap = await ref.get();
    const data = snap.data();
    if (!data || !input.stillOpen(data)) {
      logger.info("dispatch: job closed, stop widening", {
        docPath: input.docPath, tier: i + 1,
      });
      return;
    }
    await ref.update({dispatchTier: i + 1, dispatchRadiusKm: radius});

    // Re-query each ring: riders move and come online between tiers.
    const candidates = await loadCandidates({
      pickupLat: input.pickupLat,
      pickupLng: input.pickupLng,
      vehicleType: input.vehicleType,
    });
    const batch = ridersForTier(candidates, radius, notified);
    batch.forEach((c) => notified.add(c.riderId));
    await Promise.all(batch.map((c) => input.push(c.riderId)));
    logger.info("dispatch: tier sent", {
      docPath: input.docPath, tier: i + 1, radius, pushed: batch.length,
    });

    const last = i === DISPATCH_TIERS_KM.length - 1;
    // Nobody new in this ring → open the next one straight away.
    if (!last && batch.length > 0) {
      await sleep(delay);
    }
  }
}
