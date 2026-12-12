import {HttpsError} from "firebase-functions/v2/https";
import {isRiderFeeType, RiderFeeType} from "./riderFeeLogic";

/** Pure validation for the admin money/status callables (unit-tested). */

export const MAX_LKR = 10_000_000;

export const ORDER_MONEY_FIELDS = [
  "subtotal",
  "discount",
  "orderCommissionLkr",
  "baseDeliveryFeeLkr",
  "riderCommissionLkr",
  "deliveryFee",
  "total",
] as const;
export type OrderMoneyField = (typeof ORDER_MONEY_FIELDS)[number];

export const ADMIN_EDITABLE_ORDER_STATUSES = [
  "placed",
  "confirmed",
  "preparing",
  "ready",
  "out_for_delivery",
  "on_the_way",
  "completed",
  "cancelled",
  "delivered",
] as const;

/** Orders in these states are financially settled: no status/money edits. */
export const LOCKED_ORDER_STATUSES = ["delivered", "completed", "cancelled"];

/**
 * Parses one whole-LKR amount. Rejects blank, null, NaN, negatives,
 * fractions and absurd values — never coerces to 0.
 */
export function parseLkr(
  raw: unknown,
  label: string,
  opts: {min?: number; max?: number} = {},
): number {
  const min = opts.min ?? 0;
  const max = opts.max ?? MAX_LKR;
  let n: number;
  if (typeof raw === "number") {
    n = raw;
  } else if (typeof raw === "string" && raw.trim() !== "") {
    n = Number(raw.trim());
  } else {
    throw new HttpsError("invalid-argument", `${label} is required.`);
  }
  if (!Number.isFinite(n)) {
    throw new HttpsError("invalid-argument", `${label} must be a number.`);
  }
  if (!Number.isInteger(n)) {
    throw new HttpsError("invalid-argument", `${label} must be a whole number.`);
  }
  if (n < min || n > max) {
    throw new HttpsError(
      "invalid-argument",
      `${label} must be between ${min} and ${max}.`,
    );
  }
  return n;
}

function isRecord(v: unknown): v is Record<string, unknown> {
  return typeof v === "object" && v !== null && !Array.isArray(v);
}

export type OrderPatchInput = {
  status?: string;
  /** string = assign, null = unassign */
  riderId?: string | null;
  money: Partial<Record<OrderMoneyField, number>>;
};

/** Whitelists and validates the `patch` of adminUpdateOrder. */
export function parseOrderPatch(raw: unknown): OrderPatchInput {
  if (!isRecord(raw)) {
    throw new HttpsError("invalid-argument", "patch is required.");
  }
  const allowed = new Set<string>([
    "status",
    "riderId",
    ...ORDER_MONEY_FIELDS,
  ]);
  for (const k of Object.keys(raw)) {
    if (!allowed.has(k)) {
      throw new HttpsError("invalid-argument", `Field "${k}" is not editable.`);
    }
  }
  const out: OrderPatchInput = {money: {}};
  if ("status" in raw) {
    const s = typeof raw.status === "string" ? raw.status.trim().toLowerCase() : "";
    if (!(ADMIN_EDITABLE_ORDER_STATUSES as readonly string[]).includes(s)) {
      throw new HttpsError("invalid-argument", "Unknown order status.");
    }
    out.status = s;
  }
  if ("riderId" in raw) {
    if (raw.riderId === null) {
      out.riderId = null;
    } else if (typeof raw.riderId === "string" && raw.riderId.trim() !== "") {
      const id = raw.riderId.trim();
      if (id.length > 128 || id.includes("/")) {
        throw new HttpsError("invalid-argument", "Invalid riderId.");
      }
      out.riderId = id;
    } else {
      throw new HttpsError(
        "invalid-argument",
        "riderId must be a rider id, or null to unassign.",
      );
    }
  }
  for (const f of ORDER_MONEY_FIELDS) {
    if (f in raw) {
      out.money[f] = parseLkr(raw[f], f);
    }
  }
  if (
    out.status === undefined &&
    out.riderId === undefined &&
    Object.keys(out.money).length === 0
  ) {
    throw new HttpsError("invalid-argument", "Nothing to update.");
  }
  return out;
}

/**
 * Applies validated money edits on top of the stored order. When the client
 * does not send `total`, the server shifts the stored total by the change in
 * (subtotal - discount + deliveryFee), so service/emergency/gateway fees baked
 * into the stored total are preserved. An explicit `total` is accepted only
 * with `allowTotalOverride` (audited).
 */
export function computeOrderMoney(
  stored: Record<string, unknown>,
  money: Partial<Record<OrderMoneyField, number>>,
  allowTotalOverride: boolean,
): {next: Partial<Record<OrderMoneyField, number>>; totalOverridden: boolean} {
  const num = (v: unknown): number => {
    const n = Number(v);
    return Number.isFinite(n) ? n : 0;
  };
  const cur = (f: OrderMoneyField): number => num(stored[f]);
  const eff = (f: OrderMoneyField): number => money[f] ?? cur(f);

  if (eff("discount") > eff("subtotal")) {
    throw new HttpsError("invalid-argument", "discount cannot exceed subtotal.");
  }
  const next: Partial<Record<OrderMoneyField, number>> = {...money};
  delete next.total;
  const base = (): number =>
    eff("subtotal") - eff("discount") + eff("deliveryFee");
  const prevBase =
    cur("subtotal") - cur("discount") + cur("deliveryFee");
  const baseChanged =
    "subtotal" in money || "discount" in money || "deliveryFee" in money;
  let totalOverridden = false;
  if (money.total !== undefined) {
    if (!allowTotalOverride) {
      throw new HttpsError(
        "invalid-argument",
        "total is computed by the server; send overrideTotal with a reason to set it manually.",
      );
    }
    next.total = money.total;
    totalOverridden = true;
  } else if (baseChanged) {
    next.total = Math.max(0, cur("total") + (base() - prevBase));
  }
  return {next, totalOverridden};
}

export type FeeKey =
  | "serviceChargePercent"
  | "rideCommissionType"
  | "rideCommissionLkr"
  | "rideCommissionPercent"
  | "orderRiderCommissionType"
  | "orderRiderCommissionLkr"
  | "orderRiderCommissionPercent"
  | "maxRiderBrumOwedLkr"
  | "maxRiderShopOwedLkr"
  | "maxRiderCashOwedLkr"
  | "maxRiderCashInHandLkr"
  | "minDeliveryFeeLkr"
  | "pricePerKmLkr"
  | "shopMonthlyCommissionPercent"
  | "ipgFeePercent"
  | "emergencyFeeLkr";

const PERCENT_KEYS: FeeKey[] = [
  "serviceChargePercent",
  "shopMonthlyCommissionPercent",
  "ipgFeePercent",
  "rideCommissionPercent",
  "orderRiderCommissionPercent",
];
const FEE_TYPE_KEYS: FeeKey[] = [
  "rideCommissionType",
  "orderRiderCommissionType",
];
/** Changing any of these can start or lift a rider's hold. */
export const CASH_LIMIT_KEYS: FeeKey[] = [
  "maxRiderBrumOwedLkr",
  "maxRiderShopOwedLkr",
  "maxRiderCashOwedLkr",
  "maxRiderCashInHandLkr",
];
const LKR_KEYS: FeeKey[] = [
  "rideCommissionLkr",
  "orderRiderCommissionLkr",
  ...CASH_LIMIT_KEYS,
  "emergencyFeeLkr",
];
/** Must be > 0: platformConfig.ts silently falls back to defaults for <= 0. */
const POSITIVE_LKR_KEYS: FeeKey[] = ["minDeliveryFeeLkr", "pricePerKmLkr"];

/** Validates a partial fee update. Blank/invalid is an error, never 0. */
export function parseFeeUpdate(raw: unknown): Partial<Record<FeeKey, number | RiderFeeType>> {
  if (!isRecord(raw)) {
    throw new HttpsError("invalid-argument", "fees is required.");
  }
  const out: Partial<Record<FeeKey, number | RiderFeeType>> = {};
  for (const k of Object.keys(raw)) {
    if (FEE_TYPE_KEYS.includes(k as FeeKey)) {
      const type = raw[k];
      if (!isRiderFeeType(type)) {
        throw new HttpsError("invalid-argument", `${k} must be "fixed" or "percent".`);
      }
      out[k as FeeKey] = type;
    } else if (PERCENT_KEYS.includes(k as FeeKey)) {
      const v = typeof raw[k] === "string" ? String(raw[k]).trim() : raw[k];
      if (v === "" || v === null || v === undefined) {
        throw new HttpsError("invalid-argument", `${k} is required.`);
      }
      const n = Number(v);
      if (!Number.isFinite(n) || n < 0 || n > 100) {
        throw new HttpsError("invalid-argument", `${k} must be 0-100.`);
      }
      out[k as FeeKey] = n;
    } else if (LKR_KEYS.includes(k as FeeKey)) {
      out[k as FeeKey] = parseLkr(raw[k], k, {max: 1_000_000});
    } else if (POSITIVE_LKR_KEYS.includes(k as FeeKey)) {
      out[k as FeeKey] = parseLkr(raw[k], k, {min: 1, max: 1_000_000});
    } else {
      throw new HttpsError("invalid-argument", `Unknown fee "${k}".`);
    }
  }
  if (Object.keys(out).length === 0) {
    throw new HttpsError("invalid-argument", "No fees to update.");
  }
  return out;
}

/** Keys whose value differs, as {key: {from, to}} for the audit log. */
export function diffFields(
  before: Record<string, unknown>,
  after: Record<string, unknown>,
): {before: Record<string, unknown>; after: Record<string, unknown>} {
  const b: Record<string, unknown> = {};
  const a: Record<string, unknown> = {};
  for (const k of Object.keys(after)) {
    if (before[k] !== after[k]) {
      b[k] = before[k] ?? null;
      a[k] = after[k] ?? null;
    }
  }
  return {before: b, after: a};
}

export function requireReason(raw: unknown, minLen = 3): string {
  const r = typeof raw === "string" ? raw.trim() : "";
  if (r.length < minLen) {
    throw new HttpsError(
      "invalid-argument",
      `A reason (at least ${minLen} characters) is required.`,
    );
  }
  return r.slice(0, 500);
}
