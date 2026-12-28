import {test} from "node:test";
import assert from "node:assert/strict";
import {
  buildCustomerSnapshot, buildRiderSnapshot, buildTripContacts, contactsActionFor,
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

test("action follows status transitions", () => {
  assert.equal(contactsActionFor({status: "searching"}, {status: "accepted", riderId: "r"}), "write");
  assert.equal(contactsActionFor({status: "searching"}, {status: "accepted"}), "none");
  assert.equal(contactsActionFor({status: "accepted"}, {status: "accepted", riderId: "r"}), "none");
  assert.equal(contactsActionFor({status: "accepted"}, {status: "arrived", riderId: "r"}), "none");
  assert.equal(contactsActionFor({status: "in_progress"}, {status: "completed"}), "delete");
  assert.equal(contactsActionFor({status: "accepted"}, {status: "cancelled"}), "delete");
  assert.equal(contactsActionFor({status: "completed"}, {status: "completed"}), "none");
  assert.equal(contactsActionFor(undefined, undefined), "none");
});
