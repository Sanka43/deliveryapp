/** Pure rules for starting a ride and for closing its payment. No Firestore here. */

export const START_PIN_MAX_ATTEMPTS = 5;
export const START_PIN_LOCK_MS = 2 * 60 * 1000;

export type StartPinCheck = {
  result: "ok" | "missing" | "wrong" | "locked";
  /** Wrong tries to store; 0 again once a lock starts or the PIN is right. */
  attempts: number;
  lockedUntilMs: number;
};

export function checkStartPin(args: {
  stored: string;
  typed: string;
  attempts: number;
  lockedUntilMs: number;
  nowMs: number;
}): StartPinCheck {
  const {stored, typed, lockedUntilMs, nowMs} = args;
  const attempts = Math.max(0, Math.floor(args.attempts) || 0);
  // Checked before the PIN, so a lucky guess during the lock gives nothing away.
  if (lockedUntilMs > nowMs) return {result: "locked", attempts, lockedUntilMs};
  if (!/^\d{4}$/.test(typed)) return {result: "missing", attempts, lockedUntilMs: 0};
  if (stored && typed === stored) return {result: "ok", attempts: 0, lockedUntilMs: 0};
  return attempts + 1 >= START_PIN_MAX_ATTEMPTS ?
    {result: "locked", attempts: 0, lockedUntilMs: nowMs + START_PIN_LOCK_MS} :
    {result: "wrong", attempts: attempts + 1, lockedUntilMs: 0};
}

/**
 * True while this ride keeps its rider from taking new jobs: finished, not
 * paid, and the rider has not reported that the customer did not pay.
 * `paymentLock` is set when the ride starts from a rider app that has the
 * payment screen; older apps could not get out of the lock.
 */
export function isWaitingForPayment(
  trip: Record<string, unknown> | null | undefined,
): boolean {
  if (!trip || trip.paymentLock !== true || trip.unpaidReport) return false;
  const paid = String(trip.paymentStatus ?? "").trim().toLowerCase();
  return String(trip.status ?? "").trim().toLowerCase() === "completed" &&
    paid !== "paid" && paid !== "refunded";
}

/**
 * Customer push text when the rider arrives. Apps that show the Start PIN
 * get a pointer to it; older apps (`startPinInApp === false`) cannot show
 * it, so the PIN goes in the push itself. Null keeps the default copy.
 */
export function arrivedStartPinBody(
  trip: Record<string, unknown> | null | undefined,
  pin: string | null | undefined,
): string | null {
  if (!trip || trip.startPinRequired !== true) return null;
  const code = String(pin ?? "").trim();
  if (trip.startPinInApp === false && /^\d{4}$/.test(code)) {
    return `Your rider has arrived. Tell them your Start PIN: ${code}`;
  }
  return "Open the app and tell your Start PIN to your rider.";
}
