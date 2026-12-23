import assert from "node:assert/strict";
import {test} from "node:test";
import {
  arrivedStartPinBody,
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

test("arrival push: PIN only for apps that cannot show it", () => {
  const inApp = arrivedStartPinBody({startPinRequired: true, startPinInApp: true}, "0421");
  assert.ok(inApp && !inApp.includes("0421"));
  // Trips booked before startPinInApp existed are treated as in-app.
  assert.equal(arrivedStartPinBody({startPinRequired: true}, "0421"), inApp);
  assert.match(
    arrivedStartPinBody({startPinRequired: true, startPinInApp: false}, "0421") ?? "",
    /0421/,
  );
  // Unreadable PIN: fall back to the pointer, never a broken message.
  assert.equal(arrivedStartPinBody({startPinRequired: true, startPinInApp: false}, ""), inApp);
  assert.equal(arrivedStartPinBody({startPinRequired: false}, "0421"), null);
  assert.equal(arrivedStartPinBody(null, "0421"), null);
});
