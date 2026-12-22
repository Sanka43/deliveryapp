import assert from "node:assert/strict";
import {test} from "node:test";
import {
  isQrPaymentSubmitted,
  parsePaymentAccount,
  parseQrProof,
  parseRidePaymentChoice,
  qrPathFromUrl,
  qrSubmitBlocker,
} from "./qrPaymentLogic";

const P = "demo";
const url = (path: string, bucket = "demo.appspot.com") =>
  `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encodeURIComponent(path)}?alt=media&token=x`;
const account = {
  bankName: "Test Bank", accountName: "Test Name", accountNumber: "1234 5678", branch: "Town",
};

test("QR image must come from our own payment_qr folder", () => {
  assert.equal(qrPathFromUrl(url("payment_qr/a_1.png"), P), "payment_qr/a_1.png");
  assert.equal(qrPathFromUrl(url("riders/x/a.png"), P), null);
  assert.equal(qrPathFromUrl(url("payment_qr/../riders/a.png"), P), null);
  assert.equal(qrPathFromUrl(url("payment_qr/a.png", "evil.appspot.com"), P), null);
  assert.equal(qrPathFromUrl("https://evil.test/payment_qr/a.png", P), null);
  assert.equal(qrPathFromUrl("javascript:alert(1)", P), null);
});

test("account details are cleaned and checked", () => {
  const ok = parsePaymentAccount(account, P);
  assert.ok(ok.ok);
  assert.equal(ok.value.accountNumber, "12345678");
  assert.equal(ok.value.active, true);
  assert.equal(ok.value.qrImagePath, "");
  for (const bad of [
    {bankName: " "}, {accountName: ""}, {accountNumber: "12ab"}, {qrImageUrl: "https://evil.test/a.png"},
  ]) {
    assert.equal(parsePaymentAccount({...account, ...bad}, P).ok, false);
  }
});

test("proof needs a reference or the rider's own slip", () => {
  assert.equal(parseQrProof({}, "r1").ok, false);
  assert.equal(parseQrProof({reference: "--"}, "r1").ok, false);
  const ref = parseQrProof({reference: " ab-12 34 "}, "r1");
  assert.ok(ref.ok);
  assert.equal(ref.value.referenceKey, "AB1234");
  assert.equal(parseQrProof({slipPath: "riders/r1/ride_slips/1.jpg"}, "r1").ok, true);
  assert.equal(parseQrProof({slipPath: "riders/r2/ride_slips/1.jpg"}, "r1").ok, false);
  assert.equal(parseQrProof({slipPath: "riders/r1/ride_slips/../a.jpg"}, "r1").ok, false);
});

test("only the driver of a finished, unpaid ride can submit", () => {
  const trip = {riderId: "r1", status: "completed", paymentStatus: "pending", estimatedFareLkr: 500};
  assert.equal(qrSubmitBlocker(trip, "r1"), null);
  assert.equal(qrSubmitBlocker(trip, "r2")?.code, "permission-denied");
  assert.ok(qrSubmitBlocker({...trip, status: "in_progress"}, "r1"));
  assert.ok(qrSubmitBlocker({...trip, paymentStatus: "paid"}, "r1"));
  assert.ok(qrSubmitBlocker({...trip, estimatedFareLkr: 0}, "r1"));
  assert.ok(qrSubmitBlocker({...trip, qrPayment: {status: "submitted"}}, "r1"));
  assert.equal(qrSubmitBlocker({...trip, qrPayment: {status: "rejected"}}, "r1"), null);
});

test("a QR booking stays cash until the transfer is approved", () => {
  assert.deepEqual(parseRidePaymentChoice("qr"), {paymentMethod: "cash", paymentChoice: "qr"});
  assert.deepEqual(parseRidePaymentChoice("Bank"), {paymentMethod: "cash", paymentChoice: "bank"});
  assert.deepEqual(parseRidePaymentChoice("PayHere"), {paymentMethod: "payhere", paymentChoice: "payhere"});
  for (const v of [undefined, "cash", "bank_qr", 5]) {
    assert.deepEqual(parseRidePaymentChoice(v), {paymentMethod: "cash", paymentChoice: "cash"});
  }
});

test("submitted stops counting once the ride is paid", () => {
  assert.equal(isQrPaymentSubmitted({}), false);
  assert.equal(isQrPaymentSubmitted({paymentStatus: "pending", qrPayment: {status: "submitted"}}), true);
  assert.equal(isQrPaymentSubmitted({paymentStatus: "paid", qrPayment: {status: "submitted"}}), false);
});
