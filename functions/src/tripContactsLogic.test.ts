import {test} from "node:test";
import assert from "node:assert/strict";
import {
  buildCustomerSnapshot, buildRiderSnapshot, buildTripContacts, contactsActionFor, keepsSnapshots, tripRiderId,
} from "./tripContactsLogic";

const rider = {
  fullName: " Kamal Perera ", phone: "+94771234567", profilePhotoUrl: "https://x/p.jpg",
  vehicleNumber: "WP ABC-1234", vehicleType: "bike", rating: 4.6, ratingCount: 12,
  nic: "SECRET", cashHoldActive: true,
};

test("rider snapshot whitelists fields and has no phone", () => {
  const s = buildRiderSnapshot(rider, "T");
  assert.deepEqual(s, {
    name: "Kamal Perera", photoUrl: "https://x/p.jpg", vehicleNumber: "WP ABC-1234",
    vehicleType: "bike", rating: 4.6, acceptedAt: "T",
  });
  assert.equal(JSON.stringify(s).includes("+9477"), false);
});

test("rating is null without server ratings; bad photo url is dropped", () => {
  const s = buildRiderSnapshot({...rider, ratingCount: 0, profilePhotoUrl: "javascript:x"}, null);
  assert.equal(s.rating, null);
  assert.equal(s.photoUrl, null);
  assert.equal(buildRiderSnapshot({}, null).name, "Rider");
});

test("customer snapshot is name only", () => {
  assert.deepEqual(buildCustomerSnapshot({displayName: "Nimal", phone: "+9471"}), {name: "Nimal"});
  assert.deepEqual(buildCustomerSnapshot(undefined), {name: "Customer"});
});

test("contacts prefer the booking phone", () => {
  assert.deepEqual(buildTripContacts({contactPhone: "+94770000000"}, rider, {displayName: "Nimal", phone: "+94711111111"}), {
    riderName: "Kamal Perera", riderPhone: "+94771234567", customerName: "Nimal", customerPhone: "+94770000000",
  });
  assert.equal(buildTripContacts({}, rider, {phone: "+94711111111"}).customerPhone, "+94711111111");
});

const snap = {riderSnapshot: {name: "K"}, customerSnapshot: {name: "N"}};

test("rider id is riderId only, matching the rules", () => {
  assert.equal(tripRiderId({riderId: "r"}), "r");
  assert.equal(tripRiderId({riderId: "", assignedRiderId: "a"}), "");
  assert.equal(tripRiderId({assignedRiderId: "a"}), "");
  assert.equal(contactsActionFor({status: "searching"}, {status: "accepted", riderId: "", assignedRiderId: "a"}), "none");
  assert.equal(contactsActionFor({status: "searching"}, {status: "accepted", assignedRiderId: "a"}), "none");
});

test("write on becoming active, or when snapshots are missing in any active status", () => {
  assert.equal(contactsActionFor({status: "searching"}, {status: "accepted", riderId: "r"}), "write");
  assert.equal(contactsActionFor(undefined, {status: "accepted", riderId: "r"}), "write");
  for (const status of ["accepted", "arrived", "in_progress"]) {
    assert.equal(contactsActionFor({status, riderId: "r"}, {status, riderId: "r"}), "write");
    assert.equal(contactsActionFor({status, riderId: "r", ...snap}, {status, riderId: "r", ...snap}), "none");
  }
  assert.equal(contactsActionFor({status: "accepted", riderId: "r", ...snap}, {status: "arrived", riderId: "r", ...snap}), "none");
  assert.equal(contactsActionFor({status: "accepted", riderId: "r", ...snap}, {status: "accepted", riderId: "r2", ...snap}), "write");
});

test("clear when the trip leaves active for anything", () => {
  for (const status of ["completed", "cancelled", "searching"]) {
    assert.equal(contactsActionFor({status: "in_progress", riderId: "r", ...snap}, {status, riderId: "r", ...snap}), "clear");
    assert.equal(contactsActionFor({status: "accepted", riderId: "r"}, {status}), "clear");
  }
  assert.equal(contactsActionFor({status: "accepted", riderId: "r", ...snap}, undefined), "clear");
  // Completed keeps its snapshots: later writes (e.g. rating) do nothing.
  assert.equal(keepsSnapshots({status: "completed"}), true);
  assert.equal(keepsSnapshots({status: "cancelled"}), false);
  assert.equal(contactsActionFor({status: "completed", ...snap}, {status: "completed", riderRated: true, ...snap}), "none");
  // Cancelled/reopened with snapshots still present clears them.
  assert.equal(contactsActionFor({status: "cancelled", ...snap}, {status: "cancelled", ...snap}), "clear");
  // After the clear lands (snapshots gone), nothing more to do.
  assert.equal(contactsActionFor({status: "completed", ...snap}, {status: "completed"}), "none");
  assert.equal(contactsActionFor({status: "completed"}, {status: "completed"}), "none");
  assert.equal(contactsActionFor(undefined, undefined), "none");
});
