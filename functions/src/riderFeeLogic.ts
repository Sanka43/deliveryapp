/**
 * Pure "what does the rider pay the platform for this job" math. No
 * firebase-admin import on purpose; riderFee.ts wraps it.
 *
 * A subscription plan is optional. A rider with an active plan pays nothing
 * per job. Everyone else pays per job: either a flat rupee amount or a
 * percentage of the hire, whichever the admin picked in
 * `platform_config/fees`. Rides and deliveries have separate rates.
 *
 * The rate is locked on the trip/order (`riderFee`) when a rider takes the
 * job, so an admin rate change or a plan expiring mid-ride never changes what
 * the rider was shown when they accepted.
 */

export type RiderFeeType = "fixed" | "percent";

export type RiderFeeRate = {
  type: RiderFeeType;
  /** Whole rupees when fixed, 0-100 when percent. */
  value: number;
};

export type RiderFeeSource = "per_ride" | "subscription";

/** Stored on `trips/{id}.riderFee` and `orders/{id}.riderFee`. */
export type LockedRiderFee = RiderFeeRate & {
  source: RiderFeeSource;
  riderId: string;
};

export function isRiderFeeType(raw: unknown): raw is RiderFeeType {
  return raw === "fixed" || raw === "percent";
}

/**
 * Config fields to a usable rate. Anything but a valid "percent" setup falls
 * back to the flat amount, which is how every config saved before percentages
 * existed behaves.
 */
export function resolveFeeRate(args: {
  type: unknown;
  fixedLkr: number;
  percent: unknown;
}): RiderFeeRate {
  const percent = Number(args.percent);
  if (
    args.type === "percent" &&
    args.percent != null &&
    args.percent !== "" &&
    Number.isFinite(percent) &&
    percent >= 0 &&
    percent <= 100
  ) {
    return {type: "percent", value: percent};
  }
  return {type: "fixed", value: Math.max(0, Math.round(args.fixedLkr) || 0)};
}

/** Whole rupees the platform keeps out of `amountLkr`. Never above it. */
export function computeRiderFeeLkr(rate: RiderFeeRate, amountLkr: unknown): number {
  const amount = Math.round(Number(amountLkr));
  if (!Number.isFinite(amount) || amount <= 0) {
    return 0;
  }
  const raw = rate.type === "percent" ?
    Math.round((amount * rate.value) / 100) :
    Math.round(rate.value);
  return Number.isFinite(raw) ? Math.min(amount, Math.max(0, raw)) : 0;
}

/** Same test as the rider app's `RiderActivePlan.isActive`. Trials count. */
export function isPlanActive(
  plan: {status?: unknown; expiresAtMs: number | null} | null,
  atMs: number,
): boolean {
  return (
    plan != null &&
    String(plan.status ?? "").trim().toLowerCase() === "active" &&
    plan.expiresAtMs != null &&
    plan.expiresAtMs > atMs
  );
}

export function buildRiderFee(args: {
  riderId: string;
  rate: RiderFeeRate;
  hasActivePlan: boolean;
}): LockedRiderFee {
  return args.hasActivePlan ?
    {type: "fixed", value: 0, source: "subscription", riderId: args.riderId} :
    {...args.rate, source: "per_ride", riderId: args.riderId};
}

/** The fee locked for this rider, or null when absent, malformed or someone else's. */
export function readLockedRiderFee(
  raw: unknown,
  riderId: string,
): LockedRiderFee | null {
  if (raw == null || typeof raw !== "object") {
    return null;
  }
  const f = raw as Record<string, unknown>;
  const value = f.value;
  if (
    f.riderId !== riderId ||
    !isRiderFeeType(f.type) ||
    typeof value !== "number" ||
    !Number.isFinite(value) ||
    value < 0 ||
    (f.type === "percent" && value > 100)
  ) {
    return null;
  }
  return {
    type: f.type,
    value,
    source: f.source === "subscription" ? "subscription" : "per_ride",
    riderId,
  };
}

const TERMINAL_STATUSES = new Set(["completed", "delivered", "cancelled", "rejected"]);

export function assignedRiderId(job: Record<string, unknown>): string {
  return String(job.riderId ?? job.assignedRiderId ?? "").trim();
}

/** The rider whose fee still has to be locked on this job, or null. */
export function riderNeedingFeeLock(
  job: Record<string, unknown> | undefined,
): string | null {
  if (!job || TERMINAL_STATUSES.has(String(job.status ?? "").trim().toLowerCase())) {
    return null;
  }
  const riderId = assignedRiderId(job);
  return riderId && readLockedRiderFee(job.riderFee, riderId) == null ? riderId : null;
}
