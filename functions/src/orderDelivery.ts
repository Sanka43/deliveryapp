import {HttpsError} from "firebase-functions/v2/https";

/**
 * Shared guard for moving an order to `delivered`. Used by the rider-facing
 * `markOrderDelivered` callable and by `adminUpdateOrder`, so both paths
 * enforce the same preconditions. The caller handles "already delivered"
 * (idempotent return) and who is allowed to act; this only validates the
 * order's own state.
 */
export function assertOrderCanBeMarkedDelivered(
  data: Record<string, unknown>,
): void {
  const status = String(data.status ?? "").trim().toLowerCase();
  if (String(data.deliveryFeeMode ?? "").trim() === "actual_trip") {
    throw new HttpsError(
      "failed-precondition",
      "This order must be completed with trip distance.",
    );
  }
  if (status !== "picked_up" && status !== "on_the_way") {
    throw new HttpsError(
      "failed-precondition",
      "Mark the order as picked up before delivering it.",
    );
  }
  const guest = (data.guestConfirmation ?? {}) as Record<string, unknown>;
  if (data.isGuestCustomer === true && guest.confirmed !== true) {
    throw new HttpsError(
      "failed-precondition",
      "Guest orders must be completed with the customer's code.",
    );
  }
}
