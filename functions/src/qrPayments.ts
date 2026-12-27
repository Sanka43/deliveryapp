import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getStorage} from "firebase-admin/storage";
import * as logger from "firebase-functions/logger";
import {CallableRequest, HttpsError, onCall} from "firebase-functions/v2/https";
import {writeAdminAudit} from "./adminAudit";
import {assertAdmin} from "./adminAuth";
import {
  parsePaymentAccount,
  parseQrProof,
  qrSubmitBlocker,
  tripFareLkr,
} from "./qrPaymentLogic";
import {notifyRider} from "./riderNotify";
import {formatRs} from "./riderMessages";

/**
 * BRUM's own bank accounts (`payment_accounts`) and the ride payments made to
 * them by QR (`qr_payments/{tripId}`). The QR is static, so nothing confirms
 * a transfer automatically: the rider reports it and admin checks the bank.
 */

const REGION = "asia-south1";

function requireUid(request: CallableRequest): string {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Please sign in.");
  }
  return request.auth.uid;
}

function requireId(value: unknown, name: string): string {
  const id = String(value ?? "").trim();
  if (!/^[\w-]{1,128}$/.test(id)) {
    throw new HttpsError("invalid-argument", `${name} is required.`);
  }
  return id;
}

function projectId(): string {
  return process.env.GCLOUD_PROJECT ?? process.env.GOOGLE_CLOUD_PROJECT ?? "";
}

/** The old image is only clutter, so a failed delete never fails the save. */
async function deleteQrImage(path: unknown): Promise<void> {
  const p = String(path ?? "");
  if (!p.startsWith("payment_qr/")) return;
  try {
    await getStorage().bucket().file(p).delete({ignoreNotFound: true});
  } catch (err) {
    logger.warn("Old QR image not deleted", {err, path: p});
  }
}

const ACCOUNT_FIELDS = [
  "bankName", "accountName", "accountNumber", "branch", "qrImageUrl", "active", "sortOrder",
] as const;

function accountSnapshot(data: Record<string, unknown> | undefined) {
  const out: Record<string, unknown> = {};
  for (const f of ACCOUNT_FIELDS) {
    if (data?.[f] !== undefined) out[f] = data[f];
  }
  return out;
}

export const adminSavePaymentAccount = onCall({region: REGION}, async (request) => {
  const uid = requireUid(request);
  await assertAdmin(uid);
  const parsed = parsePaymentAccount(request.data ?? {}, projectId());
  if (!parsed.ok) {
    throw new HttpsError("invalid-argument", parsed.error);
  }
  const db = getFirestore();
  const accounts = db.collection("payment_accounts");
  const isNew = !request.data?.accountId;
  const ref = isNew ?
    accounts.doc() :
    accounts.doc(requireId(request.data.accountId, "accountId"));

  const oldPath = await db.runTransaction(async (tx) => {
    const before = (await tx.get(ref)).data();
    if (!isNew && !before) {
      throw new HttpsError("not-found", "This account was deleted.");
    }
    tx.set(ref, {
      ...parsed.value,
      createdAt: before?.createdAt ?? FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
      updatedBy: uid,
    });
    writeAdminAudit(tx, {
      action: isNew ? "payment_account_added" : "payment_account_updated",
      actorUid: uid,
      targetType: "payment_account",
      targetId: ref.id,
      before: accountSnapshot(before),
      after: accountSnapshot(parsed.value),
    });
    return before?.qrImagePath;
  });
  if (oldPath && oldPath !== parsed.value.qrImagePath) {
    await deleteQrImage(oldPath);
  }
  return {accountId: ref.id};
});

export const adminDeletePaymentAccount = onCall({region: REGION}, async (request) => {
  const uid = requireUid(request);
  await assertAdmin(uid);
  const accountId = requireId(request.data?.accountId, "accountId");
  const db = getFirestore();
  const ref = db.collection("payment_accounts").doc(accountId);
  const path = await db.runTransaction(async (tx) => {
    const before = (await tx.get(ref)).data();
    if (!before) {
      throw new HttpsError("not-found", "This account was already deleted.");
    }
    tx.delete(ref);
    writeAdminAudit(tx, {
      action: "payment_account_deleted",
      actorUid: uid,
      targetType: "payment_account",
      targetId: accountId,
      before: accountSnapshot(before),
      after: {},
    });
    return before.qrImagePath;
  });
  await deleteQrImage(path);
  return {accountId};
});

/** Shows or hides "Pay online" (PayHere) for rides in the customer app. */
export const adminSetRidePayHere = onCall({region: REGION}, async (request) => {
  const uid = requireUid(request);
  await assertAdmin(uid);
  const enabled = request.data?.enabled;
  if (typeof enabled !== "boolean") {
    throw new HttpsError("invalid-argument", "enabled must be true or false.");
  }
  const db = getFirestore();
  const ref = db.doc("platform_config/payments");
  await db.runTransaction(async (tx) => {
    const before = (await tx.get(ref)).data();
    tx.set(ref, {
      ridePayHereEnabled: enabled,
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
    writeAdminAudit(tx, {
      action: "ride_payhere_toggled",
      actorUid: uid,
      targetType: "platform_config",
      targetId: "payments",
      before: {ridePayHereEnabled: before?.ridePayHereEnabled === true},
      after: {ridePayHereEnabled: enabled},
    });
  });
  return {enabled};
});

export const submitRideQrPayment = onCall({region: REGION}, async (request) => {
  const riderId = requireUid(request);
  const tripId = requireId(request.data?.tripId, "tripId");
  const proof = parseQrProof(request.data ?? {}, riderId);
  if (!proof.ok) {
    throw new HttpsError("invalid-argument", proof.error);
  }
  const {reference, referenceKey, slipPath} = proof.value;
  const db = getFirestore();
  const tripRef = db.collection("trips").doc(tripId);
  const payRef = db.collection("qr_payments").doc(tripId);

  const amountLkr = await db.runTransaction(async (tx) => {
    const trip = (await tx.get(tripRef)).data();
    if (!trip) {
      throw new HttpsError("not-found", "Trip not found.");
    }
    const blocker = qrSubmitBlocker(trip, riderId);
    if (blocker) {
      throw new HttpsError(blocker.code, blocker.message);
    }
    const prior = (await tx.get(payRef)).data();
    // Flagged for admin rather than blocked: banks reuse short references.
    const duplicates = referenceKey ?
      (await tx.get(
        db.collection("qr_payments").where("referenceKey", "==", referenceKey).limit(5),
      )).docs.filter((d) => d.id !== tripId).map((d) => d.id) :
      [];
    const fare = tripFareLkr(trip);
    tx.set(payRef, {
      tripId,
      tripNumber: trip.tripNumber ?? null,
      riderId,
      customerId: trip.customerId ?? null,
      amountLkr: fare,
      reference,
      referenceKey,
      slipPath,
      duplicateTripIds: duplicates,
      status: "submitted",
      attempts: Number(prior?.attempts ?? 0) + 1,
      lastRejectReason: prior?.rejectReason ?? null,
      submittedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.update(tripRef, {
      qrPayment: {status: "submitted", submittedAt: FieldValue.serverTimestamp()},
      updatedAt: FieldValue.serverTimestamp(),
    });
    return fare;
  });
  return {tripId, status: "submitted", amountLkr};
});

async function reviewRideQrPayment(request: CallableRequest, approve: boolean) {
  const uid = requireUid(request);
  await assertAdmin(uid);
  const tripId = requireId(request.data?.tripId, "tripId");
  const reason = String(request.data?.reason ?? "").trim().slice(0, 300);
  if (!approve && !reason) {
    throw new HttpsError("invalid-argument", "Write why it is rejected.");
  }
  const db = getFirestore();
  const tripRef = db.collection("trips").doc(tripId);
  const payRef = db.collection("qr_payments").doc(tripId);

  const pay = await db.runTransaction(async (tx) => {
    const payment = (await tx.get(payRef)).data();
    const trip = (await tx.get(tripRef)).data();
    if (!payment || !trip) {
      throw new HttpsError("not-found", "Payment not found.");
    }
    if (payment.status !== "submitted") {
      throw new HttpsError("failed-precondition", `Already ${payment.status}.`);
    }
    const alreadyPaid = trip.paymentStatus === "paid";
    if (approve && alreadyPaid) {
      throw new HttpsError(
        "failed-precondition",
        "This ride was already paid another way. Reject this one instead.",
      );
    }
    if (approve && tripFareLkr(trip) !== payment.amountLkr) {
      throw new HttpsError(
        "failed-precondition",
        "The ride fare changed after this was submitted. Reject it and ask the driver to send it again.",
      );
    }
    const status = approve ? "approved" : "rejected";
    tx.update(payRef, {
      status,
      rejectReason: approve ? null : reason,
      reviewedBy: uid,
      reviewedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.update(tripRef, {
      "qrPayment.status": status,
      "qrPayment.rejectReason": approve ? null : reason,
      "updatedAt": FieldValue.serverTimestamp(),
      // Moving off "cash" is what makes onTripCompletedCreditRider put the
      // fare (minus BRUM's fee) in the wallet instead of booking cash owed.
      ...(approve ? {
        originalPaymentMethod: trip.paymentMethod ?? null,
        paymentMethod: "bank_qr",
        paymentProvider: "bank_qr",
        paymentStatus: "paid",
        paidAt: FieldValue.serverTimestamp(),
        paymentUpdatedAt: FieldValue.serverTimestamp(),
      } : {}),
    });
    writeAdminAudit(tx, {
      action: approve ? "qr_payment_approved" : "qr_payment_rejected",
      actorUid: uid,
      targetType: "trip",
      targetId: tripId,
      before: {paymentStatus: trip.paymentStatus ?? null, paymentMethod: trip.paymentMethod ?? null},
      after: {qrStatus: status, amountLkr: payment.amountLkr},
      reason: reason || undefined,
      meta: {riderId: payment.riderId, reference: payment.reference},
    });
    return {...payment, alreadyPaid} as Record<string, unknown>;
  });

  // The money decision is saved; a failed message must not look like a failure.
  try {
    const amount = Number(pay.amountLkr);
    const label = String(pay.tripNumber ?? "your ride");
    await notifyRider({
      riderId: String(pay.riderId ?? ""),
      notificationId: `qr_${tripId}_${pay.attempts}_${approve ? "ok" : "no"}`,
      type: approve ? "qr_payment_approved" : "qr_payment_rejected",
      msg: {
        title: approve ? "qr_approved.title" : "qr_rejected.title",
        body: approve ? "qr_approved.body" : "qr_rejected.body",
        vars: {amount: formatRs(amount), reason, ...(pay.tripNumber ? {trip: label} : {})},
        keyVars: pay.tripNumber ? {} : {trip: "qr.your_ride"},
      },
      amountLkr: amount,
    });
    if (pay.customerId && !pay.alreadyPaid) {
      await db.collection("notifications").add({
        userId: pay.customerId,
        tripId,
        type: approve ? "ride_payment_confirmed" : "ride_payment_rejected",
        title: approve ? "Payment confirmed" : "We could not find your payment",
        body: approve ?
          `We received Rs. ${amount} for ${label}. Thank you.` :
          `Rs. ${amount} for ${label}: ${reason}`,
        read: false,
        createdAt: FieldValue.serverTimestamp(),
      });
    }
  } catch (err) {
    logger.error("QR payment notification failed", {err, tripId});
  }
  return {tripId, status: approve ? "approved" : "rejected"};
}

export const adminApproveRideQrPayment = onCall(
  {region: REGION},
  (request) => reviewRideQrPayment(request, true),
);

export const adminRejectRideQrPayment = onCall(
  {region: REGION},
  (request) => reviewRideQrPayment(request, false),
);
