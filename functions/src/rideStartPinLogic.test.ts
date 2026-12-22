import assert from "node:assert/strict";
import {test} from "node:test";
import {
  checkStartPin,
  isWaitingForPayment,
  START_PIN_LOCK_MS,
  START_PIN_MAX_ATTEMPTS,
} from "./rideStartPinLogic";

const NOW = 1_000_000;
const check = (o: object) =>
  checkStartPin({stored: "0421", typed: "0421", attempts: 0, lockedUntilMs: 0, nowMs: NOW, ...o});

test("only the right PIN starts a ride", () => {
  assert.equal(check({}).result, "ok");
  assert.equal(check({typed: "421"}).result, "missing");
  assert.equal(check({typed: ""}).result, "missing");
  assert.equal(check({typed: "1111"}).result, "wrong");
  assert.equal(check({stored: "", typed: "0000"}).result, "wrong");
});

test("five wrong tries lock for two minutes, then it opens again", () => {
  let state = check({typed: "1111"});
  for (let i = 1; i < START_PIN_MAX_ATTEMPTS; i++) {
    assert.equal(state.result, "wrong");
    state = check({typed: "1111", attempts: state.attempts});
  }
  assert.equal(state.result, "locked");
  assert.equal(state.lockedUntilMs, NOW + START_PIN_LOCK_MS);
  assert.equal(check({lockedUntilMs: state.lockedUntilMs}).result, "locked");
  assert.equal(check({lockedUntilMs: state.lockedUntilMs, nowMs: state.lockedUntilMs}).result, "ok");
});

test("a finished unpaid ride holds the rider until paid or reported", () => {
  const trip = {status: "completed", paymentStatus: "pending", paymentLock: true};
  assert.equal(isWaitingForPayment(trip), true);
  assert.equal(isWaitingForPayment({...trip, qrPayment: {status: "submitted"}}), true);
  assert.equal(isWaitingForPayment({...trip, paymentStatus: "paid"}), false);
  assert.equal(isWaitingForPayment({...trip, unpaidReport: {riderId: "r"}}), false);
  assert.equal(isWaitingForPayment({...trip, status: "in_progress"}), false);
  assert.equal(isWaitingForPayment({...trip, paymentLock: undefined}), false);
  assert.equal(isWaitingForPayment(undefined), false);
});
