import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";
import {CallableRequest, HttpsError, onCall} from "firebase-functions/v2/https";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {isQrPaymentSubmitted, tripFareLkr} from "./qrPaymentLogic";
import {checkStartPin, isWaitingForPayment} from "./rideStartPinLogic";

/**
 * Starting a ride with the customer's PIN, and the hold that keeps a rider
 * from taking new jobs until the finished ride is paid or reported.
 */

const REGION = "asia-south1";

function readRequest(request: CallableRequest): {riderUid: string; tripId: string} {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Please sign in.");
  }
  const tripId = String(request.data?.tripId ?? "").trim();
  if (!/^[\w-]{1,128}$/.test(tripId)) {
    throw new HttpsError("invalid-argument", "tripId is required.");
  }
  return {riderUid: request.auth.uid, tripId};
}

function requireTripOfRider(
  trip: FirebaseFirestore.DocumentData | undefined,
  riderUid: string,
): FirebaseFirestore.DocumentData {
  if (!trip) {
    throw new HttpsError("not-found", "Trip not found.");
  }
  if (String(trip.riderId ?? trip.assignedRiderId ?? "").trim() !== riderUid) {
    throw new HttpsError("permission-denied", "Only the driver of this ride can do this.");
  }
  return trip;
}

export const startRideTrip = onCall({region: REGION}, async (request) => {
  const {riderUid, tripId} = readRequest(request);
  const pin = String(request.data?.pin ?? "").trim();
  const db = getFirestore();
  const tripRef = db.collection("trips").doc(tripId);
  const pinRef = tripRef.collection("start_pin").doc("code");

  // Returns instead of throwing on a wrong PIN: a throw inside the
  // transaction would also throw away the saved attempt count.
  const check = await db.runTransaction(async (tx) => {
    const trip = requireTripOfRider((await tx.get(tripRef)).data(), riderUid);
    const status = String(trip.status ?? "").trim().toLowerCase();
    if (status === "in_progress") return null;
    const needsPin = trip.startPinRequired === true;
    if (status !== "arrived" && !(status === "accepted" && !needsPin)) {
      throw new HttpsError(
        "failed-precondition",
        status === "accepted" ?
          "Tap Arrived first, then ask the customer for the Start PIN." :
          `This ride cannot be started (status "${status}").`,
      );
    }
    if (needsPin) {
      const saved = (await tx.get(pinRef)).data() ?? {};
      const result = checkStartPin({
        stored: String(saved.code ?? ""),
        typed: pin,
        attempts: Number(saved.attempts ?? 0),
        lockedUntilMs: saved.lockedUntil instanceof Timestamp ?
          saved.lockedUntil.toMillis() : 0,
        nowMs: Date.now(),
      });
      if (result.result !== "ok") {
        if (result.result !== "missing") {
          tx.set(pinRef, {
            attempts: result.attempts,
            lockedUntil: result.lockedUntilMs > 0 ?
              Timestamp.fromMillis(result.lockedUntilMs) : null,
          }, {merge: true});
        }
        return result;
      }
    }
    tx.update(tripRef, {
      status: "in_progress",
      startedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
      // Only rider apps with the payment screen call this function.
      paymentLock: true,
      ...(needsPin ? {startPinVerifiedAt: FieldValue.serverTimestamp()} : {}),
    });
    return null;
  });

  if (check?.result === "locked") {
    const seconds = Math.max(1, Math.ceil((check.lockedUntilMs - Date.now()) / 1000));
    throw new HttpsError(
      "resource-exhausted",
      `Too many wrong PINs. Try again in ${seconds} seconds.`,
      {requiresPin: true},
    );
  }
  if (check) {
    throw new HttpsError(
      "failed-precondition",
      check.result === "missing" ?
        "Ask the customer for the 4-digit Start PIN in their app." :
        "Wrong PIN. Ask the customer to read it again.",
      {requiresPin: true},
    );
  }
  return {tripId, status: "in_progress"};
});

/** "Customer didn't pay": tells admin and frees the rider. The ride stays unpaid. */
export const reportRideUnpaid = onCall({region: REGION}, async (request) => {
  const {riderUid, tripId} = readRequest(request);
  const db = getFirestore();
  const tripRef = db.collection("trips").doc(tripId);
  await db.runTransaction(async (tx) => {
    const trip = requireTripOfRider((await tx.get(tripRef)).data(), riderUid);
    if (trip.status !== "completed") {
      throw new HttpsError("failed-precondition", "Finish the ride first.");
    }
    if (trip.paymentStatus === "paid" || trip.paymentStatus === "refunded") {
      throw new HttpsError("failed-precondition", "This ride is already paid.");
    }
    if (isQrPaymentSubmitted(trip)) {
      throw new HttpsError(
        "failed-precondition",
        "A QR payment for this ride is being checked by BRUM.",
      );
    }
    if (trip.unpaidReport) return;
    tx.update(tripRef, {
      unpaidReport: {riderId: riderUid, reportedAt: FieldValue.serverTimestamp()},
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.set(db.collection("admin_alerts").doc(`ride_not_paid_${tripId}`), {
      type: "ride_not_paid",
      tripId,
      tripNumber: trip.tripNumber ?? null,
      customerId: trip.customerId ?? null,
      customerPhone: trip.contactPhone ?? null,
      riderId: riderUid,
      fareLkr: tripFareLkr(trip),
      status: "open",
      read: false,
      createdAt: FieldValue.serverTimestamp(),
    });
  });
  return {tripId, reported: true};
});

/**
 * Frees the rider however the ride stopped waiting for payment: cash, QR,
 * PayHere, a report, or an admin edit or delete. Retried, because a missed
 * run would leave the rider unable to work.
 */
export const onTripPaymentSettledFreeRider = onDocumentWritten(
  {document: "trips/{tripId}", region: REGION, retry: true},
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    const tripId = event.params.tripId;
    const db = getFirestore();

    if (isWaitingForPayment(before) && !isWaitingForPayment(after)) {
      const riderId = String(before!.riderId ?? before!.assignedRiderId ?? "").trim();
      if (riderId) {
        const ref = db.collection("riders").doc(riderId);
        if ((await ref.get()).exists) {
          await ref.update({unpaidTripIds: FieldValue.arrayRemove(tripId)});
          logger.info("Rider freed after ride payment", {tripId, riderId});
        }
      }
    }
    // Paid after it was reported: close the report for admin too.
    if (after?.unpaidReport && after.paymentStatus === "paid" &&
      before?.paymentStatus !== "paid") {
      await db.collection("admin_alerts").doc(`ride_not_paid_${tripId}`).set({
        status: "paid",
        read: true,
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});
    }
  },
);
