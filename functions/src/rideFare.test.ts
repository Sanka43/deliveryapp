import assert from "node:assert/strict";
import {describe, it} from "node:test";
import {
  computeFareBreakdown,
  DEFAULT_FARE_TABLE,
  fareLkrForDistance,
  haversineKm,
  multiLegKm,
  parseFareTable,
  payHereCheckoutHash,
  payHereNotifyHash,
} from "./rideFare";
import {closeActiveWaitingInterval} from "./rideTrips";
import {Timestamp} from "firebase-admin/firestore";

describe("rideFare", () => {
  it("haversine roughly matches Kandy→Badulla ballpark", () => {
    const km = haversineKm(7.335, 80.623, 6.993, 81.055);
    assert.ok(km > 60 && km < 90, `unexpected km ${km}`);
  });

  it("calculates exact user example (5km Tuk-Tuk ride with 500m steps)", () => {
    // 5 km ride in Tuk-Tuk:
    // Base (1st 1km) = Rs. 150
    // Remaining distance = 4 km = 8 steps of 500m @ Rs. 20 = Rs. 160
    // Stops = 0
    // Waiting = 0
    // Subtotal = 150 + 160 = Rs. 310
    // Fixed Tax = Rs. 20 -> Total = Rs. 330
    const tableWithTax = parseFareTable({
      bike: DEFAULT_FARE_TABLE.bike,
      wheel: {
        ...DEFAULT_FARE_TABLE.wheel,
        baseLkr: 150,
        baseKm: 1.0,
        per500mLkr: 20,
        taxType: "fixed",
        taxValue: 20,
      },
      car: DEFAULT_FARE_TABLE.car,
    })!;

    const breakdown = computeFareBreakdown("wheel", 5.0, tableWithTax, 0, 0);
    assert.equal(breakdown.baseLkr, 150);
    assert.equal(breakdown.baseKm, 1.0);
    assert.equal(breakdown.extraKm, 4.0);
    assert.equal(breakdown.steps500m, 8);
    assert.equal(breakdown.distanceFareLkr, 160);
    assert.equal(breakdown.stopsFareLkr, 0);
    assert.equal(breakdown.waitingFareLkr, 0);
    assert.equal(breakdown.subtotalLkr, 310);
    assert.equal(breakdown.taxLkr, 20);
    assert.equal(breakdown.totalFareLkr, 330);
  });

  it("calculates percentage tax on subtotal (150 + 160 = 310 * 10% = 31)", () => {
    const tableWithPctTax = parseFareTable({
      bike: DEFAULT_FARE_TABLE.bike,
      wheel: {
        ...DEFAULT_FARE_TABLE.wheel,
        baseLkr: 150,
        baseKm: 1.0,
        per500mLkr: 20,
        taxType: "percentage",
        taxValue: 10,
      },
      car: DEFAULT_FARE_TABLE.car,
    })!;

    const breakdown = computeFareBreakdown("wheel", 5.0, tableWithPctTax, 0, 0);
    assert.equal(breakdown.subtotalLkr, 310);
    assert.equal(breakdown.taxLkr, 31); // 10% of 310
    assert.equal(breakdown.totalFareLkr, 341);
  });

  it("charges only base fare within included base distance", () => {
    // 0.8 km trip with 1 km base distance: distanceFare = 0
    // Subtotal = 150, clamped to minLkr (250)
    const breakdown = computeFareBreakdown("wheel", 0.8, DEFAULT_FARE_TABLE, 0, 0);
    assert.equal(breakdown.extraKm, 0);
    assert.equal(breakdown.steps500m, 0);
    assert.equal(breakdown.distanceFareLkr, 0);
    assert.equal(breakdown.subtotalLkr, 250); // minLkr
    assert.equal(breakdown.totalFareLkr, 250);
  });

  it("calculates waiting fee after free minutes allowance", () => {
    // 10 minutes total waiting, 3 minutes free -> 7 billable minutes @ Rs. 4 = Rs. 28
    const breakdown = computeFareBreakdown("wheel", 5.0, DEFAULT_FARE_TABLE, 0, 10);
    assert.equal(breakdown.waitingFareLkr, 28);
    // Subtotal = 150 (base) + 160 (distance) + 28 (waiting) = 338
    assert.equal(breakdown.subtotalLkr, 338);
  });

  it("parseFareTable accepts admin config shape and handles step rate fallback", () => {
    const table = parseFareTable({
      bike: {baseLkr: 120, perKmLkr: 30, minLkr: 180},
      wheel: {baseLkr: 160, perKmLkr: 45, minLkr: 260},
      car: {baseLkr: 220, perKmLkr: 55, minLkr: 420},
    });
    assert.ok(table);
    // bike: perKmLkr=30 => per500mLkr=15. 10km => 9km extra => 18 steps * 15 = 270. Base = 120. Total = 390.
    assert.equal(fareLkrForDistance("bike", 10, table!), 120 + 270);
  });

  it("parseFareTable rejects invalid rates", () => {
    assert.equal(parseFareTable({bike: {baseLkr: -1}}), null);
    assert.equal(parseFareTable(undefined), null);
  });

  it("parseFareTable defaults new fields safely for older configs", () => {
    const table = parseFareTable({
      bike: {baseLkr: 120, perKmLkr: 30, minLkr: 180},
      wheel: {baseLkr: 160, perKmLkr: 45, minLkr: 260},
      car: {baseLkr: 220, perKmLkr: 55, minLkr: 420},
    });
    assert.ok(table);
    assert.equal(table!.bike.perStopLkr, 0);
    assert.equal(table!.bike.baseKm, 1.0);
    assert.equal(table!.bike.per500mLkr, 15);
    assert.equal(table!.bike.waitingPerMinLkr, 0);
    assert.equal(table!.bike.freeWaitingMins, 3);
    assert.equal(table!.bike.midRideWaitingPerMinLkr, 0);
    assert.equal(table!.bike.midRideFreeWaitingMins, 0);
    assert.equal(table!.bike.taxType, "fixed");
    assert.equal(table!.bike.taxValue, 0);
  });

  it("charges mid-ride waiting from minute 1 independently of pickup allowance", () => {
    // 2 mins pickup waiting (within 3 free mins => Rs. 0)
    // + 5 mins mid-ride waiting (0 free mins => 5 * Rs. 4 = Rs. 20)
    const breakdown = computeFareBreakdown("wheel", 5.0, DEFAULT_FARE_TABLE, 0, 2, 5);
    assert.equal(breakdown.pickupWaitingFareLkr, 0);
    assert.equal(breakdown.midRideWaitingFareLkr, 20);
    assert.equal(breakdown.waitingFareLkr, 20);
    // Subtotal = 150 (base) + 160 (distance) + 20 (mid-ride wait) = 330
    assert.equal(breakdown.subtotalLkr, 330);
  });

  it("parseFareTable respects custom mid-ride waiting rate and free minutes", () => {
    const table = parseFareTable({
      bike: {
        baseLkr: 100,
        perKmLkr: 25,
        minLkr: 150,
        waitingPerMinLkr: 3,
        freeWaitingMins: 3,
        midRideWaitingPerMinLkr: 10,
        midRideFreeWaitingMins: 1,
      },
      wheel: DEFAULT_FARE_TABLE.wheel,
      car: DEFAULT_FARE_TABLE.car,
    })!;
    // 4 mins mid-ride wait with 1 free min => 3 billable * Rs. 10 = Rs. 30
    const breakdown = computeFareBreakdown("bike", 2.0, table, 0, 0, 4);
    assert.equal(breakdown.midRideWaitingFareLkr, 30);
    assert.equal(breakdown.waitingFareLkr, 30);
  });

  it("closeActiveWaitingInterval folds running wait timer into midRideWaitingSec", () => {
    const startedMs = 1_700_000_000_000;
    const nowMs = startedMs + 125_000; // 2m 05s
    const res = closeActiveWaitingInterval(
      {
        midRideWaitingSec: 60,
        waitingStartedAt: Timestamp.fromMillis(startedMs),
        waitingReason: "stop",
      },
      nowMs,
    );
    assert.equal(res.closed, true);
    assert.equal(res.deltaSec, 125);
    assert.equal(res.midRideWaitingSec, 185);
    assert.equal(res.event?.reason, "stop");
  });

  it("multiLegKm sums consecutive legs (pickup → stop → dropoff)", () => {
    const pickup = {lat: 6.9271, lng: 79.8612};
    const stop = {lat: 6.9147, lng: 79.9724};
    const dropoff = {lat: 6.0535, lng: 80.2210};
    const direct = haversineKm(
      pickup.lat,
      pickup.lng,
      dropoff.lat,
      dropoff.lng,
    );
    const viaStop = multiLegKm([pickup, stop, dropoff]);
    // Detouring via a stop is never shorter than the direct route.
    assert.ok(viaStop >= direct);
  });

  it("fareLkrForDistance adds a per-stop surcharge", () => {
    const d = 10;
    const noStops = fareLkrForDistance("bike", d, DEFAULT_FARE_TABLE, 0);
    const twoStops = fareLkrForDistance("bike", d, DEFAULT_FARE_TABLE, 2);
    assert.equal(
      twoStops,
      noStops + 2 * DEFAULT_FARE_TABLE.bike.perStopLkr,
    );
  });

  it("payHere hashes are uppercase md5", () => {
    const h = payHereCheckoutHash(
      "1211149",
      "Order123",
      "1000.00",
      "LKR",
      "secret",
    );
    assert.match(h, /^[A-F0-9]{32}$/);
    const n = payHereNotifyHash(
      "1211149",
      "Order123",
      "1000.00",
      "LKR",
      "2",
      "secret",
    );
    assert.match(n, /^[A-F0-9]{32}$/);
  });
});
