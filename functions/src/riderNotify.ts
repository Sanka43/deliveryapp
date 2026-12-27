import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getMessaging} from "firebase-admin/messaging";
import * as logger from "firebase-functions/logger";
import {buildRiderPush, RIDE_OFFER_TTL_MS} from "./riderPushLogic";
import {pickLocale, renderRiderMsg, RiderMsg} from "./riderMessages";

/**
 * Shared rider inbox + push helpers. Every rider alert goes through here so
 * the text comes from the riderMessages catalog in the rider's own locale.
 * The rider doc is read once and gives both the token and the locale.
 */

export interface NotifyRiderInput {
  riderId: string;
  type: string;
  msg: RiderMsg;
  /** Inbox doc id; leave out to send the push only (ride / delivery offers). */
  notificationId?: string;
  amountLkr?: number;
  tripId?: string;
  orderId?: string;
  pickupLabel?: string;
  fareLkr?: number;
}

export async function notifyRider(input: NotifyRiderInput): Promise<void> {
  const riderId = input.riderId.trim();
  if (!riderId) {
    return;
  }
  const db = getFirestore();
  const rider = (await db.collection("riders").doc(riderId).get()).data();
  const {title, body} = renderRiderMsg(input.msg, pickLocale(rider));

  if (input.notificationId) {
    const inbox: Record<string, unknown> = {
      type: input.type,
      title,
      body,
      tripId: input.tripId ?? null,
      orderId: input.orderId ?? null,
      amountLkr: input.amountLkr ?? null,
      read: false,
      createdAt: FieldValue.serverTimestamp(),
    };
    await db.collection("riders").doc(riderId)
      .collection("notifications").doc(input.notificationId)
      .set(inbox, {merge: true});
  }

  const token = String(rider?.fcmToken ?? "").trim();
  if (!token) {
    return;
  }
  try {
    await getMessaging().send(buildRiderPush({
      token,
      pushSchema: rider?.pushSchema,
      type: input.type,
      title,
      body,
      tripId: input.tripId,
      orderId: input.orderId,
      pickupLabel: input.pickupLabel,
      fareLkr: input.fareLkr,
      expiresAtMs: input.type === "ride_request" ?
        Date.now() + RIDE_OFFER_TTL_MS : undefined,
    }));
  } catch (err) {
    logger.warn("Rider FCM send failed", {err, riderId});
  }
}
