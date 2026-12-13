/* Run via: npm run test:emu  (needs the Firestore emulator). Not part of `npm test`. */
import assert from "node:assert/strict";
import {getApps, initializeApp} from "firebase-admin/app";
import {DocumentSnapshot, getFirestore} from "firebase-admin/firestore";

async function main() {
  if (!getApps().length) initializeApp({projectId: "demo-h3"});
  const db = getFirestore();
  const qr = await import("../qrPayments");
  const {confirmCashRidePayment, createPayHereCheckoutForTrip} = await import("../rideTrips");
  const {onTripCompletedCreditRider} = await import("../riderEarnings");
  const call = (fn: any, uid: string | null, data: object) =>
    fn.run({auth: uid ? {uid, token: {}} : undefined, data, rawRequest: {}});
  const data = async (path: string) => (await db.doc(path).get()).data();
  const credit = (before: DocumentSnapshot, after: DocumentSnapshot) =>
    (onTripCompletedCreditRider as any).run({data: {before, after}, params: {tripId: after.id}});

  await db.doc("customers/adminQ").set({role: "admin"});
  await db.doc("riders/rq").set({status: "approved"});
  await db.doc("platform_config/fees").set({rideCommissionType: "percent", rideCommissionPercent: 10});

  // Accounts: admin only, and every change is logged.
  const account = {bankName: "Test Bank", accountName: "Test", accountNumber: "12345678", branch: "Town"};
  await assert.rejects(call(qr.adminSavePaymentAccount, "rq", account), /Admin only/);
  await assert.rejects(call(qr.adminSavePaymentAccount, null, account), /sign in/i);
  const {accountId} = await call(qr.adminSavePaymentAccount, "adminQ", account);
  await call(qr.adminSavePaymentAccount, "adminQ", {...account, accountId, active: false});
  assert.equal((await data(`payment_accounts/${accountId}`))!.active, false);
  await call(qr.adminDeletePaymentAccount, "adminQ", {accountId});
  assert.equal(await data(`payment_accounts/${accountId}`), undefined);
  await assert.rejects(
    call(qr.adminSavePaymentAccount, "adminQ", {...account, accountId}), /deleted/);
  const audits = await db.collection("admin_audit_log").where("targetId", "==", accountId).get();
  assert.equal(audits.size, 3);

  const trip = {
    riderId: "rq", customerId: "cq", tripNumber: "T-1", status: "completed",
    paymentMethod: "cash", paymentStatus: "pending", estimatedFareLkr: 1000,
  };
  const ref = db.doc("trips/q1");
  await ref.set(trip);
  const submit = (tripId: string, reference = "REF-0001", uid = "rq") =>
    call(qr.submitRideQrPayment, uid, {tripId, reference});

  await assert.rejects(submit("q1", "REF-0001", "someone"), /Only the driver/);
  await submit("q1");
  assert.equal((await ref.get()).data()!.paymentStatus, "pending");
  await assert.rejects(submit("q1"), /already being checked/);
  await assert.rejects(call(confirmCashRidePayment, "rq", {tripId: "q1"}), /being checked/);

  // Rejected: unpaid again, and it can be sent again.
  await assert.rejects(call(qr.adminRejectRideQrPayment, "adminQ", {tripId: "q1"}), /why/);
  await assert.rejects(call(qr.adminApproveRideQrPayment, "rq", {tripId: "q1"}), /Admin only/);
  await call(qr.adminRejectRideQrPayment, "adminQ", {tripId: "q1", reason: "Not in bank"});
  assert.equal((await ref.get()).data()!.qrPayment.rejectReason, "Not in bank");
  assert.equal((await ref.get()).data()!.paymentStatus, "pending");
  await submit("q1");

  // Approved: fare minus the 10% fee goes to the wallet, no cash owed, once.
  const before = await ref.get();
  await call(qr.adminApproveRideQrPayment, "adminQ", {tripId: "q1"});
  const after = await ref.get();
  assert.equal(after.data()!.paymentMethod, "bank_qr");
  assert.equal(after.data()!.originalPaymentMethod, "cash");
  await credit(before, after);
  await credit(before, after);
  assert.equal((await data("riders/rq/wallet/summary"))!.balanceLkr, 900);
  assert.equal(Number((await data("riders/rq"))!.cashOwedToAdminLkr ?? 0), 0);
  await assert.rejects(call(qr.adminApproveRideQrPayment, "adminQ", {tripId: "q1"}), /Already approved/);
  await assert.rejects(submit("q1"), /already paid/);

  // Same bank reference on another ride is flagged for admin.
  await db.doc("trips/q2").set({...trip, paymentMethod: "payhere"});
  await submit("q2", "ref 0001");
  assert.deepEqual((await data("qr_payments/q2"))!.duplicateTripIds, ["q1"]);
  await assert.rejects(call(createPayHereCheckoutForTrip, "cq", {tripId: "q2"}), /do not pay again/);

  // Paid by card while waiting: cannot be approved on top, only rejected.
  await db.doc("trips/q2").update({paymentStatus: "paid"});
  await assert.rejects(call(qr.adminApproveRideQrPayment, "adminQ", {tripId: "q2"}), /another way/);
  await call(qr.adminRejectRideQrPayment, "adminQ", {tripId: "q2", reason: "Paid by card"});
  assert.equal((await data("trips/q2"))!.paymentStatus, "paid");

  await call(qr.adminSetRidePayHere, "adminQ", {enabled: true});
  assert.equal((await data("platform_config/payments"))!.ridePayHereEnabled, true);
  console.log("qrPayments.emu OK");
}

main().then(() => process.exit(0), (e) => {
  console.error(e);
  process.exit(1);
});
