/**
 * Pure rider cash-in-hand math. No firebase-admin import on purpose — the
 * callables and triggers in riderCash.ts / riderEarnings.ts wrap these in
 * Firestore transactions, mirroring the vendorStatsLogic.ts split.
 *
 * The model in one line: `wallet.balanceLkr` is what the *platform* owes the
 * rider, so a job whose money the rider physically pocketed never credits it.
 * Instead the collected cash lands in `cashInHandLkr`, and the slice that must
 * reach admin (shop product cash + service charge + ride commission) lands in
 * `cashOwedToAdminLkr`. The shop's product cash inside that slice is also
 * tracked as `cashOwedShopLkr`, because the two parts have separate limits: a
 * few COD orders carry far more shop money than many rides carry fees.
 */

/** Flat LKR the platform keeps per completed passenger ride. */
export const DEFAULT_RIDE_COMMISSION_LKR = 0;

/** Flat LKR the platform keeps per delivered food order, out of the delivery fee. */
export const DEFAULT_ORDER_RIDER_COMMISSION_LKR = 0;

/** Default for both owed limits: BRUM fees, and shop money from COD orders. */
export const DEFAULT_MAX_CASH_OWED_LKR = 7000;

/** Upper bound accepted from admin config, matching the fare-config caps. */
export const MAX_CONFIGURABLE_LKR = 1000000;

/**
 * Ledger entries a single settlement may cover.
 *
 * Confirming writes one update per entry, one per covered order, plus the
 * settlement, the rider doc, and a ledger row — so the worst case is
 * 2N + 3 writes against Firestore's 500-per-transaction limit. 200 keeps that
 * at 403 with room to spare; a rider carrying more than 200 unsettled jobs
 * simply hands over in two batches rather than hitting a failed confirm.
 */
export const MAX_SETTLEMENT_ENTRIES = 200;

export type RiderCashCounters = {
  cashInHandLkr: number;
  cashOwedToAdminLkr: number;
  /** Shop product cash inside `cashOwedToAdminLkr`; the rest is BRUM's own. */
  cashOwedShopLkr: number;
  cashPendingSettlementLkr: number;
  /**
   * Rupees the rider has already handed over beyond what they owed at the
   * time (e.g. a CDM deposit only accepts round-hundred notes, so Rs. 702
   * owed gets rounded up to an Rs. 800 deposit) — netted against the next
   * job's owed slice in `applyCashEntry` instead of sitting unaccounted for.
   */
  cashAdvanceCreditLkr: number;
};

/** Component split of a CashEntryAmounts' owedLkr, for display + settlement bucketing. */
export type CashOwedBreakdown = {
  /** Shop's product cost the rider must return (orders only; 0 for rides). */
  productCashLkr: number;
  /** Service charge collected but owed back to the platform (orders only; 0 for rides). */
  serviceChargeLkr: number;
  /**
   * Platform's cut of what the rider collected: the per-ride fee for
   * passenger trips, or the per-order delivery fee cut for food orders. Named for its ride origin, but shared by both job types — the
   * settlement math (riderRequestCashSettlement) and the rider app already
   * sum it generically across entry types.
   */
  rideCommissionLkr: number;
};

export type CashEntryAmounts = {
  /** Cash the rider physically took from the customer. */
  cashLkr: number;
  /** Of that, what must reach admin. Always equals the sum of `breakdown`. */
  owedLkr: number;
  /** Component split of owedLkr. */
  breakdown: CashOwedBreakdown;
};

/** What a rider may owe before new jobs stop. Each is separate; 0 = no limit. */
export type CashOwedLimits = {
  /** Service charge + ride/delivery fees. */
  brumLkr: number;
  /** Shop product cash from COD orders. */
  shopLkr: number;
};

export type CashHoldReason = "brum" | "shop" | "both";

export type CashSettlementAction = "confirmed" | "rejected";

/** One open ledger entry as seen by entry selection — just enough to budget against. */
export type SettlementEntryForSelection = {
  id: string;
  owedLkr: number;
};

export type EntrySelectionResult = {
  selectedIds: string[];
  amountLkr: number;
};

function toWholeLkr(value: unknown): number {
  const n = Math.round(Number(value));
  return Number.isFinite(n) ? n : 0;
}

function clampNonNegative(value: number): number {
  return value > 0 ? value : 0;
}

/**
 * Reads a whole-rupee config knob, falling back when it is missing, not a
 * number, negative, or implausibly large. Same guard shape as
 * loadPlatformFeeConfig's serviceChargePercent handling.
 */
export function readLkrConfig(raw: unknown, fallback: number): number {
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0 || n > MAX_CONFIGURABLE_LKR) {
    return fallback;
  }
  return Math.round(n);
}

/** Splits the total owed into BRUM's part and the shops' part. */
export function splitCashOwed(
  counters: Pick<RiderCashCounters, "cashOwedToAdminLkr" | "cashOwedShopLkr">,
): {brumLkr: number; shopLkr: number} {
  const total = clampNonNegative(toWholeLkr(counters.cashOwedToAdminLkr));
  const shopLkr = Math.min(
    total,
    clampNonNegative(toWholeLkr(counters.cashOwedShopLkr)),
  );
  return {brumLkr: total - shopLkr, shopLkr};
}

/**
 * Which owed limit the rider is over, or null while clear. Their own earnings
 * in hand don't count: a cash ride they keep 90% of must not block them for
 * the 90%. Strictly greater than: a rider sitting exactly on a limit is still
 * clear.
 */
export function cashHoldReason(
  counters: Pick<RiderCashCounters, "cashOwedToAdminLkr" | "cashOwedShopLkr">,
  limits: CashOwedLimits,
): CashHoldReason | null {
  const owed = splitCashOwed(counters);
  const over = (value: number, limit: number): boolean =>
    toWholeLkr(limit) > 0 && value > toWholeLkr(limit);
  const brum = over(owed.brumLkr, limits.brumLkr);
  const shop = over(owed.shopLkr, limits.shopLkr);
  if (brum && shop) {
    return "both";
  }
  return brum ? "brum" : shop ? "shop" : null;
}

/**
 * Shop product cash in one ledger entry. Entries written before `breakdown`
 * existed were 100% product cash for orders and 100% commission for rides.
 */
export function shopCashInEntry(entry: {
  type?: unknown;
  owedLkr?: unknown;
  breakdown?: unknown;
}): number {
  const b = entry.breakdown;
  if (b && typeof b === "object") {
    return clampNonNegative(
      toWholeLkr((b as Record<string, unknown>).productCashLkr ?? 0),
    );
  }
  return entry.type === "order_cash" ?
    clampNonNegative(toWholeLkr(entry.owedLkr)) :
    0;
}

/**
 * Cash the rider ends up holding after a passenger trip. `null` for trips
 * where the platform collected the money (PayHere) — those credit the wallet
 * instead.
 */
export function cashEntryForTrip(args: {
  fareLkr: unknown;
  commissionLkr: unknown;
  paymentMethod: unknown;
}): CashEntryAmounts | null {
  const method = String(args.paymentMethod ?? "").trim().toLowerCase();
  if (method !== "cash") {
    return null;
  }
  const cashLkr = clampNonNegative(toWholeLkr(args.fareLkr));
  if (cashLkr <= 0) {
    return null;
  }
  // Commission can never exceed the fare actually collected, otherwise a
  // misconfigured flat rate would invent debt on a cheap ride.
  const owedLkr = Math.min(cashLkr, clampNonNegative(toWholeLkr(args.commissionLkr)));
  return {
    cashLkr,
    owedLkr,
    breakdown: {productCashLkr: 0, serviceChargeLkr: 0, rideCommissionLkr: owedLkr},
  };
}

/**
 * Cash the rider ends up holding after a delivery. `null` when the customer
 * already paid online — nothing changed hands at the door.
 *
 * `amountDueFromCustomerLkr` is written by completeDeliveryOrder for
 * vendor-manual / actual-trip orders; plain COD orders don't have it, so the
 * order `total` is the honest fallback for what the rider collected.
 */
export function cashEntryForOrder(args: {
  amountDueFromCustomerLkr: unknown;
  totalLkr: unknown;
  productCashLkr: unknown;
  serviceChargeLkr: unknown;
  paymentStatus: unknown;
  /** Platform's delivery commission for this order, out of the delivery fee. Defaults to 0. */
  riderCommissionLkr?: unknown;
}): CashEntryAmounts | null {
  const paid = String(args.paymentStatus ?? "").trim().toLowerCase() === "paid";
  if (paid) {
    return null;
  }
  const due = Number(args.amountDueFromCustomerLkr);
  const collected = Number.isFinite(due) ?
    toWholeLkr(due) :
    toWholeLkr(args.totalLkr);
  const cashLkr = clampNonNegative(collected);
  if (cashLkr <= 0) {
    return null;
  }
  const productCashLkr = clampNonNegative(toWholeLkr(args.productCashLkr));
  const serviceChargeLkr = clampNonNegative(toWholeLkr(args.serviceChargeLkr));
  // amountDueFromCustomer (= cashLkr) is always productCashLkr + serviceCharge +
  // deliveryFee, and deliveryFee is never negative, so productCash + serviceCharge
  // can never exceed cashLkr in practice. The commission comes out of that
  // remaining deliveryFee slice, capped so it can never dip into the shop's or
  // platform's own share.
  const deliveryFeeLkr = clampNonNegative(cashLkr - productCashLkr - serviceChargeLkr);
  const riderCommissionLkr = Math.min(
    deliveryFeeLkr,
    clampNonNegative(toWholeLkr(args.riderCommissionLkr ?? 0)),
  );
  const owedLkr = Math.min(cashLkr, productCashLkr + serviceChargeLkr + riderCommissionLkr);
  return {
    cashLkr,
    owedLkr,
    breakdown: {productCashLkr, serviceChargeLkr, rideCommissionLkr: riderCommissionLkr},
  };
}

/**
 * Nets `creditLkr` off an entry's owed amount, taking it from the rider
 * commission first, then the service charge, then the product cost —
 * commission is the platform's own share, so it's the cleanest thing to
 * offset against cash the rider already advanced to the platform, leaving
 * the shop's product-cost figure untouched as long as any credit remains
 * after commission and service charge are exhausted.
 */
function applyCreditToEntry(
  entry: CashEntryAmounts,
  creditLkr: number,
): CashEntryAmounts {
  let remaining = creditLkr;
  const breakdown: CashOwedBreakdown = {...entry.breakdown};
  for (const key of (
    ["rideCommissionLkr", "serviceChargeLkr", "productCashLkr"] as const
  )) {
    if (remaining <= 0) {
      break;
    }
    const take = Math.min(breakdown[key], remaining);
    breakdown[key] -= take;
    remaining -= take;
  }
  return {
    cashLkr: entry.cashLkr,
    owedLkr: entry.owedLkr - creditLkr,
    breakdown,
  };
}

/**
 * Counters after a cash job is recorded, plus the resulting hold state.
 *
 * Any advance credit on the rider's account (from a prior over-deposit) is
 * applied to this entry's owed slice first — the rider already handed that
 * money over, so it shouldn't be asked for again. `cashInHandLkr` still
 * grows by the entry's full cash, since the rider is still physically
 * holding what the customer paid; only the debt side nets down.
 */
export function applyCashEntry(args: {
  counters: RiderCashCounters;
  entry: CashEntryAmounts;
  limits: CashOwedLimits;
}): {counters: RiderCashCounters; holdActive: boolean; entry: CashEntryAmounts} {
  const availableCreditLkr = clampNonNegative(
    toWholeLkr(args.counters.cashAdvanceCreditLkr),
  );
  const creditAppliedLkr = Math.min(availableCreditLkr, args.entry.owedLkr);
  const netEntry = creditAppliedLkr > 0 ?
    applyCreditToEntry(args.entry, creditAppliedLkr) :
    args.entry;

  const counters: RiderCashCounters = {
    cashInHandLkr: clampNonNegative(
      toWholeLkr(args.counters.cashInHandLkr) + args.entry.cashLkr,
    ),
    cashOwedToAdminLkr: clampNonNegative(
      toWholeLkr(args.counters.cashOwedToAdminLkr) + netEntry.owedLkr,
    ),
    cashOwedShopLkr: clampNonNegative(
      toWholeLkr(args.counters.cashOwedShopLkr) +
        netEntry.breakdown.productCashLkr,
    ),
    cashPendingSettlementLkr: clampNonNegative(
      toWholeLkr(args.counters.cashPendingSettlementLkr),
    ),
    cashAdvanceCreditLkr: clampNonNegative(availableCreditLkr - creditAppliedLkr),
  };
  return {
    counters,
    holdActive: cashHoldReason(counters, args.limits) !== null,
    entry: netEntry,
  };
}

/**
 * Chooses which open ledger entries (already ordered oldest-first, as
 * `riderRequestCashSettlement` queries them) a handover covers.
 *
 * `budgetLkr` of `null` means "everything" — every entry is taken, matching
 * the original all-or-nothing behavior. Given a budget (a rider declaring
 * they can only bring part of what they owe), entries are taken oldest-first
 * up to that budget, stopping *before* an entry that would exceed it — a
 * settlement only ever covers whole jobs, never a partial slice of one, so
 * each entry's later order/trip status transition on confirm stays
 * unambiguous. If the budget can't cover even the oldest entry, nothing is
 * selected; the caller rejects the request rather than forcing a rider to
 * hand over more than they declared they have.
 */
export function selectEntriesForSettlement(
  entries: SettlementEntryForSelection[],
  budgetLkr: number | null,
): EntrySelectionResult {
  if (budgetLkr == null) {
    return {
      selectedIds: entries.map((e) => e.id),
      amountLkr: entries.reduce((sum, e) => sum + e.owedLkr, 0),
    };
  }
  const selectedIds: string[] = [];
  let amountLkr = 0;
  for (const entry of entries) {
    if (amountLkr + entry.owedLkr > budgetLkr) {
      break;
    }
    selectedIds.push(entry.id);
    amountLkr += entry.owedLkr;
  }
  return {selectedIds, amountLkr};
}

/**
 * Settlement outcome math. Confirming clears the covered cash and the owed
 * slice; rejecting only releases the pending lock so the rider can try again.
 * Idempotent for a replayed terminal status, like applyWithdrawalSettlement.
 */
export function applyCashSettlement(args: {
  action: CashSettlementAction;
  status: string;
  amountLkr: number;
  cashCoveredLkr: number;
  /** Shop product cash inside `amountLkr`. */
  shopCashLkr: number;
  /**
   * What the rider declared they were bringing when they requested this
   * settlement — may exceed `amountLkr` (the sum of whole jobs it actually
   * covered) when they rounded up to match note denominations. The excess
   * becomes advance credit once confirmed. Omit/null when they didn't
   * declare a budget (handed over everything owed, so there's no excess).
   */
  declaredAmountLkr?: number | null;
  counters: RiderCashCounters;
  limits: CashOwedLimits;
}): {
  alreadyDone: boolean;
  nextStatus: CashSettlementAction;
  counters: RiderCashCounters;
  holdActive: boolean;
  creditAddedLkr: number;
} {
  const status = String(args.status ?? "").trim().toLowerCase();
  const amount = toWholeLkr(args.amountLkr);
  const cashCovered = toWholeLkr(args.cashCoveredLkr);
  if (amount < 0 || cashCovered <= 0) {
    throw Object.assign(new Error("Invalid settlement amount."), {
      code: "invalid-argument",
    });
  }

  const current: RiderCashCounters = {
    cashInHandLkr: toWholeLkr(args.counters.cashInHandLkr),
    cashOwedToAdminLkr: toWholeLkr(args.counters.cashOwedToAdminLkr),
    cashOwedShopLkr: toWholeLkr(args.counters.cashOwedShopLkr),
    cashPendingSettlementLkr: toWholeLkr(args.counters.cashPendingSettlementLkr),
    cashAdvanceCreditLkr: clampNonNegative(
      toWholeLkr(args.counters.cashAdvanceCreditLkr),
    ),
  };
  const holdFor = (counters: RiderCashCounters): boolean =>
    cashHoldReason(counters, args.limits) !== null;

  if (status === args.action) {
    return {
      alreadyDone: true,
      nextStatus: args.action,
      counters: current,
      holdActive: holdFor(current),
      creditAddedLkr: 0,
    };
  }
  if (status !== "requested") {
    throw Object.assign(
      new Error(`Cannot mark ${args.action} from "${status || "none"}".`),
      {code: "failed-precondition"},
    );
  }

  if (args.action === "rejected") {
    const counters: RiderCashCounters = {
      ...current,
      cashPendingSettlementLkr: 0,
    };
    return {
      alreadyDone: false,
      nextStatus: "rejected",
      counters,
      holdActive: holdFor(counters),
      creditAddedLkr: 0,
    };
  }

  const creditAddedLkr = clampNonNegative(
    toWholeLkr(args.declaredAmountLkr ?? 0) - amount,
  );
  const counters: RiderCashCounters = {
    cashInHandLkr: clampNonNegative(current.cashInHandLkr - cashCovered),
    cashOwedToAdminLkr: clampNonNegative(current.cashOwedToAdminLkr - amount),
    cashOwedShopLkr: clampNonNegative(
      current.cashOwedShopLkr - toWholeLkr(args.shopCashLkr),
    ),
    cashPendingSettlementLkr: 0,
    cashAdvanceCreditLkr: current.cashAdvanceCreditLkr + creditAddedLkr,
  };
  return {
    alreadyDone: false,
    nextStatus: "confirmed",
    counters,
    holdActive: holdFor(counters),
    creditAddedLkr,
  };
}
