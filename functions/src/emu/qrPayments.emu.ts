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

  async function startPinAndPaymentLock() {
    const {startRideTrip, reportRideUnpaid, onTripPaymentSettledFreeRider} = await import("../rideStart");
    const {completeCashOrRideTrip} = await import("../rideTrips");
    const place = {lat: 6.9, lng: 79.8, label: "A"};
    const held = async () => (await data("riders/rs"))!.unpaidTripIds ?? [];
    const start = (id: string, pin?: string, uid = "rs") => call(startRideTrip, uid, {tripId: id, pin});
    const finish = (id: string) =>
      call(completeCashOrRideTrip, "rs", {tripId: id, riderLat: 6.9, riderLng: 79.8});
    // Runs the trigger for whatever `action` changed on the trip.
    const settle = async (id: string, action: () => Promise<unknown>) => {
      const before = await db.doc(`trips/${id}`).get();
      await action();
      const after = await db.doc(`trips/${id}`).get();
      await (onTripPaymentSettledFreeRider as any).run({data: {before, after}, params: {tripId: id}});
    };
    const add = async (id: string, extra: object = {}) => {
      await db.doc(`trips/${id}`).set({
        riderId: "rs", customerId: "cs", tripNumber: id, status: "arrived", vehicleType: "bike",
        distanceKm: 2, pickup: place, dropoff: place, stops: [], estimatedFareLkr: 5000,
        paymentMethod: "cash", paymentStatus: "pending", startPinRequired: true, ...extra,
      });
      await db.doc(`trips/${id}/start_pin/code`).set({code: "4821"});
    };
    await db.doc("riders/rs").set({status: "approved"});

    // PIN: not early, not by someone else, not without it; locks after 5 wrong.
    await add("s1", {status: "accepted"});
    await assert.rejects(start("s1", "4821"), /Tap Arrived first/);
    await db.doc("trips/s1").update({status: "arrived"});
    await assert.rejects(start("s1", "4821", "rq"), /Only the driver/);
    await assert.rejects(start("s1"), /Ask the customer/);
    for (let i = 0; i < 4; i++) await assert.rejects(start("s1", "0000"), /Wrong PIN/);
    await assert.rejects(start("s1", "0000"), /Too many wrong PINs/);
    await assert.rejects(start("s1", "4821"), /Too many wrong PINs/);
    assert.equal((await data("trips/s1"))!.status, "arrived");
    await db.doc("trips/s1/start_pin/code").update({lockedUntil: null});
    await start("s1", "4821");
    assert.equal((await data("trips/s1"))!.status, "in_progress");
    await start("s1", "4821");

    // Finished but unpaid: held, also while a QR payment is being checked.
    await finish("s1");
    assert.deepEqual(await held(), ["s1"]);
    await settle("s1", () => call(qr.submitRideQrPayment, "rs", {tripId: "s1", reference: "PIN-REF-1"}));
    assert.deepEqual(await held(), ["s1"]);
    await assert.rejects(call(reportRideUnpaid, "rs", {tripId: "s1"}), /being checked/);
    // Cash instead: the QR request is dropped and cannot be approved later.
    await settle("s1", () => call(confirmCashRidePayment, "rs", {tripId: "s1", replaceQr: true}));
    assert.deepEqual(await held(), []);
    assert.equal((await data("qr_payments/s1"))!.status, "cancelled");
    assert.equal((await data("trips/s1"))!.paymentMethod, "cash");
    await assert.rejects(call(qr.adminApproveRideQrPayment, "adminQ", {tripId: "s1"}), /Already cancelled/);

    // QR approved by admin frees the rider.
    await add("s2");
    await start("s2", "4821");
    await finish("s2");
    await call(qr.submitRideQrPayment, "rs", {tripId: "s2", reference: "PIN-REF-2"});
    await settle("s2", () => call(qr.adminApproveRideQrPayment, "adminQ", {tripId: "s2"}));
    assert.deepEqual(await held(), []);

    // Customer didn't pay: admin told, rider free, ride unpaid; paying later closes it.
    await add("s3", {startPinRequired: false});
    await start("s3");
    await assert.rejects(call(reportRideUnpaid, "rs", {tripId: "s3"}), /Finish the ride/);
    await finish("s3");
    assert.deepEqual(await held(), ["s3"]);
    await settle("s3", () => call(reportRideUnpaid, "rs", {tripId: "s3"}));
    assert.deepEqual(await held(), []);
    assert.equal((await data("trips/s3"))!.paymentStatus, "pending");
    assert.equal((await data("admin_alerts/ride_not_paid_s3"))!.status, "open");
    await settle("s3", () => call(confirmCashRidePayment, "rs", {tripId: "s3"}));
    assert.equal((await data("admin_alerts/ride_not_paid_s3"))!.status, "paid");

    // Started by an older rider app: no hold it could not get out of.
    await add("s4", {status: "in_progress", startPinRequired: false});
    await finish("s4");
    assert.deepEqual(await held(), []);
  }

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
  await startPinAndPaymentLock();
  console.log("qrPayments.emu OK");
}

main().then(() => process.exit(0), (e) => {
  console.error(e);
  process.exit(1);
});
