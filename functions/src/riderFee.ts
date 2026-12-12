import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";
import {loadPlatformFeeConfig} from "./platformConfig";
import {
  buildRiderFee,
  isPlanActive,
  LockedRiderFee,
  readLockedRiderFee,
  riderNeedingFeeLock,
} from "./riderFeeLogic";

const REGION = "asia-south1";

export type RiderJobKind = "ride" | "delivery";

/** What this rider would be charged for a job taken at `at`. */
export async function resolveRiderFee(
  riderId: string,
  kind: RiderJobKind,
  at: Date,
): Promise<LockedRiderFee> {
  const [cfg, planSnap] = await Promise.all([
    loadPlatformFeeConfig(),
    getFirestore().doc(`riders/${riderId}/active_plan/current`).get(),
  ]);
  const plan = planSnap.data();
  return buildRiderFee({
    riderId,
    rate: kind === "ride" ? cfg.rideFeeRate : cfg.deliveryFeeRate,
    hasActivePlan: isPlanActive(
      plan ?
        {
          status: plan.status,
          expiresAtMs: plan.expiresAt instanceof Timestamp ?
            plan.expiresAt.toMillis() :
            null,
        } :
        null,
      at.getTime(),
    ),
  });
}

/**
 * The fee to charge at completion: the one locked when the rider took the
 * job, or the current rate for jobs that never got a lock (taken before this
 * feature, or completed before the lock trigger ran).
 */
export async function riderFeeForCompletedJob(
  job: Record<string, unknown>,
  riderId: string,
  kind: RiderJobKind,
  at: Date,
): Promise<LockedRiderFee> {
  return readLockedRiderFee(job.riderFee, riderId) ??
    await resolveRiderFee(riderId, kind, at);
}

/**
 * Riders claim jobs with a direct client write, so the rate is locked by a
 * trigger right after. `riderFee` is in no client write whitelist in
 * firestore.rules, so riders cannot set or change it themselves.
 */
async function lockFee(
  path: string,
  after: Record<string, unknown> | undefined,
  kind: RiderJobKind,
  at: Date,
): Promise<void> {
  const riderId = riderNeedingFeeLock(after);
  if (!riderId) {
    return;
  }
  const fee = await resolveRiderFee(riderId, kind, at);
  const db = getFirestore();
  const ref = db.doc(path);
  const locked = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    // Re-check: the job may have been reassigned, finished or already locked.
    if (riderNeedingFeeLock(snap.data()) !== riderId) {
      return false;
    }
    tx.update(ref, {riderFee: {...fee, lockedAt: FieldValue.serverTimestamp()}});
    return true;
  });
  if (locked) {
    logger.info("Locked rider fee", {path, ...fee});
  }
}

export const onTripRiderFeeLock = onDocumentWritten(
  {document: "trips/{tripId}", region: REGION},
  async (event) => lockFee(
    `trips/${event.params.tripId}`,
    event.data?.after.data(),
    "ride",
    event.data?.after.updateTime?.toDate() ?? new Date(),
  ),
);

export const onOrderRiderFeeLock = onDocumentWritten(
  {document: "orders/{orderId}", region: REGION},
  async (event) => lockFee(
    `orders/${event.params.orderId}`,
    event.data?.after.data(),
    "delivery",
    event.data?.after.updateTime?.toDate() ?? new Date(),
  ),
);
