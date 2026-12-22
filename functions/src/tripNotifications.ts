import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getMessaging} from "firebase-admin/messaging";
import {onDocumentCreated, onDocumentUpdated} from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";
import {runTieredDispatch} from "./dispatchTiers";
import {arrivedStartPinBody, isWaitingForPayment} from "./rideStartPinLogic";
import {buildRiderPush, RIDE_OFFER_TTL_MS} from "./riderPushLogic";

const REGION = "asia-south1";

const TRIP_STATUS_COPY: Record<string, {title: string; body: string}> = {
  accepted: {
    title: "Driver assigned",
    body: "Your rider is on the way to pickup.",
  },
  arrived: {
    title: "Driver arrived",
    body: "Your rider has arrived at the pickup point.",
  },
  in_progress: {
    title: "Trip started",
    body: "You are on the way to your destination.",
  },
  completed: {
    title: "Trip completed",
    body: "Thanks for riding with BRUM.",
  },
  cancelled: {
    title: "Trip cancelled",
    body: "Your ride was cancelled.",
  },
};

async function writeCustomerInbox(input: {
  userId: string;
  tripId: string;
  type: string;
  title: string;
  body: string;
  status?: string;
}): Promise<void> {
  if (!input.userId) {
    return;
  }
  await getFirestore().collection("notifications").add({
    userId: input.userId,
    tripId: input.tripId,
    type: input.type,
    title: input.title,
    body: input.body,
    status: input.status ?? null,
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  });
}

async function writeRiderInbox(input: {
  riderId: string;
  notificationId: string;
  type: string;
  title: string;
  body: string;
  tripId?: string;
  orderId?: string;
  amountLkr?: number;
}): Promise<void> {
  const riderId = input.riderId.trim();
  if (!riderId) {
    return;
  }
  await getFirestore()
    .collection("riders")
    .doc(riderId)
    .collection("notifications")
    .doc(input.notificationId)
    .set(
      {
        type: input.type,
        title: input.title,
        body: input.body,
        tripId: input.tripId ?? null,
        orderId: input.orderId ?? null,
        amountLkr: input.amountLkr ?? null,
        read: false,
        createdAt: FieldValue.serverTimestamp(),
      },
      {merge: true},
    );
}

async function sendPushToCustomer(input: {
  customerId: string;
  tripId: string;
  title: string;
  body: string;
  status?: string;
}): Promise<void> {
  const customerSnap = await getFirestore()
    .collection("customers")
    .doc(input.customerId)
    .get();
  const token = String(customerSnap.data()?.fcmToken ?? "").trim();
  if (!token) {
    logger.warn("No customer FCM token for trip update", {
      customerId: input.customerId,
      tripId: input.tripId,
    });
    return;
  }

  try {
    await getMessaging().send({
      token,
      notification: {title: input.title, body: input.body},
      data: {
        tripId: input.tripId,
        screen: "ride_tracking",
        status: input.status ?? "",
        title: input.title,
        body: input.body,
      },
      android: {priority: "high"},
      apns: {payload: {aps: {sound: "default"}}},
    });
  } catch (err) {
    logger.warn("Customer trip FCM failed", {err, tripId: input.tripId});
  }
}

async function sendPushToRider(input: {
  riderId: string;
  title: string;
  body: string;
  type: string;
  tripId?: string;
  orderId?: string;
  pickupLabel?: string;
  fareLkr?: number;
}): Promise<void> {
  const rider = (await getFirestore().collection("riders").doc(input.riderId).get()).data();
  const token = String(rider?.fcmToken ?? "").trim();
  if (!token) {
    return;
  }
  try {
    await getMessaging().send(buildRiderPush({
      ...input,
      token,
      pushSchema: rider?.pushSchema,
      expiresAtMs: input.type === "ride_request" ?
        Date.now() + RIDE_OFFER_TTL_MS : undefined,
    }));
  } catch (err) {
    logger.warn("Rider FCM failed", {err, riderId: input.riderId});
  }
}

/**
 * Customer + rider alerts when passenger trip status changes.
 */
export const onTripStatusUpdatedNotify = onDocumentUpdated(
  {document: "trips/{tripId}", region: REGION},
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) {
      return;
    }

    const prevStatus = String(before.status ?? "").trim().toLowerCase();
    const nextStatus = String(after.status ?? "").trim().toLowerCase();
    if (!nextStatus || prevStatus === nextStatus) {
      return;
    }

    const tripId = event.params.tripId;
    const customerId = String(after.customerId ?? "").trim();
    const riderId = String(after.riderId ?? after.assignedRiderId ?? "").trim();
    const copy = {...(TRIP_STATUS_COPY[nextStatus] ?? {
      title: "Ride update",
      body: `Status: ${nextStatus}`,
    })};
    if (nextStatus === "arrived" && after.startPinRequired === true) {
      // The PIN stays in the app when the app can show it (a lock screen is
      // easy to read); older apps get it in the push or they could never start.
      let pin: string | null = null;
      if (after.startPinInApp === false) {
        try {
          const pinSnap = await getFirestore()
            .doc(`trips/${event.params.tripId}/start_pin/code`).get();
          pin = String(pinSnap.data()?.code ?? "") || null;
        } catch (e) {
          logger.warn("start PIN read failed", {tripId: event.params.tripId, e});
        }
      }
      copy.body = arrivedStartPinBody(after, pin) ?? copy.body;
    }

    const tasks: Array<Promise<unknown>> = [];

    if (customerId) {
      tasks.push(
        writeCustomerInbox({
          userId: customerId,
          tripId,
          type: "ride_status",
          title: copy.title,
          body: copy.body,
          status: nextStatus,
        }),
      );
      tasks.push(
        sendPushToCustomer({
          customerId,
          tripId,
          title: copy.title,
          body: copy.body,
          status: nextStatus,
        }),
      );
    }

    if (riderId && (nextStatus === "cancelled" || nextStatus === "completed")) {
      const riderTitle =
        nextStatus === "cancelled" ? "Ride cancelled" : "Ride completed";
      const riderBody =
        nextStatus === "cancelled"
          ? "A passenger ride was cancelled."
          : isWaitingForPayment(after)
            ? "Confirm the payment to finish this ride and get new jobs."
            : "Trip finished — earnings will appear in your wallet.";
      tasks.push(
        writeRiderInbox({
          riderId,
          notificationId: `${tripId}_${nextStatus}`,
          type: "ride_update",
          title: riderTitle,
          body: riderBody,
          tripId,
        }),
      );
      tasks.push(
        sendPushToRider({
          riderId,
          title: riderTitle,
          body: riderBody,
          type: "ride_update",
          tripId,
        }),
      );
    }

    await Promise.all(tasks);
  },
);

/**
 * Notifies nearby matching online riders when a passenger trip is created.
 */
export const onTripCreatedNotifyRiders = onDocumentCreated(
  {document: "trips/{tripId}", region: REGION, timeoutSeconds: 120},
  async (event) => {
    const data = event.data?.data();
    if (!data) {
      return;
    }
    const status = String(data.status ?? "").trim().toLowerCase();
    const openForRiders = data.openForRiders === true;
    if (status !== "searching" || !openForRiders) {
      return;
    }
    const tripId = event.params.tripId;
    const vehicleType = String(data.vehicleType ?? "").trim().toLowerCase();
    const pickup = data.pickup as {lat?: number; lng?: number} | undefined;
    const pickupLat = Number(pickup?.lat);
    const pickupLng = Number(pickup?.lng);
    const pickupLabel = String((data.pickup as {address?: unknown} | undefined)?.address ?? "").trim();
    const fare = Number(data.estimatedFareLkr);
    const fareLkr = Number.isFinite(fare) && fare > 0 ? Math.round(fare) : undefined;

    const push = (riderId: string) =>
      sendPushToRider({
        riderId,
        title: "New Ride Request",
        body: pickupLabel && fareLkr !== undefined ?
          `Pickup: ${pickupLabel} · Rs. ${fareLkr}` :
          `New ${vehicleType ? vehicleType.toUpperCase() : "passenger"} ride nearby. Tap to view.`,
        type: "ride_request",
        tripId,
        pickupLabel: pickupLabel || undefined,
        fareLkr,
      });

    if (!Number.isFinite(pickupLat) || !Number.isFinite(pickupLng)) {
      // No pickup point → cannot rank by distance; skip pushes, the list
      // still shows the job (radius filter needs a pickup too).
      logger.warn("dispatch: trip without pickup coords", {tripId});
      return;
    }
    await runTieredDispatch({
      docPath: `trips/${tripId}`,
      pickupLat,
      pickupLng,
      vehicleType: vehicleType || undefined,
      stillOpen: (d) =>
        String(d.status ?? "").trim().toLowerCase() === "searching" &&
        d.openForRiders === true,
      push,
    });
  },
);

function coord(v: unknown): number {
  if (v === null || v === undefined || v === "") return NaN;
  const n = Number(v);
  return Number.isFinite(n) && n !== 0 ? n : NaN;
}

/**
 * Delivery jobs: when an order becomes `ready` and open for riders, push it
 * to the nearest riders first (2 → 5 → 10 km rings).
 */
export const onOrderReadyDispatchRiders = onDocumentUpdated(
  {document: "orders/{orderId}", region: REGION, timeoutSeconds: 120},
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;
    const isOpen = (d: FirebaseFirestore.DocumentData) =>
      String(d.status ?? "") === "ready" &&
      d.openForRiders === true &&
      String(d.fulfillmentMode ?? "delivery") !== "selfPickup" &&
      !String(d.assignedRiderId ?? d.riderId ?? "").trim();
    // Fire once, on the transition into "open for riders".
    if (isOpen(before) || !isOpen(after)) return;

    const orderId = event.params.orderId;
    const pickupLat = coord(after.pickupLatitude);
    const pickupLng = coord(after.pickupLongitude);
    if (!Number.isFinite(pickupLat) || !Number.isFinite(pickupLng)) {
      logger.warn("dispatch: order without pickup coords", {orderId});
      return;
    }
    const store = String(after.storeName ?? "").trim();
    await runTieredDispatch({
      docPath: `orders/${orderId}`,
      pickupLat,
      pickupLng,
      stillOpen: isOpen,
      push: (riderId) =>
        sendPushToRider({
          riderId,
          title: "New Delivery Request",
          body: store ?
            `Pickup at ${store} nearby. Tap to view.` :
            "New delivery nearby. Tap to view.",
          type: "delivery_request",
          orderId,
        }),
    });
  },
);
