import assert from "node:assert/strict";
import {describe, it} from "node:test";
import {
  applyCashEntry,
  applyCashSettlement,
  cashEntryForOrder,
  cashEntryForTrip,
  cashHoldReason,
  shopCashInEntry,
  splitCashOwed,
  readLkrConfig,
  selectEntriesForSettlement,
  DEFAULT_MAX_CASH_OWED_LKR,
} from "./riderCashLogic";

const counters = {
  cashInHandLkr: 6800,
  cashOwedToAdminLkr: 900,
  cashOwedShopLkr: 0,
  cashPendingSettlementLkr: 0,
  cashAdvanceCreditLkr: 0,
};

describe("cashHoldReason", () => {
  const limits = {brumLkr: 1000, shopLkr: 7000};
  const owed = (brum: number, shop: number) => ({
    cashOwedToAdminLkr: brum + shop,
    cashOwedShopLkr: shop,
  });

  it("is clear below and exactly on both limits", () => {
    assert.equal(cashHoldReason(owed(999, 6999), limits), null);
    assert.equal(cashHoldReason(owed(1000, 7000), limits), null);
  });

  it("names the limit that is one rupee over", () => {
    assert.equal(cashHoldReason(owed(1001, 0), limits), "brum");
    assert.equal(cashHoldReason(owed(0, 7001), limits), "shop");
    assert.equal(cashHoldReason(owed(1001, 7001), limits), "both");
  });

  it("does not count shop money against the BRUM limit", () => {
    assert.equal(cashHoldReason(owed(80, 6000), limits), null);
  });

  it("treats 0 as no limit, separately for each", () => {
    assert.equal(cashHoldReason(owed(999999, 0), {brumLkr: 0, shopLkr: 1}), null);
    assert.equal(cashHoldReason(owed(0, 999999), {brumLkr: 1, shopLkr: 0}), null);
  });

  it("never reads more shop money than the total owed", () => {
    assert.deepEqual(
      splitCashOwed({cashOwedToAdminLkr: 100, cashOwedShopLkr: 900}),
      {brumLkr: 0, shopLkr: 100},
    );
  });
});

describe("shopCashInEntry", () => {
  it("uses the stored breakdown", () => {
    assert.equal(shopCashInEntry({
      type: "order_cash", owedLkr: 1070, breakdown: {productCashLkr: 1000},
    }), 1000);
  });

  it("infers it for entries written before the breakdown", () => {
    assert.equal(shopCashInEntry({type: "order_cash", owedLkr: 800}), 800);
    assert.equal(shopCashInEntry({type: "ride_cash", owedLkr: 80}), 0);
  });
});

describe("readLkrConfig", () => {
  it("keeps a valid whole-rupee value", () => {
    assert.equal(readLkrConfig(7000, DEFAULT_MAX_CASH_OWED_LKR), 7000);
  });

  it("falls back on missing, negative, and absurd values", () => {
    assert.equal(readLkrConfig(undefined, 7000), 7000);
    assert.equal(readLkrConfig(-1, 7000), 7000);
    assert.equal(readLkrConfig(10_000_000, 7000), 7000);
    assert.equal(readLkrConfig("not a number", 7000), 7000);
  });
});

describe("cashEntryForTrip", () => {
  it("records the full fare with the commission owed for a cash ride", () => {
    assert.deepEqual(
      cashEntryForTrip({fareLkr: 450, commissionLkr: 50, paymentMethod: "cash"}),
      {
        cashLkr: 450,
        owedLkr: 50,
        breakdown: {productCashLkr: 0, serviceChargeLkr: 0, rideCommissionLkr: 50},
      },
    );
  });

  it("records nothing for a PayHere ride", () => {
    assert.equal(
      cashEntryForTrip({
        fareLkr: 450,
        commissionLkr: 50,
        paymentMethod: "payhere",
      }),
      null,
    );
  });

  it("caps commission at the fare actually collected", () => {
    assert.deepEqual(
      cashEntryForTrip({fareLkr: 120, commissionLkr: 300, paymentMethod: "cash"}),
      {
        cashLkr: 120,
        owedLkr: 120,
        breakdown: {productCashLkr: 0, serviceChargeLkr: 0, rideCommissionLkr: 120},
      },
    );
  });

  it("ignores a zero-fare trip", () => {
    assert.equal(
      cashEntryForTrip({fareLkr: 0, commissionLkr: 50, paymentMethod: "cash"}),
      null,
    );
  });
});

describe("cashEntryForOrder", () => {
  it("uses amountDueFromCustomer when the delivery flow set it", () => {
    assert.deepEqual(
      cashEntryForOrder({
        amountDueFromCustomerLkr: 2400,
        totalLkr: 2400,
        productCashLkr: 1800,
        serviceChargeLkr: 0,
        paymentStatus: "pending",
      }),
      {
        cashLkr: 2400,
        owedLkr: 1800,
        breakdown: {productCashLkr: 1800, serviceChargeLkr: 0, rideCommissionLkr: 0},
      },
    );
  });

  it("falls back to the order total for a plain COD order", () => {
    assert.deepEqual(
      cashEntryForOrder({
        amountDueFromCustomerLkr: undefined,
        totalLkr: 1500,
        productCashLkr: undefined,
        serviceChargeLkr: undefined,
        paymentStatus: "pending",
      }),
      {
        cashLkr: 1500,
        owedLkr: 0,
        breakdown: {productCashLkr: 0, serviceChargeLkr: 0, rideCommissionLkr: 0},
      },
    );
  });

  it("records nothing once the customer has paid online", () => {
    assert.equal(
      cashEntryForOrder({
        amountDueFromCustomerLkr: 0,
        totalLkr: 1500,
        productCashLkr: 0,
        serviceChargeLkr: 0,
        paymentStatus: "paid",
      }),
      null,
    );
  });

  it("counts service charge as owed alongside the product cost", () => {
    assert.deepEqual(
      cashEntryForOrder({
        amountDueFromCustomerLkr: 2400,
        totalLkr: 2400,
        productCashLkr: 1800,
        serviceChargeLkr: 100,
        paymentStatus: "pending",
      }),
      {
        cashLkr: 2400,
        owedLkr: 1900,
        breakdown: {productCashLkr: 1800, serviceChargeLkr: 100, rideCommissionLkr: 0},
      },
    );
  });

  it("owes just the service charge when the shop was already paid directly", () => {
    assert.deepEqual(
      cashEntryForOrder({
        amountDueFromCustomerLkr: 350,
        totalLkr: 350,
        productCashLkr: 0,
        serviceChargeLkr: 150,
        paymentStatus: "pending",
      }),
      {
        cashLkr: 350,
        owedLkr: 150,
        breakdown: {productCashLkr: 0, serviceChargeLkr: 150, rideCommissionLkr: 0},
      },
    );
  });

  it("adds the delivery rider commission to owed alongside product cost and service charge", () => {
    // Matches the rider's own example: order 1000, service charge 50,
    // delivery fee 400, commission 20 -> owed 1000+50+20=1070, rider keeps 380.
    assert.deepEqual(
      cashEntryForOrder({
        amountDueFromCustomerLkr: 1450,
        totalLkr: 1450,
        productCashLkr: 1000,
        serviceChargeLkr: 50,
        paymentStatus: "pending",
        riderCommissionLkr: 20,
      }),
      {
        cashLkr: 1450,
        owedLkr: 1070,
        breakdown: {productCashLkr: 1000, serviceChargeLkr: 50, rideCommissionLkr: 20},
      },
    );
  });

  it("defaults the commission to 0 when not provided", () => {
    assert.deepEqual(
      cashEntryForOrder({
        amountDueFromCustomerLkr: 1450,
        totalLkr: 1450,
        productCashLkr: 1000,
        serviceChargeLkr: 50,
        paymentStatus: "pending",
      }),
      {
        cashLkr: 1450,
        owedLkr: 1050,
        breakdown: {productCashLkr: 1000, serviceChargeLkr: 50, rideCommissionLkr: 0},
      },
    );
  });

  it("caps the commission at the remaining delivery fee, never dipping into product cost", () => {
    assert.deepEqual(
      cashEntryForOrder({
        amountDueFromCustomerLkr: 1450,
        totalLkr: 1450,
        productCashLkr: 1000,
        serviceChargeLkr: 50,
        paymentStatus: "pending",
        riderCommissionLkr: 999999,
      }),
      {
        cashLkr: 1450,
        owedLkr: 1450,
        breakdown: {productCashLkr: 1000, serviceChargeLkr: 50, rideCommissionLkr: 400},
      },
    );
  });

  it("clamps owedLkr when product cost + service charge overshoot cash collected", () => {
    // Not reachable via the real order math (amountDueFromCustomer always
    // includes a non-negative deliveryFee on top of these two), but defended
    // anyway. Note breakdown is left unclamped/raw here — its components can
    // sum to more than owedLkr in this edge case; callers that display the
    // breakdown are expected to fall back to just the total when it doesn't
    // reconcile, same convention as the rider app's existing collect-summary.
    assert.deepEqual(
      cashEntryForOrder({
        amountDueFromCustomerLkr: 500,
        totalLkr: 500,
        productCashLkr: 400,
        serviceChargeLkr: 300,
        paymentStatus: "pending",
      }),
      {
        cashLkr: 500,
        owedLkr: 500,
        breakdown: {productCashLkr: 400, serviceChargeLkr: 300, rideCommissionLkr: 0},
      },
    );
  });
});

describe("applyCashEntry", () => {
  it("adds the collected cash and flips the hold once over the limit", () => {
    const result = applyCashEntry({
      counters,
      entry: {
        cashLkr: 450,
        owedLkr: 50,
        breakdown: {productCashLkr: 0, serviceChargeLkr: 0, rideCommissionLkr: 50},
      },
      limits: {brumLkr: 900, shopLkr: 900},
    });
    assert.equal(result.counters.cashInHandLkr, 7250);
    assert.equal(result.counters.cashOwedToAdminLkr, 950);
    assert.equal(result.holdActive, true);
  });

  it("never holds a rider for their own share of the cash", () => {
    const result = applyCashEntry({
      counters: {...counters, cashInHandLkr: 50000, cashOwedToAdminLkr: 800},
      entry: {
        cashLkr: 1000,
        owedLkr: 100,
        breakdown: {productCashLkr: 0, serviceChargeLkr: 0, rideCommissionLkr: 100},
      },
      limits: {brumLkr: 1000, shopLkr: 1000},
    });
    assert.equal(result.counters.cashInHandLkr, 51000);
    assert.equal(result.holdActive, false);
  });

  it("stays clear while the running total is under the limit", () => {
    const result = applyCashEntry({
      counters: {
        cashInHandLkr: 0,
        cashOwedToAdminLkr: 0,
        cashOwedShopLkr: 0,
        cashPendingSettlementLkr: 0,
        cashAdvanceCreditLkr: 0,
      },
      entry: {
        cashLkr: 300,
        owedLkr: 50,
        breakdown: {productCashLkr: 50, serviceChargeLkr: 0, rideCommissionLkr: 0},
      },
      limits: {brumLkr: 7000, shopLkr: 7000},
    });
    assert.equal(result.counters.cashInHandLkr, 300);
    assert.equal(result.holdActive, false);
  });

  it("nets advance credit off the new entry's owed slice, commission first", () => {
    const result = applyCashEntry({
      counters: {
        cashInHandLkr: 0,
        cashOwedToAdminLkr: 0,
        cashOwedShopLkr: 0,
        cashPendingSettlementLkr: 0,
        cashAdvanceCreditLkr: 98,
      },
      entry: {
        cashLkr: 1450,
        owedLkr: 1070,
        breakdown: {productCashLkr: 1000, serviceChargeLkr: 50, rideCommissionLkr: 20},
      },
      limits: {brumLkr: 7000, shopLkr: 7000},
    });
    // Full cash still lands in cashInHand; owed nets down by the credit,
    // taken from commission (20) then service charge (50) then product cost
    // (28 of the remaining 98-20-50=28).
    assert.equal(result.counters.cashInHandLkr, 1450);
    assert.equal(result.counters.cashOwedToAdminLkr, 972);
    assert.equal(result.counters.cashOwedShopLkr, 972);
    assert.equal(result.counters.cashAdvanceCreditLkr, 0);
    assert.deepEqual(result.entry, {
      cashLkr: 1450,
      owedLkr: 972,
      breakdown: {productCashLkr: 972, serviceChargeLkr: 0, rideCommissionLkr: 0},
    });
  });

  it("never consumes more credit than the entry actually owes", () => {
    const result = applyCashEntry({
      counters: {
        cashInHandLkr: 0,
        cashOwedToAdminLkr: 0,
        cashOwedShopLkr: 0,
        cashPendingSettlementLkr: 0,
        cashAdvanceCreditLkr: 500,
      },
      entry: {
        cashLkr: 450,
        owedLkr: 50,
        breakdown: {productCashLkr: 0, serviceChargeLkr: 0, rideCommissionLkr: 50},
      },
      limits: {brumLkr: 7000, shopLkr: 7000},
    });
    assert.equal(result.counters.cashOwedToAdminLkr, 0);
    assert.equal(result.counters.cashAdvanceCreditLkr, 450);
    assert.equal(result.entry.owedLkr, 0);
  });
});

describe("selectEntriesForSettlement", () => {
  const entries = [
    {id: "a", owedLkr: 300},
    {id: "b", owedLkr: 500},
    {id: "c", owedLkr: 200},
  ];

  it("takes everything when there is no budget", () => {
    assert.deepEqual(selectEntriesForSettlement(entries, null), {
      selectedIds: ["a", "b", "c"],
      amountLkr: 1000,
    });
  });

  it("takes everything when the budget covers the full total", () => {
    assert.deepEqual(selectEntriesForSettlement(entries, 1000), {
      selectedIds: ["a", "b", "c"],
      amountLkr: 1000,
    });
  });

  it("takes oldest-first whole entries up to the budget", () => {
    // 300 fits, 300+500=800 fits, 800+200=1000 exceeds 900 -> stop at b.
    assert.deepEqual(selectEntriesForSettlement(entries, 900), {
      selectedIds: ["a", "b"],
      amountLkr: 800,
    });
  });

  it("takes a single entry that exactly matches the budget", () => {
    assert.deepEqual(selectEntriesForSettlement(entries, 300), {
      selectedIds: ["a"],
      amountLkr: 300,
    });
  });

  it("selects nothing when the budget can't cover even the oldest entry", () => {
    assert.deepEqual(selectEntriesForSettlement(entries, 100), {
      selectedIds: [],
      amountLkr: 0,
    });
  });

  it("selects nothing for an empty ledger regardless of budget", () => {
    assert.deepEqual(selectEntriesForSettlement([], 5000), {
      selectedIds: [],
      amountLkr: 0,
    });
  });
});

describe("applyCashSettlement", () => {
  const held = {
    cashInHandLkr: 7250,
    cashOwedToAdminLkr: 950,
    cashOwedShopLkr: 0,
    cashPendingSettlementLkr: 950,
    cashAdvanceCreditLkr: 0,
  };

  it("clears the covered cash and lifts the hold on confirm", () => {
    const result = applyCashSettlement({
      action: "confirmed",
      status: "requested",
      amountLkr: 950,
      cashCoveredLkr: 7250,
      shopCashLkr: 0,
      counters: held,
      limits: {brumLkr: 7000, shopLkr: 7000},
    });
    assert.equal(result.alreadyDone, false);
    assert.equal(result.nextStatus, "confirmed");
    assert.equal(result.counters.cashInHandLkr, 0);
    assert.equal(result.counters.cashOwedToAdminLkr, 0);
    assert.equal(result.counters.cashPendingSettlementLkr, 0);
    assert.equal(result.holdActive, false);
  });

  it("leaves cash collected after the request still outstanding", () => {
    const result = applyCashSettlement({
      action: "confirmed",
      status: "requested",
      amountLkr: 950,
      cashCoveredLkr: 7250,
      shopCashLkr: 0,
      // A ride completed between request and confirm.
      counters: {
        cashInHandLkr: 7650,
        cashOwedToAdminLkr: 1000,
        cashOwedShopLkr: 0,
        cashPendingSettlementLkr: 950,
        cashAdvanceCreditLkr: 0,
      },
      limits: {brumLkr: 7000, shopLkr: 7000},
    });
    assert.equal(result.counters.cashInHandLkr, 400);
    assert.equal(result.counters.cashOwedToAdminLkr, 50);
    assert.equal(result.holdActive, false);
  });

  it("credits a CDM-rounded overpayment beyond what the covered jobs owed", () => {
    const result = applyCashSettlement({
      action: "confirmed",
      status: "requested",
      amountLkr: 702,
      cashCoveredLkr: 702,
      shopCashLkr: 0,
      // Rider declared Rs. 800 (their CDM only takes round-hundred notes)
      // though the one covered job only owed 702.
      declaredAmountLkr: 800,
      counters: {
        cashInHandLkr: 702,
        cashOwedToAdminLkr: 702,
        cashOwedShopLkr: 0,
        cashPendingSettlementLkr: 702,
        cashAdvanceCreditLkr: 0,
      },
      limits: {brumLkr: 7000, shopLkr: 7000},
    });
    assert.equal(result.counters.cashOwedToAdminLkr, 0);
    assert.equal(result.counters.cashAdvanceCreditLkr, 98);
    assert.equal(result.creditAddedLkr, 98);
  });

  it("adds no credit when the declared amount matches what was covered", () => {
    const result = applyCashSettlement({
      action: "confirmed",
      status: "requested",
      amountLkr: 950,
      cashCoveredLkr: 7250,
      shopCashLkr: 0,
      declaredAmountLkr: 950,
      counters: held,
      limits: {brumLkr: 7000, shopLkr: 7000},
    });
    assert.equal(result.counters.cashAdvanceCreditLkr, 0);
    assert.equal(result.creditAddedLkr, 0);
  });

  it("takes the covered shop money off the shop part", () => {
    const result = applyCashSettlement({
      action: "confirmed",
      status: "requested",
      amountLkr: 1070,
      cashCoveredLkr: 1250,
      shopCashLkr: 1000,
      counters: {
        cashInHandLkr: 9250,
        cashOwedToAdminLkr: 9170,
        cashOwedShopLkr: 8000,
        cashPendingSettlementLkr: 1070,
        cashAdvanceCreditLkr: 0,
      },
      limits: {brumLkr: 1200, shopLkr: 7000},
    });
    assert.deepEqual(splitCashOwed(result.counters), {brumLkr: 1100, shopLkr: 7000});
    assert.equal(result.holdActive, false);
  });

  it("only releases the pending lock on reject", () => {
    const result = applyCashSettlement({
      action: "rejected",
      status: "requested",
      amountLkr: 950,
      cashCoveredLkr: 7250,
      shopCashLkr: 0,
      counters: held,
      limits: {brumLkr: 900, shopLkr: 900},
    });
    assert.equal(result.nextStatus, "rejected");
    assert.equal(result.counters.cashInHandLkr, 7250);
    assert.equal(result.counters.cashPendingSettlementLkr, 0);
    assert.equal(result.holdActive, true);
  });

  it("is idempotent for a replayed terminal status", () => {
    const settled = {
      cashInHandLkr: 0,
      cashOwedToAdminLkr: 0,
      cashOwedShopLkr: 0,
      cashPendingSettlementLkr: 0,
      cashAdvanceCreditLkr: 0,
    };
    const result = applyCashSettlement({
      action: "confirmed",
      status: "confirmed",
      amountLkr: 950,
      cashCoveredLkr: 7250,
      shopCashLkr: 0,
      counters: settled,
      limits: {brumLkr: 7000, shopLkr: 7000},
    });
    assert.equal(result.alreadyDone, true);
    assert.deepEqual(result.counters, settled);
  });

  it("refuses to settle a rejected request", () => {
    assert.throws(
      () =>
        applyCashSettlement({
          action: "confirmed",
          status: "rejected",
          amountLkr: 950,
          cashCoveredLkr: 7250,
          shopCashLkr: 0,
          counters: held,
          limits: {brumLkr: 7000, shopLkr: 7000},
        }),
      /Cannot mark confirmed from "rejected"/,
    );
  });

  it("refuses a settlement that covers no cash", () => {
    assert.throws(
      () =>
        applyCashSettlement({
          action: "confirmed",
          status: "requested",
          amountLkr: 0,
          cashCoveredLkr: 0,
          shopCashLkr: 0,
          counters: held,
          limits: {brumLkr: 7000, shopLkr: 7000},
        }),
      /Invalid settlement amount/,
    );
  });
});
