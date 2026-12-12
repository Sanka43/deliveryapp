/* Run via: npm run test:emu  (needs the Firestore emulator). Not part of `npm test`. */
import assert from "node:assert/strict";
import {getApps, initializeApp} from "firebase-admin/app";
import {DocumentSnapshot, getFirestore, Timestamp} from "firebase-admin/firestore";

async function main() {
  if (!getApps().length) initializeApp({projectId: "demo-h3"});
  const db = getFirestore();
  const fees = db.doc("platform_config/fees");
  const {onTripRiderFeeLock, onOrderRiderFeeLock} = await import("../riderFee");
  const {onTripCompletedCreditRider, onOrderDeliveredCreditRider} =
    await import("../riderEarnings");
  const {adminUpdatePlatformFees} = await import("../adminOrders");
  const fire = (fn: any, param: string, before: DocumentSnapshot, after: DocumentSnapshot) =>
    fn.run({data: {before, after}, params: {[param]: after.id}});
  const data = async (path: string) => (await db.doc(path).get()).data()!;

  /** Accept (lock), let the caller change things, then finish and pay out. */
  async function job(args: {
    path: string; rider: string; finish: object; seed: object;
    midway?: () => Promise<unknown>;
  }) {
    const isTrip = args.path.startsWith("trips/");
    const param = isTrip ? "tripId" : "orderId";
    const ref = db.doc(args.path);
    const empty = await ref.get();
    await ref.set({...args.seed, status: "accepted", riderId: args.rider});
    await fire(isTrip ? onTripRiderFeeLock : onOrderRiderFeeLock, param, empty, await ref.get());
    await args.midway?.();
    const before = await ref.get();
    await ref.update(args.finish);
    const done = await ref.get();
    const credit = isTrip ? onTripCompletedCreditRider : onOrderDeliveredCreditRider;
    await fire(credit, param, before, done);
    await fire(credit, param, before, done); // at-least-once delivery
    return data(args.path);
  }

  const paid = {status: "completed", paymentStatus: "paid"};
  const cashTrip = {estimatedFareLkr: 1000, paymentMethod: "cash"};
  await fees.set({rideCommissionType: "percent", rideCommissionPercent: 10, rideCommissionLkr: 50});
  for (const r of ["payg", "online", "sub", "expired", "food"]) {
    await db.doc(`riders/${r}`).set({status: "approved"});
  }

  // Cash, 10%: owes 100. A rate change after accepting does not apply.
  const t1 = await job({
    path: "trips/t1", rider: "payg", seed: cashTrip, finish: paid,
    midway: () => fees.update({rideCommissionPercent: 50}),
  });
  assert.equal(t1.riderFee.value, 10);
  assert.equal(t1.riderFeeChargedLkr, 100);
  const payg = await data("riders/payg");
  assert.equal(payg.cashInHandLkr, 1000);
  assert.equal(payg.cashOwedToAdminLkr, 100);
  await fees.update({rideCommissionPercent: 10});

  // Online: the cut comes off before the wallet credit.
  await job({path: "trips/t2", rider: "online", seed: {...cashTrip, paymentMethod: "payhere"}, finish: paid});
  assert.equal((await data("riders/online/wallet/summary")).balanceLkr, 900);

  // Subscriber: free, even if the plan lapses before the ride ends.
  const plan = db.doc("riders/sub/active_plan/current");
  await plan.set({status: "active", expiresAt: Timestamp.fromMillis(Date.now() + 60_000)});
  const t3 = await job({
    path: "trips/t3", rider: "sub", seed: cashTrip, finish: paid,
    midway: () => plan.update({status: "expired"}),
  });
  assert.equal(t3.riderFee.source, "subscription");
  assert.equal(t3.riderFeeChargedLkr, 0);
  assert.equal((await data("riders/sub")).cashOwedToAdminLkr, 0);

  // Plan already over: pays per ride.
  await db.doc("riders/expired/active_plan/current")
    .set({status: "active", expiresAt: Timestamp.fromMillis(Date.now() - 1)});
  assert.equal((await job({path: "trips/t4", rider: "expired", seed: cashTrip, finish: paid})).riderFeeChargedLkr, 100);

  // Delivery: 10% of the delivery fee, not of the food.
  await fees.update({orderRiderCommissionType: "percent", orderRiderCommissionPercent: 10});
  const o1 = await job({
    path: "orders/fee1", rider: "food",
    seed: {deliveryFee: 200, total: 1250, productCashLkr: 1000, serviceCharge: 50, paymentStatus: "pending"},
    finish: {status: "delivered"},
  });
  assert.equal(o1.riderFeeChargedLkr, 20);
  assert.equal((await data("riders/food")).cashOwedToAdminLkr, 1070);

  assert.equal((await data("riders/food")).cashOwedShopLkr, 1000);

  // Moving an owed limit re-evaluates riders already over or held.
  await db.doc("customers/admin1").set({role: "admin"});
  const setLimits = (brum: number, shop: number) => (adminUpdatePlatformFees as any).run({
    auth: {uid: "admin1", token: {}}, rawRequest: {},
    data: {fees: {maxRiderBrumOwedLkr: brum, maxRiderShopOwedLkr: shop}, reason: "limit"},
  });
  const heldFood = async () => (await data("riders/food")).cashHoldActive;
  await setLimits(1000, 999);
  assert.equal((await data("riders/food")).cashHoldActive, true);
  assert.equal((await data("riders/payg")).cashHoldActive, false);
  await setLimits(100, 1000); // owes 70 in fees and 1000 of shop money
  assert.equal(await heldFood(), false);
  await setLimits(69, 1000);
  assert.equal(await heldFood(), true);
  await setLimits(0, 0);
  assert.equal(await heldFood(), false);

  // A rider from before the split: the shop part is rebuilt from the ledger.
  await db.doc("riders/old").set({
    status: "approved", cashInHandLkr: 2300, cashOwedToAdminLkr: 2080,
  });
  const oldLedger = db.collection("riders/old/cash_ledger");
  await oldLedger.doc("order_x").set({
    type: "order_cash", status: "open", cashLkr: 2200, owedLkr: 2070,
    breakdown: {productCashLkr: 2000, serviceChargeLkr: 50, rideCommissionLkr: 20},
  });
  await oldLedger.doc("ride_x").set({
    type: "ride_cash", status: "pending_settlement", cashLkr: 100, owedLkr: 10,
  });
  await oldLedger.doc("order_done").set({
    type: "order_cash", status: "settled", cashLkr: 5000, owedLkr: 5000,
  });
  await setLimits(1000, 7000);
  assert.notEqual((await data("riders/old")).cashHoldActive, true);
  await job({path: "trips/t5", rider: "old", seed: cashTrip, finish: paid});
  const old = await data("riders/old");
  assert.equal(old.cashOwedShopLkr, 2000);
  assert.equal(old.cashOwedToAdminLkr, 2180);
  assert.equal(old.cashHoldActive, false);

  // Handing everything over clears both parts.
  const {riderRequestCashSettlement, adminConfirmCashSettlement} =
    await import("../riderCash");
  const req = await (riderRequestCashSettlement as any).run({
    auth: {uid: "food", token: {}}, rawRequest: {}, data: {method: "cash"},
  });
  await (adminConfirmCashSettlement as any).run({
    auth: {uid: "admin1", token: {}}, rawRequest: {},
    data: {riderId: "food", settlementId: req.settlementId},
  });
  const food = await data("riders/food");
  assert.equal(food.cashOwedToAdminLkr, 0);
  assert.equal(food.cashOwedShopLkr, 0);

  console.log("riderFee emulator test passed");
}

main().then(() => process.exit(0), (e) => {
  console.error(e);
  process.exit(1);
});
