import {randomBytes} from "crypto";
import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {onSchedule} from "firebase-functions/v2/scheduler";
import * as logger from "firebase-functions/logger";
import {
  computeFareBreakdown,
  haversineKm,
  loadFareTable,
  loadValidQuote,
  payHereCheckoutHash,
  payHereConfig,
  RideVehicleType,
} from "./rideFare";
import {isQrPaymentSubmitted, parseRidePaymentChoice} from "./qrPaymentLogic";
import {isWaitingForPayment} from "./rideStartPinLogic";
import {sanitizeDriverNote} from "./rideNoteLogic";
import {reserveTrackingNumber} from "./trackingNumber";

/** How long a ride can sit unclaimed in "searching" before auto-cancelling. */
export const SEARCH_TIMEOUT_MS = 15 * 60 * 1000;

/**
 * Beyond this distance from the pinned drop-off, completing the ride needs
 * the customer's drop-off PIN — otherwise a rider could mark a ride
 * "completed" from anywhere, with no proof the passenger was actually
 * dropped off.
 */
const DROPOFF_PROXIMITY_KM = 0.15;

/** Extra distance under this is treated as GPS noise, not a real detour. */
const EXTRA_DISTANCE_NOISE_KM = 0.05;

function generate4DigitCode(): string {
  const n = randomBytes(2).readUInt16BE(0) % 10000;
  return n.toString().padStart(4, "0");
}

function tripCreatedAtMillis(value: unknown): number | null {
  if (value instanceof Timestamp) {
    return value.toMillis();
  }
  if (value instanceof Date) {
    return value.getTime();
  }
  return null;
}

const MAX_WAITING_EVENTS = 50;

export type ClosedWaitingInterval = {
  closed: boolean;
  midRideWaitingSec: number;
  deltaSec: number;
  event: {
    reason: string;
    startedAt: Timestamp;
    endedAt: Timestamp;
    durationSec: number;
  } | null;
};

/**
 * Closes any active `waitingStartedAt` interval on a trip document using [nowMs]
 * and folds its elapsed seconds into `midRideWaitingSec`. Safe to call when no
 * wait timer is currently running.
 */
export function closeActiveWaitingInterval(
  data: Record<string, unknown>,
  nowMs: number,
): ClosedWaitingInterval {
  const baseSec = Math.max(0, Math.floor(Number(data.midRideWaitingSec ?? 0)));
  const startedAt = data.waitingStartedAt as Timestamp | undefined;
  if (startedAt && typeof startedAt.toMillis === "function") {
    const deltaSec = Math.max(0, Math.floor((nowMs - startedAt.toMillis()) / 1000));
    const reason =
      String(data.waitingReason ?? "mid_ride").trim() || "mid_ride";
    return {
      closed: true,
      midRideWaitingSec: baseSec + deltaSec,
      deltaSec,
      event: {
        reason,
        startedAt,
        endedAt: Timestamp.fromMillis(nowMs),
        durationSec: deltaSec,
      },
    };
  }
  return {
    closed: false,
    midRideWaitingSec: baseSec,
    deltaSec: 0,
    event: null,
  };
}

function appendWaitingEvent(
  existing: unknown,
  event: ClosedWaitingInterval["event"],
): Array<Record<string, unknown>> {
  const list = Array.isArray(existing) ?
    (existing as Array<Record<string, unknown>>) :
    [];
  if (!event) {
    return list.slice(-MAX_WAITING_EVENTS);
  }
  return [...list, event].slice(-MAX_WAITING_EVENTS);
}

function requirePhone(raw: unknown): string {
  const phone = String(raw ?? "").trim();
  if (phone.length < 8 || phone.length > 20) {
    throw new HttpsError(
      "invalid-argument",
      "A valid contact phone is required.",
    );
  }
  return phone;
}

export async function markTripPaidAndOpen(
  tripId: string,
  provider: string,
  transactionId?: string,
  paidAmountLkr?: number,
  paidCurrency?: string,
): Promise<void> {
  const ref = getFirestore().collection("trips").doc(tripId);
  await getFirestore().runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) {
      throw new HttpsError("not-found", "Trip not found.");
    }
    const data = snap.data()!;
    const status = String(data.status ?? "");
    if (status === "searching" || status === "accepted" || status === "arrived" ||
      status === "in_progress" || status === "completed") {
      return;
    }
    if (status !== "draft_payment") {
      throw new HttpsError(
        "failed-precondition",
        `Trip cannot be paid from status ${status}.`,
      );
    }
    if (paidAmountLkr != null) {
      const expectedFare = Math.floor(Number(data.estimatedFareLkr ?? NaN));
      if (!Number.isFinite(expectedFare)) {
        throw new HttpsError("failed-precondition", "Trip fare is missing.");
      }
      const currency = String(paidCurrency ?? "LKR").trim().toUpperCase();
      if (currency !== "LKR") {
        throw new HttpsError("failed-precondition", "Unsupported payment currency.");
      }
      // Compare to 2 decimal places (PayHere amount strings like "250.00").
      const paidCents = Math.round(Number(paidAmountLkr) * 100);
      const expectedCents = Math.round(expectedFare * 100);
      if (!Number.isFinite(paidCents) || paidCents !== expectedCents) {
        throw new HttpsError(
          "failed-precondition",
          `Paid amount ${paidAmountLkr} does not match trip fare ${expectedFare}.`,
        );
      }
    }
    const patch: Record<string, unknown> = {
      paymentStatus: "paid",
      paymentProvider: provider,
      paymentUpdatedAt: FieldValue.serverTimestamp(),
      paidAt: FieldValue.serverTimestamp(),
      status: "searching",
      openForRiders: true,
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (transactionId) {
      patch.paymentTransactionId = transactionId;
    }
    tx.update(ref, patch);
  });
}

/**
 * Books a trip that starts searching for a driver immediately — used for
 * both cash rides and PayHere rides. Online-pay trips are settled after
 * the trip is completed (see `createPayHereCheckoutForTrip`), not before
 * a driver is even matched, so both payment methods share this same
 * "create + start searching now" path.
 */
export const confirmCashRide = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to book a ride.");
    }
    const quoteId = String(request.data?.quoteId ?? "").trim();
    if (!quoteId) {
      throw new HttpsError("invalid-argument", "quoteId is required.");
    }
    const contactPhone = requirePhone(request.data?.contactPhone);
    const driverNote = sanitizeDriverNote(request.data?.driverNote);
    const {paymentMethod, paymentChoice} = parseRidePaymentChoice(
      request.data?.paymentMethod,
    );

    // Every ride needs a Start PIN. Older customer apps cannot show it, so
    // their arrival push carries the PIN instead (see tripNotifications).
    const startPinRequired = true;
    const startPinInApp = request.data?.supportsStartPin === true;

    const db = getFirestore();
    const activeTripSnap = await db
      .collection("trips")
      .where("customerId", "==", request.auth.uid)
      .where("status", "in", ["searching", "accepted", "arrived", "in_progress"])
      .orderBy("createdAt", "desc")
      .limit(1)
      .get();
    if (!activeTripSnap.empty) {
      throw new HttpsError(
        "failed-precondition",
        "You already have an active ride in progress.",
      );
    }

    const unpaidTripSnap = await db
      .collection("trips")
      .where("customerId", "==", request.auth.uid)
      .where("status", "==", "completed")
      .where("paymentMethod", "==", "payhere")
      .where("paymentStatus", "==", "pending")
      .orderBy("createdAt", "desc")
      .limit(20)
      .get();
    // A QR payment waiting on our own bank check is not the customer's debt.
    if (unpaidTripSnap.docs.some((d) => !isQrPaymentSubmitted(d.data()))) {
      throw new HttpsError(
        "failed-precondition",
        "Please settle payment for your previous ride before booking a new one.",
      );
    }

    // Online pay is settled after the ride, so the rider carries the risk if
    // it is never paid. Only customers who have already completed and paid
    // for a ride may use it; first rides must be cash.
    if (paymentMethod === "payhere") {
      const paidSnap = await db
        .collection("trips")
        .where("customerId", "==", request.auth.uid)
        .where("status", "==", "completed")
        .where("paymentStatus", "==", "paid")
        .limit(1)
        .get();
      if (paidSnap.empty) {
        throw new HttpsError(
          "failed-precondition",
          "Online payment unlocks after your first paid ride. Please choose cash for this ride.",
        );
      }
    }

    const quote = await loadValidQuote(quoteId, request.auth.uid);
    const tripRef = getFirestore().collection("trips").doc();
    const quoteRef = getFirestore().collection("ride_fare_quotes").doc(quoteId);
    const tripNumber = await getFirestore().runTransaction(async (tx) => {
      const quoteSnap = await tx.get(quoteRef);
      if (!quoteSnap.exists) {
        throw new HttpsError("not-found", "Fare quote not found.");
      }
      const q = quoteSnap.data()!;
      if (String(q.customerId) !== request.auth!.uid) {
        throw new HttpsError("permission-denied", "This quote is not yours.");
      }
      if (q.usedTripId) {
        throw new HttpsError("failed-precondition", "Fare quote already used.");
      }
      const expiresAt = q.expiresAt as {toMillis?: () => number} | undefined;
      if (!expiresAt?.toMillis || expiresAt.toMillis() < Date.now()) {
        throw new HttpsError("failed-precondition", "Fare quote expired.");
      }
      const number = await reserveTrackingNumber(tx, "trip", "Trip");
      tx.set(tripRef, {
        tripNumber: number,
        customerId: request.auth!.uid,
        contactPhone,
        driverNote,
        pickup: quote.pickup,
        dropoff: quote.dropoff,
        stops: quote.stops,
        vehicleType: quote.vehicleType,
        distanceKm: quote.distanceKm,
        estimatedFareLkr: quote.fareLkr,
        breakdown: quote.breakdown ?? null,
        fareQuoteId: quoteId,
        status: "searching",
        openForRiders: true,
        paymentMethod,
        paymentChoice,
        paymentStatus: "pending",
        startPinRequired,
        startPinInApp,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      const dropoffPin = generate4DigitCode();
      tx.set(tripRef.collection("dropoff_pin").doc("code"), {
        code: dropoffPin,
        createdAt: FieldValue.serverTimestamp(),
      });
      {
        // Never the same as the drop-off PIN, or hearing one gives both away.
        let startPin = generate4DigitCode();
        while (startPin === dropoffPin) startPin = generate4DigitCode();
        tx.set(tripRef.collection("start_pin").doc("code"), {
          code: startPin,
          createdAt: FieldValue.serverTimestamp(),
        });
      }
      tx.update(quoteRef, {
        usedTripId: tripRef.id,
        usedAt: FieldValue.serverTimestamp(),
      });
      return number;
    });

    return {tripId: tripRef.id, tripNumber, status: "searching"};
  },
);

export const createPayHereCheckout = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to pay for a ride.");
    }
    const quoteId = String(request.data?.quoteId ?? "").trim();
    if (!quoteId) {
      throw new HttpsError("invalid-argument", "quoteId is required.");
    }
    const contactPhone = requirePhone(request.data?.contactPhone);
    const driverNote = sanitizeDriverNote(request.data?.driverNote);
    const firstName = String(request.data?.firstName ?? "Customer").trim().slice(0, 80) || "Customer";
    const lastName = String(request.data?.lastName ?? "BRUM").trim().slice(0, 80) || "BRUM";
    const email = String(request.data?.email ?? "").trim();

    const quote = await loadValidQuote(quoteId, request.auth.uid);
    const cfg = payHereConfig();
    const tripRef = getFirestore().collection("trips").doc();
    const tripId = tripRef.id;
    const quoteRef = getFirestore().collection("ride_fare_quotes").doc(quoteId);
    const amount = quote.fareLkr.toFixed(2);
    const currency = "LKR";
    const hash = payHereCheckoutHash(
      cfg.merchantId,
      tripId,
      amount,
      currency,
      cfg.merchantSecret,
    );

    const tripNumber = await getFirestore().runTransaction(async (tx) => {
      const quoteSnap = await tx.get(quoteRef);
      if (!quoteSnap.exists) {
        throw new HttpsError("not-found", "Fare quote not found.");
      }
      const q = quoteSnap.data()!;
      if (String(q.customerId) !== request.auth!.uid) {
        throw new HttpsError("permission-denied", "This quote is not yours.");
      }
      if (q.usedTripId) {
        throw new HttpsError("failed-precondition", "Fare quote already used.");
      }
      const expiresAt = q.expiresAt as {toMillis?: () => number} | undefined;
      if (!expiresAt?.toMillis || expiresAt.toMillis() < Date.now()) {
        throw new HttpsError("failed-precondition", "Fare quote expired.");
      }
      const number = await reserveTrackingNumber(tx, "trip", "Trip");
      tx.set(tripRef, {
        tripNumber: number,
        customerId: request.auth!.uid,
        contactPhone,
        driverNote,
        pickup: quote.pickup,
        dropoff: quote.dropoff,
        stops: quote.stops,
        vehicleType: quote.vehicleType,
        distanceKm: quote.distanceKm,
        estimatedFareLkr: quote.fareLkr,
        breakdown: quote.breakdown ?? null,
        fareQuoteId: quoteId,
        status: "draft_payment",
        openForRiders: false,
        paymentMethod: "payhere",
        paymentStatus: "pending",
        paymentProvider: "payhere",
        customerFirstName: firstName,
        customerLastName: lastName,
        customerEmail: email || `${request.auth!.uid}@mnd.local`,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      tx.set(tripRef.collection("dropoff_pin").doc("code"), {
        code: generate4DigitCode(),
        createdAt: FieldValue.serverTimestamp(),
      });
      tx.update(quoteRef, {
        usedTripId: tripId,
        usedAt: FieldValue.serverTimestamp(),
      });
      return number;
    });

    const checkoutUrl = cfg.sandbox
      ? "https://sandbox.payhere.lk/pay/checkout"
      : "https://www.payhere.lk/pay/checkout";

    return {
      tripId,
      tripNumber,
      checkoutUrl,
      checkoutPageUrl: `${cfg.checkoutPageUrl}?type=trip&id=${encodeURIComponent(tripId)}`,
      fields: {
        merchant_id: cfg.merchantId,
        return_url: cfg.returnUrl,
        cancel_url: cfg.cancelUrl,
        notify_url: cfg.notifyUrl,
        order_id: tripId,
        items: `BRUM Ride ${tripNumber} (${quote.vehicleType})`,
        currency,
        amount,
        first_name: firstName,
        last_name: lastName,
        email: email || `${request.auth.uid}@mnd.local`,
        phone: contactPhone,
        address: quote.pickup.label.slice(0, 100),
        city: "Sri Lanka",
        country: "Sri Lanka",
        hash,
      },
    };
  },
);

/**
 * Assigned rider completes a passenger trip. Only flips `status` to
 * "completed" — payment is confirmed separately: cash trips move to "paid"
 * only when the rider explicitly confirms via `confirmCashRidePayment`
 * (they may not have collected the fare yet at the moment of completion);
 * PayHere trips are left `paymentStatus: "pending"` here — the customer pays
 * online afterward via `createPayHereCheckoutForTrip` / `markTripPaidAfterCompletion`.
 *
 * Requires the rider's current `riderLat`/`riderLng`. Within
 * [DROPOFF_PROXIMITY_KM] of the pinned drop-off, that's all this needs — the
 * ride is exactly where it was quoted to end. Farther than that, the rider
 * must also submit the customer's `dropoffCode` (shown in the customer app),
 * so a ride can't be marked delivered with no proof the passenger was
 * actually dropped off, and the final fare is topped up for any extra
 * distance beyond what was quoted (never discounted for a shorter drop).
 */
export const completeCashOrRideTrip = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to complete a trip.");
    }
    const riderUid = request.auth.uid;
    const tripId = String(request.data?.tripId ?? "").trim();
    if (!tripId) {
      throw new HttpsError("invalid-argument", "tripId is required.");
    }
    const riderLat = Number(request.data?.riderLat);
    const riderLng = Number(request.data?.riderLng);
    if (!Number.isFinite(riderLat) || !Number.isFinite(riderLng)) {
      throw new HttpsError(
        "invalid-argument",
        "Your current location is required to complete this trip.",
      );
    }
    const dropoffCode = String(request.data?.dropoffCode ?? "").trim();

    const tripRef = getFirestore().collection("trips").doc(tripId);
    const pinRef = tripRef.collection("dropoff_pin").doc("code");

    // Fare table lookups happen outside the transaction below (they hit a
    // different, cached document) — Firestore transactions retry on
    // contention, and re-running an unrelated read on every retry would
    // just be wasted work. loadFareTable() is safe to call unconditionally
    // even on the (common) at-location path, since it's a no-op there.
    const fareTable = await loadFareTable();

    // A wrong-code attempt must still persist its attempt count even though
    // the overall completion fails — and a thrown error inside
    // runTransaction discards every write staged in that attempt — so this
    // returns a result instead of throwing on a code problem, and the
    // caller throws afterward based on that result (mirrors
    // completeDeliveryOrder's guest-code verification).
    const result = await getFirestore().runTransaction(async (tx) => {
      const snap = await tx.get(tripRef);
      if (!snap.exists) {
        throw new HttpsError("not-found", "Trip not found.");
      }
      const data = snap.data()!;
      const status = String(data.status ?? "").trim().toLowerCase();
      if (status === "completed") {
        return {ok: true} as const;
      }
      if (status !== "in_progress") {
        throw new HttpsError(
          "failed-precondition",
          `Trip cannot be completed from status "${status}".`,
        );
      }

      const assigned = String(data.riderId ?? data.assignedRiderId ?? "").trim();
      if (!assigned || assigned !== riderUid) {
        throw new HttpsError(
          "permission-denied",
          "Only the assigned rider can complete this trip.",
        );
      }

      // Every intermediate stop must be visited (currentStopIndex advanced
      // to stops.length via the dedicated stop-advance path) before the
      // final leg can complete — mirrors the Firestore rules guard so a
      // rider can't finish a multi-stop ride mid-route through either path.
      const stops = Array.isArray(data.stops) ? data.stops : [];
      const currentStopIndex = Math.floor(Number(data.currentStopIndex ?? 0));
      if (stops.length > 0 && currentStopIndex < stops.length) {
        throw new HttpsError(
          "failed-precondition",
          "Visit every stop before completing this trip.",
        );
      }

      const dropoff = (data.dropoff ?? {}) as Record<string, unknown>;
      const dropoffLat = Number(dropoff.lat);
      const dropoffLng = Number(dropoff.lng);
      const distanceToDropoffKm =
        Number.isFinite(dropoffLat) && Number.isFinite(dropoffLng) ?
          haversineKm(riderLat, riderLng, dropoffLat, dropoffLng) :
          0;

      const patch: Record<string, unknown> = {
        status: "completed",
        completedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      };

      // Calculate pickup waiting time (minutes between rider arrival and trip start)
      let pickupWaitingMins = 0;
      const arrivedAt = data.arrivedAt as Timestamp | undefined;
      const startedAt = data.startedAt as Timestamp | undefined;
      if (arrivedAt?.toMillis && startedAt?.toMillis) {
        const diffMs = Math.max(0, startedAt.toMillis() - arrivedAt.toMillis());
        pickupWaitingMins = Math.floor(diffMs / 60000);
      }

      // Close any still-running mid-ride waiting timer and sum accumulated seconds
      const closedWait = closeActiveWaitingInterval(data, Date.now());
      const midRideWaitingMins = Math.floor(closedWait.midRideWaitingSec / 60);
      if (closedWait.closed) {
        patch.waitingEvents = appendWaitingEvent(
          data.waitingEvents,
          closedWait.event,
        );
      }

      let extraKm = 0;
      if (distanceToDropoffKm > DROPOFF_PROXIMITY_KM) {
        const pinSnap = await tx.get(pinRef);
        const storedCode = pinSnap.exists ?
          String(pinSnap.data()?.code ?? "") :
          "";
        // Trips created before this feature shipped have no PIN doc — don't
        // strand those in-flight rides with no way to ever complete them.
        if (storedCode) {
          if (!dropoffCode) {
            return {ok: false, reason: "requires_code"} as const;
          }
          if (dropoffCode !== storedCode) {
            tx.update(tripRef, {
              dropoffCodeAttempts: FieldValue.increment(1),
            });
            return {ok: false, reason: "wrong_code"} as const;
          }
        }

        // Bill for a genuinely farther drop-off — never discount a shorter
        // one, the passenger already agreed to the quoted fare for the
        // full trip. Compared from the last leg's own origin (the last
        // stop, or pickup with no stops), not the whole route, since only
        // the final leg's endpoint actually changed.
        const lastLegOrigin = stops.length > 0 ?
          (stops[stops.length - 1] as Record<string, unknown>) :
          (data.pickup as Record<string, unknown>);
        const originLat = Number(lastLegOrigin?.lat);
        const originLng = Number(lastLegOrigin?.lng);
        if (
          Number.isFinite(originLat) &&
          Number.isFinite(originLng) &&
          Number.isFinite(dropoffLat) &&
          Number.isFinite(dropoffLng)
        ) {
          const plannedLegKm = haversineKm(
            originLat,
            originLng,
            dropoffLat,
            dropoffLng,
          );
          const actualLegKm = haversineKm(
            originLat,
            originLng,
            riderLat,
            riderLng,
          );
          const rawExtra = actualLegKm - plannedLegKm;
          if (rawExtra > EXTRA_DISTANCE_NOISE_KM) {
            extraKm = rawExtra;
          }
        }

        patch.completedOffLocation = true;
        patch.actualDropoff = {lat: riderLat, lng: riderLng};
        patch.dropoffPinVerifiedAt = FieldValue.serverTimestamp();
      }

      const originalQuotedFare = Math.floor(Number(data.estimatedFareLkr ?? 0));
      const plannedDistanceKm = Number(data.distanceKm ?? 0);
      const actualDistanceKm =
        Math.round((plannedDistanceKm + extraKm) * 10) / 10;
      const vehicleType = String(data.vehicleType ?? "") as RideVehicleType;

      const finalBreakdown = computeFareBreakdown(
        vehicleType,
        actualDistanceKm,
        fareTable,
        stops.length,
        pickupWaitingMins,
        midRideWaitingMins,
      );
      const finalFareLkr = Math.max(
        originalQuotedFare,
        finalBreakdown.totalFareLkr,
      );

      patch.estimatedFareLkr = finalFareLkr;
      patch.breakdown = finalBreakdown;
      patch.pickupWaitingMins = pickupWaitingMins;
      patch.midRideWaitingSec = closedWait.midRideWaitingSec;
      patch.midRideWaitingMins = midRideWaitingMins;
      patch.waitingMins = pickupWaitingMins + midRideWaitingMins;
      patch.pickupWaitingFareLkr = finalBreakdown.pickupWaitingFareLkr;
      patch.midRideWaitingFareLkr = finalBreakdown.midRideWaitingFareLkr;
      patch.waitingFareLkr = finalBreakdown.waitingFareLkr;
      patch.waitingStartedAt = null;
      patch.waitingReason = null;

      if (extraKm > EXTRA_DISTANCE_NOISE_KM) {
        patch.extraDistanceKm = Math.round(extraKm * 100) / 100;
        patch.extraFareLkr = Math.max(0, finalFareLkr - originalQuotedFare);
      }

      // No new jobs until this ride is paid; onTripPaymentSettledFreeRider
      // takes it off again.
      const waiting = isWaitingForPayment({...data, ...patch});
      const riderRef = getFirestore().collection("riders").doc(riderUid);
      const riderExists = waiting && (await tx.get(riderRef)).exists;
      tx.update(tripRef, patch);
      // Phones are visible only while the ride is active (tripContacts.ts).
      tx.delete(tripRef.collection("contacts").doc("current"));
      if (riderExists) {
        tx.update(riderRef, {unpaidTripIds: FieldValue.arrayUnion(tripId)});
      }
      return {ok: true} as const;
    });

    if (!result.ok) {
      if (result.reason === "requires_code") {
        throw new HttpsError(
          "failed-precondition",
          "You're more than 100m from the drop-off. Ask the passenger " +
            "for their drop-off PIN (shown in their app) to complete " +
            "this ride.",
          {requiresCode: true},
        );
      }
      throw new HttpsError(
        "permission-denied",
        "Incorrect PIN. Ask the passenger to check their ride screen.",
        {requiresCode: true},
      );
    }

    return {tripId, status: "completed"};
  },
);

/**
 * Starts or stops mid-ride waiting on an `in_progress` passenger trip.
 * Uses server timestamps so neither client clock skew nor tampering can alter
 * billed waiting duration.
 */
export const setRideWaitingState = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to update waiting state.");
    }
    const riderUid = request.auth.uid;
    const tripId = String(request.data?.tripId ?? "").trim();
    if (!tripId) {
      throw new HttpsError("invalid-argument", "tripId is required.");
    }
    if (typeof request.data?.waiting !== "boolean") {
      throw new HttpsError("invalid-argument", "waiting boolean is required.");
    }
    const waiting = request.data.waiting as boolean;
    const rawReason = String(request.data?.reason ?? "mid_ride")
      .trim()
      .toLowerCase();
    const reason = rawReason === "stop" ? "stop" : "mid_ride";

    const tripRef = getFirestore().collection("trips").doc(tripId);
    const nowMs = Date.now();

    return await getFirestore().runTransaction(async (tx) => {
      const snap = await tx.get(tripRef);
      if (!snap.exists) {
        throw new HttpsError("not-found", "Trip not found.");
      }
      const data = snap.data()!;
      const assigned = String(data.riderId ?? data.assignedRiderId ?? "").trim();
      if (!assigned || assigned !== riderUid) {
        throw new HttpsError(
          "permission-denied",
          "Only the assigned rider can update waiting state for this trip.",
        );
      }
      const status = String(data.status ?? "").trim().toLowerCase();
      if (status !== "in_progress") {
        throw new HttpsError(
          "failed-precondition",
          `Waiting can only be toggled while in_progress (current status: "${status}").`,
        );
      }

      const existingStarted = data.waitingStartedAt as Timestamp | undefined;
      const baseSec = Math.max(0, Math.floor(Number(data.midRideWaitingSec ?? 0)));

      if (waiting) {
        if (existingStarted && typeof existingStarted.toMillis === "function") {
          return {
            tripId,
            waiting: true,
            midRideWaitingSec: baseSec,
            waitingStartedAtMs: existingStarted.toMillis(),
          };
        }
        const startedTs = Timestamp.fromMillis(nowMs);
        tx.update(tripRef, {
          waitingStartedAt: startedTs,
          waitingReason: reason,
          updatedAt: FieldValue.serverTimestamp(),
        });
        return {
          tripId,
          waiting: true,
          midRideWaitingSec: baseSec,
          waitingStartedAtMs: nowMs,
        };
      }

      const closed = closeActiveWaitingInterval(data, nowMs);
      if (!closed.closed) {
        return {
          tripId,
          waiting: false,
          midRideWaitingSec: baseSec,
          waitingStartedAtMs: null,
        };
      }
      tx.update(tripRef, {
        waitingStartedAt: null,
        waitingReason: null,
        midRideWaitingSec: closed.midRideWaitingSec,
        waitingEvents: appendWaitingEvent(data.waitingEvents, closed.event),
        updatedAt: FieldValue.serverTimestamp(),
      });
      return {
        tripId,
        waiting: false,
        midRideWaitingSec: closed.midRideWaitingSec,
        waitingStartedAtMs: null,
      };
    });
  },
);

/**
 * Advances an `in_progress` ride past the current intermediate stop, atomically
 * closing any active waiting timer (e.g. while stopped at that stop) so the
 * next leg starts cleanly with the accumulated waiting seconds persisted.
 */
export const advanceRideStop = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to advance stop.");
    }
    const riderUid = request.auth.uid;
    const tripId = String(request.data?.tripId ?? "").trim();
    if (!tripId) {
      throw new HttpsError("invalid-argument", "tripId is required.");
    }

    const tripRef = getFirestore().collection("trips").doc(tripId);
    const nowMs = Date.now();

    return await getFirestore().runTransaction(async (tx) => {
      const snap = await tx.get(tripRef);
      if (!snap.exists) {
        throw new HttpsError("not-found", "Trip not found.");
      }
      const data = snap.data()!;
      const assigned = String(data.riderId ?? data.assignedRiderId ?? "").trim();
      if (!assigned || assigned !== riderUid) {
        throw new HttpsError(
          "permission-denied",
          "Only the assigned rider can advance stops for this trip.",
        );
      }
      const status = String(data.status ?? "").trim().toLowerCase();
      if (status !== "in_progress") {
        throw new HttpsError(
          "failed-precondition",
          `Stops can only be advanced while in_progress (current status: "${status}").`,
        );
      }

      const stops = Array.isArray(data.stops) ? data.stops : [];
      const current = Math.floor(Number(data.currentStopIndex ?? 0));
      if (current >= stops.length) {
        throw new HttpsError("failed-precondition", "No more stops on this trip.");
      }

      const closed = closeActiveWaitingInterval(data, nowMs);
      const patch: Record<string, unknown> = {
        currentStopIndex: current + 1,
        updatedAt: FieldValue.serverTimestamp(),
      };
      if (closed.closed) {
        patch.waitingStartedAt = null;
        patch.waitingReason = null;
        patch.midRideWaitingSec = closed.midRideWaitingSec;
        patch.waitingEvents = appendWaitingEvent(
          data.waitingEvents,
          closed.event,
        );
      }
      tx.update(tripRef, patch);
      return {
        tripId,
        currentStopIndex: current + 1,
        midRideWaitingSec: closed.midRideWaitingSec,
      };
    });
  },
);

/**
 * Assigned rider confirms they collected cash for an already-`completed`
 * trip. The only place `paymentStatus` advances to "paid" for cash trips —
 * decoupled from `completeCashOrRideTrip` so the rider has an explicit
 * confirmation step instead of payment being assumed at completion time.
 * Idempotent: a no-op if already paid.
 */
export const confirmCashRidePayment = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to confirm payment.");
    }
    const riderUid = request.auth.uid;
    const tripId = String(request.data?.tripId ?? "").trim();
    if (!tripId) {
      throw new HttpsError("invalid-argument", "tripId is required.");
    }

    // The rider was warned that a QR payment is being checked and says the
    // customer paid cash instead.
    const replaceQr = request.data?.replaceQr === true;

    const tripRef = getFirestore().collection("trips").doc(tripId);

    await getFirestore().runTransaction(async (tx) => {
      const snap = await tx.get(tripRef);
      if (!snap.exists) {
        throw new HttpsError("not-found", "Trip not found.");
      }
      const data = snap.data()!;

      const assigned = String(data.riderId ?? data.assignedRiderId ?? "").trim();
      if (!assigned || assigned !== riderUid) {
        throw new HttpsError(
          "permission-denied",
          "Only the assigned rider can confirm payment for this trip.",
        );
      }

      const status = String(data.status ?? "").trim().toLowerCase();
      if (status !== "completed") {
        throw new HttpsError(
          "failed-precondition",
          `Trip must be completed before confirming payment (current status: "${status}").`,
        );
      }

      const paymentMethod = String(data.paymentMethod ?? "").trim().toLowerCase();
      if (paymentMethod !== "cash") {
        throw new HttpsError(
          "failed-precondition",
          "Only cash trips are confirmed this way.",
        );
      }

      if (String(data.paymentStatus ?? "").trim().toLowerCase() === "paid") {
        return;
      }
      const qrWaiting = isQrPaymentSubmitted(data);
      if (qrWaiting && !replaceQr) {
        throw new HttpsError(
          "failed-precondition",
          "A QR payment for this ride is being checked by BRUM.",
        );
      }
      if (qrWaiting) {
        tx.update(getFirestore().collection("qr_payments").doc(tripId), {
          status: "cancelled",
          cancelReason: "paid_cash",
          updatedAt: FieldValue.serverTimestamp(),
        });
      }

      tx.update(tripRef, {
        ...(qrWaiting ? {"qrPayment.status": "cancelled"} : {}),
        paymentStatus: "paid",
        paymentProvider: "cash",
        paidAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
    });

    return {tripId, paymentStatus: "paid"};
  },
);

/**
 * Confirms online payment for a PayHere trip that is already `completed`
 * (paid at the end of the ride, not before it was searched/matched). Called
 * by `payHereNotify`. Idempotent, mirrors `markExistingOrderPaidOnline`.
 */
export async function markTripPaidAfterCompletion(
  tripId: string,
  provider: string,
  transactionId?: string,
  paidAmountLkr?: number,
  paidCurrency?: string,
): Promise<void> {
  const ref = getFirestore().collection("trips").doc(tripId);
  await getFirestore().runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) {
      throw new HttpsError("not-found", "Trip not found.");
    }
    const data = snap.data()!;
    if (
      data.paymentStatus === "paid" &&
      transactionId &&
      data.paymentTransactionId === transactionId
    ) {
      return;
    }
    if (String(data.status ?? "") !== "completed") {
      throw new HttpsError(
        "failed-precondition",
        `Trip is not completed yet (status ${data.status}).`,
      );
    }
    if (paidAmountLkr != null) {
      const expectedFare = Math.floor(Number(data.estimatedFareLkr ?? NaN));
      if (!Number.isFinite(expectedFare)) {
        throw new HttpsError("failed-precondition", "Trip fare is missing.");
      }
      const currency = String(paidCurrency ?? "LKR").trim().toUpperCase();
      if (currency !== "LKR") {
        throw new HttpsError("failed-precondition", "Unsupported payment currency.");
      }
      const paidCents = Math.round(Number(paidAmountLkr) * 100);
      const expectedCents = Math.round(expectedFare * 100);
      if (!Number.isFinite(paidCents) || paidCents !== expectedCents) {
        throw new HttpsError(
          "failed-precondition",
          `Paid amount ${paidAmountLkr} does not match trip fare ${expectedFare}.`,
        );
      }
    }
    const patch: Record<string, unknown> = {
      paymentStatus: "paid",
      paymentProvider: provider,
      paymentUpdatedAt: FieldValue.serverTimestamp(),
      paidAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (transactionId) {
      patch.paymentTransactionId = transactionId;
    }
    tx.update(ref, patch);
  });
}

/**
 * Lets a customer pay online (PayHere) for a ride that already completed
 * with `paymentMethod: "payhere"` and is still unpaid. Reuses the trip's
 * existing id/estimated fare — the trip is only marked paid once
 * `payHereNotify` confirms payment via `markTripPaidAfterCompletion`.
 */
export const createPayHereCheckoutForTrip = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to pay for this ride.");
    }
    const uid = request.auth.uid;
    const tripId = String(request.data?.tripId ?? "").trim();
    if (!tripId) {
      throw new HttpsError("invalid-argument", "tripId is required.");
    }

    const db = getFirestore();
    const snap = await db.collection("trips").doc(tripId).get();
    if (!snap.exists) {
      throw new HttpsError("not-found", "Trip not found.");
    }
    const data = snap.data()!;
    if (String(data.customerId ?? "") !== uid) {
      throw new HttpsError(
        "permission-denied",
        "You are not allowed to pay for this trip.",
      );
    }
    if (String(data.paymentMethod ?? "") !== "payhere") {
      throw new HttpsError(
        "failed-precondition",
        "This trip is not set up for online payment.",
      );
    }
    if (data.paymentStatus === "paid") {
      throw new HttpsError("failed-precondition", "This trip is already paid.");
    }
    if (isQrPaymentSubmitted(data)) {
      throw new HttpsError(
        "failed-precondition",
        "Your QR payment is being checked. Please do not pay again.",
      );
    }
    if (String(data.status ?? "") !== "completed") {
      throw new HttpsError(
        "failed-precondition",
        `Trip cannot be paid online from status "${data.status}".`,
      );
    }

    const fareLkr = Math.floor(Number(data.estimatedFareLkr ?? NaN));
    if (!Number.isFinite(fareLkr)) {
      throw new HttpsError("failed-precondition", "Trip fare is missing.");
    }

    const cfg = payHereConfig();
    const amount = fareLkr.toFixed(2);
    const currency = "LKR";
    const hash = payHereCheckoutHash(
      cfg.merchantId,
      tripId,
      amount,
      currency,
      cfg.merchantSecret,
    );
    const checkoutUrl = cfg.sandbox
      ? "https://sandbox.payhere.lk/pay/checkout"
      : "https://www.payhere.lk/pay/checkout";
    const firstName = String(data.customerFirstName ?? "Customer");
    const lastName = String(data.customerLastName ?? "BRUM");
    const email = String(data.customerEmail ?? `${uid}@mnd.local`);

    return {
      tripId,
      checkoutUrl,
      checkoutPageUrl: `${cfg.checkoutPageUrl}?type=trip&id=${encodeURIComponent(tripId)}`,
      fields: {
        merchant_id: cfg.merchantId,
        return_url: cfg.returnUrl,
        cancel_url: cfg.cancelUrl,
        notify_url: cfg.notifyUrl,
        order_id: tripId,
        items: `BRUM Ride (${String(data.vehicleType ?? "")})`,
        currency,
        amount,
        first_name: firstName,
        last_name: lastName,
        email,
        phone: String(data.contactPhone ?? ""),
        address: "Sri Lanka",
        city: "Sri Lanka",
        country: "Sri Lanka",
        hash,
      },
    };
  },
);

/**
 * Auto-cancels a ride that's sat unclaimed in "searching" too long — no
 * driver ever accepted it — instead of leaving it open forever with no
 * backend backstop (the customer app's own "no drivers nearby" message is
 * client-side pacing only and doesn't touch the trip document). Reuses the
 * existing `openForRiders + status` composite index, so no new index is
 * needed.
 */
export const sweepStaleSearchingTrips = onSchedule(
  {
    schedule: "every 5 minutes",
    timeZone: "Asia/Colombo",
    region: "asia-south1",
    timeoutSeconds: 120,
    memory: "256MiB",
  },
  async () => {
    const db = getFirestore();
    const nowMs = Date.now();
    const snap = await db
      .collection("trips")
      .where("openForRiders", "==", true)
      .where("status", "==", "searching")
      .limit(200)
      .get();

    let cancelled = 0;
    for (const doc of snap.docs) {
      const data = doc.data();
      const createdMs = tripCreatedAtMillis(data.createdAt);
      if (createdMs == null || nowMs - createdMs < SEARCH_TIMEOUT_MS) {
        continue;
      }
      try {
        const didCancel = await db.runTransaction(async (tx) => {
          const fresh = await tx.get(doc.ref);
          const freshData = fresh.data();
          if (!freshData) {
            return false;
          }
          if (
            String(freshData.status ?? "") !== "searching" ||
            freshData.openForRiders !== true
          ) {
            // Claimed or cancelled by something else since the scan.
            return false;
          }
          tx.update(doc.ref, {
            status: "cancelled",
            openForRiders: false,
            cancelledBy: "system",
            cancelReason: "no_driver_found",
            cancelledAt: FieldValue.serverTimestamp(),
            updatedAt: FieldValue.serverTimestamp(),
          });
          return true;
        });
        if (!didCancel) {
          continue;
        }
        cancelled += 1;
        const customerId = String(data.customerId ?? "").trim();
        if (customerId) {
          await db.collection("notifications").add({
            userId: customerId,
            tripId: doc.id,
            type: "ride_timeout",
            title: "No drivers found",
            body: "We couldn't find a driver for your ride. Please try requesting again.",
            read: false,
            createdAt: FieldValue.serverTimestamp(),
          });
        }
      } catch (err) {
        logger.error("sweepStaleSearchingTrips: cancel failed", {
          err,
          tripId: doc.id,
        });
      }
    }

    logger.info("Stale searching-trip sweep complete", {
      scanned: snap.size,
      cancelled,
    });
  },
);

/**
 * Lets a passenger call the rider assigned to their own trip. Mirrors
 * getVendorOrderRiderContact/getCustomerOrderRiderContact — rider docs stay
 * locked to self/admin (PII), so this returns only {name, phone} for a
 * rider actually assigned to a trip that belongs to the calling customer.
 */
export const getCustomerTripRiderContact = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to view rider contact.");
    }
    const tripId = String(request.data?.tripId ?? "").trim();
    if (!tripId) {
      throw new HttpsError("invalid-argument", "tripId is required.");
    }

    const db = getFirestore();
    const tripSnap = await db.collection("trips").doc(tripId).get();
    if (!tripSnap.exists) {
      throw new HttpsError("not-found", "Trip not found.");
    }
    const trip = tripSnap.data()!;
    if (String(trip.customerId ?? "").trim() !== request.auth.uid) {
      throw new HttpsError(
        "permission-denied",
        "This trip does not belong to you.",
      );
    }

    const riderId = String(trip.riderId ?? trip.assignedRiderId ?? "").trim();
    if (!riderId) {
      throw new HttpsError(
        "failed-precondition",
        "No rider is assigned to this trip yet.",
      );
    }

    const riderSnap = await db.collection("riders").doc(riderId).get();
    if (!riderSnap.exists) {
      throw new HttpsError("not-found", "Rider profile not found.");
    }
    const rider = riderSnap.data()!;
    const name =
      String(rider.fullName ?? rider.name ?? "").trim().slice(0, 120) ||
      "Rider";
    const phone = String(rider.phone ?? "").trim();
    if (!phone) {
      throw new HttpsError("not-found", "Rider phone not available.");
    }

    return {name, phone};
  },
);


const CUSTOMER_CANCEL_REASONS = new Set([
  "customer_cancelled",
  "customer_refind",
  "changed_mind",
  "driver_too_far",
  "driver_not_coming",
  "wrong_pickup",
  "other",
]);

/**
 * Customer cancels their own trip. Done server-side (instead of a direct
 * client write) so the reason is whitelisted, `cancelledBy` is recorded, and
 * the assigned rider is notified when a ride they already accepted is pulled.
 *
 * `onlyIfSearching` lets "find another driver" flows cancel safely: if a
 * rider claimed the trip in the meantime, nothing is cancelled and the
 * caller gets `{cancelled: false, status}` instead.
 */
export const cancelRideTrip = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to cancel a ride.");
    }
    const uid = request.auth.uid;
    const tripId = String(request.data?.tripId ?? "").trim();
    if (!tripId) {
      throw new HttpsError("invalid-argument", "tripId is required.");
    }
    const rawReason = String(request.data?.reason ?? "customer_cancelled")
      .trim()
      .toLowerCase();
    const reason = CUSTOMER_CANCEL_REASONS.has(rawReason) ?
      rawReason :
      "customer_cancelled";
    const onlyIfSearching = request.data?.onlyIfSearching === true;

    const db = getFirestore();
    const ref = db.collection("trips").doc(tripId);
    const result = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) {
        throw new HttpsError("not-found", "Trip not found.");
      }
      const data = snap.data()!;
      if (String(data.customerId ?? "") !== uid) {
        throw new HttpsError("permission-denied", "This trip is not yours.");
      }
      const status = String(data.status ?? "");
      if (status === "cancelled") {
        return {cancelled: true, status, riderId: ""};
      }
      const cancellable = onlyIfSearching ?
        ["searching", "draft_payment"] :
        ["searching", "draft_payment", "accepted"];
      if (!cancellable.includes(status)) {
        if (onlyIfSearching) {
          return {cancelled: false, status, riderId: ""};
        }
        throw new HttpsError(
          "failed-precondition",
          status === "arrived" || status === "in_progress" ?
            "The rider is already on this trip, so it can't be cancelled here." :
            `Trip cannot be cancelled from status ${status}.`,
        );
      }
      const riderId = String(data.riderId ?? data.assignedRiderId ?? "").trim();
      tx.update(ref, {
        status: "cancelled",
        openForRiders: false,
        cancelledBy: "customer",
        cancelReason: reason,
        cancelledAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      tx.delete(ref.collection("contacts").doc("current"));
      return {cancelled: true, status, riderId};
    });

    if (result.cancelled && result.status === "accepted" && result.riderId) {
      await db.collection("notifications").add({
        userId: result.riderId,
        tripId,
        type: "ride_cancelled_by_customer",
        title: "Ride cancelled",
        body: "The passenger cancelled this ride.",
        read: false,
        createdAt: FieldValue.serverTimestamp(),
      });
    }
    return {cancelled: result.cancelled, status: result.status};
  },
);

const UNPAID_REMIND_1_MS = 30 * 60 * 1000;
const UNPAID_REMIND_2_MS = 24 * 60 * 60 * 1000;
const UNPAID_ESCALATE_MS = 7 * 24 * 60 * 60 * 1000;

/**
 * Chases completed online-pay rides that are still unpaid: a reminder after
 * 30 minutes, another after 24 hours, and an admin alert after 7 days. Each
 * stage is stamped on the trip so it only fires once.
 */
export const sweepUnpaidCompletedTrips = onSchedule(
  {
    schedule: "every 15 minutes",
    timeZone: "Asia/Colombo",
    region: "asia-south1",
    timeoutSeconds: 120,
    memory: "256MiB",
  },
  async () => {
    const db = getFirestore();
    const nowMs = Date.now();
    const snap = await db
      .collection("trips")
      .where("status", "==", "completed")
      .where("paymentMethod", "==", "payhere")
      .where("paymentStatus", "==", "pending")
      .limit(300)
      .get();

    let reminded = 0;
    let escalated = 0;
    for (const doc of snap.docs) {
      const data = doc.data();
      if (isQrPaymentSubmitted(data)) {
        continue;
      }
      const doneMs =
        tripCreatedAtMillis(data.completedAt) ??
        tripCreatedAtMillis(data.updatedAt);
      if (doneMs == null) {
        continue;
      }
      const age = nowMs - doneMs;
      const customerId = String(data.customerId ?? "").trim();
      const fare = Math.floor(Number(data.estimatedFareLkr ?? 0));
      try {
        if (age >= UNPAID_ESCALATE_MS && !data.unpaidEscalatedAt) {
          await db.collection("admin_alerts").doc(`unpaid_trip_${doc.id}`).set({
            type: "unpaid_ride",
            tripId: doc.id,
            customerId,
            riderId: String(data.riderId ?? data.assignedRiderId ?? ""),
            fareLkr: fare,
            createdAt: FieldValue.serverTimestamp(),
            read: false,
          }, {merge: true});
          await doc.ref.update({unpaidEscalatedAt: FieldValue.serverTimestamp()});
          escalated += 1;
        }
        const stage =
          age >= UNPAID_REMIND_2_MS ? 2 : age >= UNPAID_REMIND_1_MS ? 1 : 0;
        const field = stage === 2 ? "unpaidRemind2At" : "unpaidRemind1At";
        if (stage > 0 && customerId && !data[field]) {
          // Mark first, so a failed notification isn't re-sent every sweep.
          await doc.ref.update({[field]: FieldValue.serverTimestamp()});
          await db.collection("notifications").add({
            userId: customerId,
            tripId: doc.id,
            type: "ride_payment_due",
            title: "Payment due for your ride",
            body: `Please pay Rs. ${fare} for your completed ride. You can't book new rides until it's settled.`,
            read: false,
            createdAt: FieldValue.serverTimestamp(),
          });
          reminded += 1;
        }
      } catch (err) {
        logger.error("sweepUnpaidCompletedTrips failed", {err, tripId: doc.id});
      }
    }
    logger.info("Unpaid ride sweep complete", {
      scanned: snap.size,
      reminded,
      escalated,
    });
  },
);
