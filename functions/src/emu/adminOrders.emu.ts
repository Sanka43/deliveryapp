/* Run via: npm run test:emu  (needs the Firestore emulator). Not part of `npm test`. */
import assert from "node:assert/strict";
import {getApps, initializeApp} from "firebase-admin/app";
import {getFirestore} from "firebase-admin/firestore";

async function main() {
  if (!getApps().length) initializeApp({projectId: "demo-h3"});
  const db = getFirestore();
  const m = await import("../adminOrders");
  const call = (fn: any, uid: string | null, data: unknown) =>
    fn.run({auth: uid ? {uid, token: {}} : undefined, data, rawRequest: {}});
  const rejects = async (p: Promise<unknown>, code: string) => {
    await assert.rejects(p, (e: any) => e.code === code, `expected ${code}`);
  };
  await db.doc("customers/admin1").set({role: "admin"});
  await db.doc("customers/user1").set({role: "customer"});
  await db.doc("riders/r1").set({status: "approved"});
  await db.doc("riders/r2").set({status: "pending"});
  await db.doc("orders/o1").set({status: "ready", subtotal: 1000, discount: 0, deliveryFee: 200, total: 1250, riderId: "r1"});
  await db.doc("orders/o2").set({status: "on_the_way", riderId: "r1"});
  await db.doc("orders/o3").set({status: "ready"});
  await db.doc("orders/o4").set({status: "delivered", total: 500});
  await db.doc("riders/p1").set({status: "pending"});
  const audit = async () => (await db.collection("admin_audit_log").get()).size;

  await rejects(call(m.adminUpdateOrder, null, {}), "unauthenticated");
  await rejects(call(m.adminUpdateOrder, "user1", {orderId: "o1", patch: {status: "ready"}}), "permission-denied");
  // blank money rejected, nothing written
  await rejects(call(m.adminUpdateOrder, "admin1", {orderId: "o1", patch: {subtotal: ""}, reason: "fix"}), "invalid-argument");
  await rejects(call(m.adminUpdateOrder, "admin1", {orderId: "o1", patch: {paymentStatus: "paid"}}), "invalid-argument");
  assert.equal(await audit(), 0);
  // money edit recomputes total, audited
  const r = await call(m.adminUpdateOrder, "admin1", {orderId: "o1", patch: {discount: 100}, reason: "goodwill"});
  assert.equal(r.changed, true);
  assert.equal((await db.doc("orders/o1").get()).data()!.total, 1150);
  assert.equal(await audit(), 1);
  // no-op writes no audit
  const r2 = await call(m.adminUpdateOrder, "admin1", {orderId: "o1", patch: {discount: 100}, reason: "again"});
  assert.equal(r2.changed, false);
  assert.equal(await audit(), 1);
  // delivered guard
  await rejects(call(m.adminUpdateOrder, "admin1", {orderId: "o1", patch: {status: "delivered"}}), "failed-precondition");
  await rejects(call(m.adminUpdateOrder, "admin1", {orderId: "o3", patch: {status: "delivered"}}), "failed-precondition");
  await call(m.adminUpdateOrder, "admin1", {orderId: "o2", patch: {status: "delivered"}});
  assert.equal((await db.doc("orders/o2").get()).data()!.status, "delivered");
  // locked
  await rejects(call(m.adminUpdateOrder, "admin1", {orderId: "o4", patch: {total: 1}, overrideTotal: true, reason: "x yz"}), "failed-precondition");
  // rider must be approved
  await rejects(call(m.adminUpdateOrder, "admin1", {orderId: "o3", patch: {riderId: "r2"}}), "failed-precondition");
  await call(m.adminUpdateOrder, "admin1", {orderId: "o3", patch: {riderId: "r1"}});
  assert.equal((await db.doc("orders/o3").get()).data()!.assignedRiderId, "r1");
  // soft delete idempotent, no hard delete
  await rejects(call(m.adminSoftDeleteOrder, "admin1", {orderId: "o3"}), "invalid-argument");
  const d1 = await call(m.adminSoftDeleteOrder, "admin1", {orderId: "o3", reason: "test order"});
  const d2 = await call(m.adminSoftDeleteOrder, "admin1", {orderId: "o3", reason: "test order"});
  assert.deepEqual([d1.alreadyDeleted, d2.alreadyDeleted], [false, true]);
  const o3 = (await db.doc("orders/o3").get()).data()!;
  assert.ok(o3.deletedAt && o3.deletedBy === "admin1");
  await rejects(call(m.adminSoftDeleteOrder, "admin1", {orderId: "o4", reason: "nope!"}), "failed-precondition");
  const rs = await call(m.adminRestoreOrder, "admin1", {orderId: "o3"});
  assert.equal(rs.restored, true);
  assert.equal((await db.doc("orders/o3").get()).data()!.deletedAt, undefined);
  // fees
  await rejects(call(m.adminUpdatePlatformFees, "admin1", {fees: {serviceChargePercent: ""}, reason: "abc"}), "invalid-argument");
  assert.equal((await db.doc("platform_config/fees").get()).exists, false);
  const f = await call(m.adminUpdatePlatformFees, "admin1", {fees: {serviceChargePercent: 6, minDeliveryFeeLkr: 150}, reason: "promo end"});
  assert.equal(f.changed, true);
  assert.equal((await db.doc("platform_config/fees").get()).data()!.serviceChargePercent, 6);
  assert.equal((await call(m.adminUpdatePlatformFees, "admin1", {fees: {serviceChargePercent: 6}, reason: "same"})).changed, false);
  // approve rider idempotent
  const a1 = await call(m.adminApproveRider, "admin1", {riderId: "p1"});
  const a2 = await call(m.adminApproveRider, "admin1", {riderId: "p1"});
  assert.deepEqual([a1.alreadyApproved, a2.alreadyApproved], [false, true]);
  const p1 = (await db.doc("riders/p1").get()).data()!;
  assert.equal(p1.status, "approved");
  assert.equal(p1.freeTrialClaimed, undefined);
  await rejects(call(m.adminApproveRider, "admin1", {riderId: "nope"}), "not-found");
  const logs = (await db.collection("admin_audit_log").get()).docs.map((d) => d.data().action).sort();
  console.log("audit actions:", logs.join(","));
  assert.equal(logs.length, 7);
  console.log("EMULATOR OK");
}
main().catch((e) => { console.error(e); process.exit(1); });
