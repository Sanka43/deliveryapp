import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import {assertAdmin} from "./adminAuth";
import {writeAdminAudit} from "./adminAudit";
import {
  computeOrderMoney,
  CASH_LIMIT_KEYS,
  diffFields,
  LOCKED_ORDER_STATUSES,
  parseFeeUpdate,
  parseOrderPatch,
  requireReason,
} from "./adminOrdersLogic";
import {assertOrderCanBeMarkedDelivered} from "./orderDelivery";
import {loadPlatformFeeConfig} from "./platformConfig";
import {refreshCashHolds} from "./riderCash";

const REGION = "asia-south1";

async function requireAdmin(
  request: {auth?: {uid: string} | undefined},
): Promise<string> {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }
  await assertAdmin(request.auth.uid);
  return request.auth.uid;
}

const lower = (v: unknown): string => String(v ?? "").trim().toLowerCase();

/**
 * Admin edit of an order. data: {orderId, patch: {status?, riderId?|null,
 * subtotal?, discount?, orderCommissionLkr?, baseDeliveryFeeLkr?,
 * riderCommissionLkr?, deliveryFee?, total?}, reason?, overrideTotal?}
 * -> {orderId, changed: boolean, changes: {before, after}}
 * - Unknown fields rejected; money must be whole LKR >= 0 (blank rejected).
 * - `total` is recomputed server-side; sending `total` needs
 *   overrideTotal:true plus a reason (audited).
 * - status:"delivered" must be sent alone, goes through the same guard as
 *   markOrderDelivered, and needs an assigned rider.
 * - delivered/completed/cancelled and soft-deleted orders are locked.
 */
export const adminUpdateOrder = onCall({region: REGION}, async (request) => {
  const adminUid = await requireAdmin(request);
  const orderId = String(request.data?.orderId ?? "").trim();
  if (!orderId || orderId.includes("/")) {
    throw new HttpsError("invalid-argument", "orderId is required.");
  }
  const patch = parseOrderPatch(request.data?.patch);
  const overrideTotal = request.data?.overrideTotal === true;
  const reason =
    overrideTotal || Object.keys(patch.money).length > 0
      ? requireReason(request.data?.reason)
      : String(request.data?.reason ?? "").trim().slice(0, 500);

  const db = getFirestore();
  const orderRef = db.collection("orders").doc(orderId);

  return await db.runTransaction(async (tx) => {
    const snap = await tx.get(orderRef);
    if (!snap.exists) {
      throw new HttpsError("not-found", "Order not found.");
    }
    const data = snap.data() ?? {};
    if (data.deletedAt) {
      throw new HttpsError("failed-precondition", "Order is deleted.");
    }
    const curStatus = lower(data.status);
    const update: Record<string, unknown> = {};

    if (patch.status === "delivered") {
      if (
        patch.riderId !== undefined ||
        Object.keys(patch.money).length > 0
      ) {
        throw new HttpsError(
          "invalid-argument",
          "Send status=delivered on its own.",
        );
      }
      if (curStatus === "delivered") {
        return {orderId, changed: false, changes: {before: {}, after: {}}};
      }
      const assigned = String(data.riderId ?? data.assignedRiderId ?? "").trim();
      if (!assigned) {
        throw new HttpsError(
          "failed-precondition",
          "Assign a rider before marking delivered.",
        );
      }
      assertOrderCanBeMarkedDelivered(data);
      update.status = "delivered";
      update.deliveredAt = FieldValue.serverTimestamp();
      update.riderStatusUpdatedAt = FieldValue.serverTimestamp();
    } else {
      if (LOCKED_ORDER_STATUSES.includes(curStatus)) {
        throw new HttpsError(
          "failed-precondition",
          `A ${curStatus} order cannot be edited.`,
        );
      }
      if (patch.status !== undefined && patch.status !== curStatus) {
        if (
          patch.status === "cancelled" &&
          lower(data.paymentStatus) === "paid" &&
          lower(data.paymentMethod) !== "cashondelivery"
        ) {
          throw new HttpsError(
            "failed-precondition",
            "Paid online orders must be cancelled through the refund flow.",
          );
        }
        update.status = patch.status;
      }
      if (patch.riderId !== undefined) {
        if (patch.riderId === null) {
          update.riderId = FieldValue.delete();
          update.assignedRiderId = FieldValue.delete();
        } else {
          const riderSnap = await tx.get(
            db.collection("riders").doc(patch.riderId),
          );
          const rs = lower(riderSnap.data()?.status);
          if (!riderSnap.exists || (rs !== "approved" && rs !== "active")) {
            throw new HttpsError(
              "failed-precondition",
              "Rider does not exist or is not approved.",
            );
          }
          update.riderId = patch.riderId;
          update.assignedRiderId = patch.riderId;
        }
      }
      if (Object.keys(patch.money).length > 0) {
        const {next, totalOverridden} = computeOrderMoney(
          data,
          patch.money,
          overrideTotal,
        );
        Object.assign(update, next);
        if (totalOverridden) {
          update.totalOverridden = true;
        }
      }
    }

    // Only fields that really change count (idempotent / no-op safe).
    const plain: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(update)) {
      if (v !== data[k] || typeof v === "object") {
        plain[k] = v;
      }
    }
    const watched = Object.keys(plain).filter(
      (k) =>
        !["deliveredAt", "riderStatusUpdatedAt"].includes(k) ||
        plain.status === "delivered",
    );
    if (watched.length === 0) {
      return {orderId, changed: false, changes: {before: {}, after: {}}};
    }
    const scalarAfter: Record<string, unknown> = {};
    const scalarBefore: Record<string, unknown> = {};
    for (const k of watched) {
      const v = plain[k];
      scalarAfter[k] =
        typeof v === "object" && v !== null ? "<server value>" : v;
      scalarBefore[k] = data[k] ?? null;
    }
    const changes = diffFields(scalarBefore, scalarAfter);
    plain.updatedAt = FieldValue.serverTimestamp();
    plain.lastAdminEditBy = adminUid;
    tx.update(orderRef, plain);
    writeAdminAudit(tx, {
      action: "order.update",
      actorUid: adminUid,
      targetType: "order",
      targetId: orderId,
      before: scalarBefore,
      after: scalarAfter,
      reason,
    });
    return {orderId, changed: true, changes};
  });
});

/**
 * Soft delete (no hard delete). data: {orderId, reason}
 * -> {orderId, alreadyDeleted: boolean}. Idempotent. Delivered/completed or
 * paid orders are refused (cancel/refund instead). Sets deletedAt/deletedBy/
 * deleteReason and writes an audit entry.
 */
export const adminSoftDeleteOrder = onCall(
  {region: REGION},
  async (request) => {
    const adminUid = await requireAdmin(request);
    const orderId = String(request.data?.orderId ?? "").trim();
    if (!orderId || orderId.includes("/")) {
      throw new HttpsError("invalid-argument", "orderId is required.");
    }
    const reason = requireReason(request.data?.reason);
    const db = getFirestore();
    const orderRef = db.collection("orders").doc(orderId);
    return await db.runTransaction(async (tx) => {
      const snap = await tx.get(orderRef);
      if (!snap.exists) {
        throw new HttpsError("not-found", "Order not found.");
      }
      const data = snap.data() ?? {};
      if (data.deletedAt) {
        return {orderId, alreadyDeleted: true};
      }
      const st = lower(data.status);
      if (
        st === "delivered" ||
        st === "completed" ||
        lower(data.paymentStatus) === "paid"
      ) {
        throw new HttpsError(
          "failed-precondition",
          "Delivered, completed or paid orders cannot be deleted. Cancel/refund instead.",
        );
      }
      tx.update(orderRef, {
        deletedAt: FieldValue.serverTimestamp(),
        deletedBy: adminUid,
        deleteReason: reason,
        updatedAt: FieldValue.serverTimestamp(),
      });
      writeAdminAudit(tx, {
        action: "order.softDelete",
        actorUid: adminUid,
        targetType: "order",
        targetId: orderId,
        before: {deletedAt: null, status: data.status ?? null},
        after: {deletedAt: "<server value>"},
        reason,
      });
      return {orderId, alreadyDeleted: false};
    });
  },
);

/**
 * Undo of adminSoftDeleteOrder. data: {orderId} -> {orderId, restored}.
 */
export const adminRestoreOrder = onCall({region: REGION}, async (request) => {
  const adminUid = await requireAdmin(request);
  const orderId = String(request.data?.orderId ?? "").trim();
  if (!orderId || orderId.includes("/")) {
    throw new HttpsError("invalid-argument", "orderId is required.");
  }
  const db = getFirestore();
  const orderRef = db.collection("orders").doc(orderId);
  return await db.runTransaction(async (tx) => {
    const snap = await tx.get(orderRef);
    if (!snap.exists) {
      throw new HttpsError("not-found", "Order not found.");
    }
    if (!snap.data()?.deletedAt) {
      return {orderId, restored: false};
    }
    tx.update(orderRef, {
      deletedAt: FieldValue.delete(),
      deletedBy: FieldValue.delete(),
      deleteReason: FieldValue.delete(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    writeAdminAudit(tx, {
      action: "order.restore",
      actorUid: adminUid,
      targetType: "order",
      targetId: orderId,
      before: {deletedAt: "<set>"},
      after: {deletedAt: null},
    });
    return {orderId, restored: true};
  });
});

/**
 * Validated partial fee update for platform_config/fees.
 * data: {fees: {serviceChargePercent?, rideCommissionType?,
 * rideCommissionLkr?, rideCommissionPercent?, orderRiderCommissionType?,
 * orderRiderCommissionLkr?, orderRiderCommissionPercent?,
 * maxRiderBrumOwedLkr?, maxRiderShopOwedLkr?, maxRiderCashOwedLkr? and
 * maxRiderCashInHandLkr? (both legacy single limits), minDeliveryFeeLkr?,
 * pricePerKmLkr?, shopMonthlyCommissionPercent?, ipgFeePercent?,
 * emergencyFeeLkr?}, reason}
 * -> {changed: boolean, changes: {before, after}}.
 * Blank/NaN/out-of-range is an error (never coerced to 0). Percents 0-100;
 * commission types are "fixed" or "percent"; changing an owed limit also
 * refreshes every affected rider's hold flag.
 * LKR whole numbers; minDeliveryFeeLkr/pricePerKmLkr must be >= 1.
 */
export const adminUpdatePlatformFees = onCall(
  {region: REGION},
  async (request) => {
    const adminUid = await requireAdmin(request);
    const fees = parseFeeUpdate(request.data?.fees);
    const reason = requireReason(request.data?.reason);
    const db = getFirestore();
    const ref = db.collection("platform_config").doc("fees");
    const result = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const cur = snap.data() ?? {};
      const changes = diffFields(cur, fees as Record<string, unknown>);
      if (Object.keys(changes.after).length === 0) {
        return {changed: false, changes};
      }
      tx.set(
        ref,
        {
          ...changes.after,
          // Legacy fields the old form deleted on every save.
          orderCommissionLkr: FieldValue.delete(),
          riderCommissionLkr: FieldValue.delete(),
          updatedAt: FieldValue.serverTimestamp(),
          updatedBy: adminUid,
        },
        {merge: true},
      );
      writeAdminAudit(tx, {
        action: "platformFees.update",
        actorUid: adminUid,
        targetType: "platform_config",
        targetId: "fees",
        before: changes.before,
        after: changes.after,
        reason,
      });
      return {changed: true, changes};
    });
    if (
      CASH_LIMIT_KEYS.some((key) => key in result.changes.after)
    ) {
      try {
        await refreshCashHolds((await loadPlatformFeeConfig()).cashOwedLimits);
      } catch (err) {
        // The limit is saved; a failed refresh must not report it as lost.
        logger.error("Could not refresh rider cash holds", err);
      }
    }
    return result;
  },
);

/**
 * Idempotent rider approval. data: {riderId} -> {riderId, alreadyApproved}.
 * Only flips status; the free trial is granted exactly once by the existing
 * onRiderApprovalGrantFreeTrial trigger (no client-written active_plan, and
 * freeTrialClaimed is no longer pre-set, which used to make the trigger skip).
 * Re-approving an approved/active rider is a no-op with no audit entry.
 */
export const adminApproveRider = onCall({region: REGION}, async (request) => {
  const adminUid = await requireAdmin(request);
  const riderId = String(request.data?.riderId ?? "").trim();
  if (!riderId || riderId.includes("/")) {
    throw new HttpsError("invalid-argument", "riderId is required.");
  }
  const db = getFirestore();
  const ref = db.collection("riders").doc(riderId);
  return await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) {
      throw new HttpsError("not-found", "Rider not found.");
    }
    const prev = lower(snap.data()?.status);
    if (prev === "approved" || prev === "active") {
      return {riderId, alreadyApproved: true};
    }
    tx.update(ref, {
      status: "approved",
      online: false,
      approvedAt: FieldValue.serverTimestamp(),
      approvedBy: adminUid,
      updatedAt: FieldValue.serverTimestamp(),
    });
    writeAdminAudit(tx, {
      action: "rider.approve",
      actorUid: adminUid,
      targetType: "rider",
      targetId: riderId,
      before: {status: snap.data()?.status ?? null},
      after: {status: "approved"},
    });
    return {riderId, alreadyApproved: false};
  });
});
