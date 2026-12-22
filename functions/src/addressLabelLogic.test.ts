import assert from "node:assert/strict";
import {test} from "node:test";
import {isPlusCode, pickReadableAddress, startsWithPlusCode, stripPlusCodes} from "./addressLabelLogic";

test("plus code detection", () => {
  for (const c of ["X3P4+XXW", "x3p4+xxw", "7MJ4X3P4+XX", "X3P4+"]) assert.ok(isPlusCode(c), c);
  for (const c of ["Badulla", "A1B2+C3D", "123+45", "", "X3P4 XXW"]) assert.ok(!isPlusCode(c), c);
  assert.ok(startsWithPlusCode("X3P4+XXW, Badulla, Sri Lanka"));
  assert.ok(startsWithPlusCode("X3P4+XXW Badulla"));
  assert.ok(!startsWithPlusCode("Lower Street, Badulla"));
  assert.equal(stripPlusCodes("X3P4+XXW, Badulla, Sri Lanka"), "Badulla");
  assert.equal(stripPlusCodes("X3P4+XXW Lower St, Badulla"), "Lower St, Badulla");
});

test("prefers a street address over a leading plus code", () => {
  const r = pickReadableAddress([
    {formatted_address: "X3P4+XXW, Badulla, Sri Lanka", types: ["plus_code"]},
    {formatted_address: "Lower Street, Badulla, Sri Lanka", types: ["route"]},
  ]);
  assert.deepEqual(r, {label: "Lower Street, Badulla", source: "street", plusCode: "X3P4+XXW"});
});

test("builds street + area from components when every formatted address is a plus code", () => {
  const r = pickReadableAddress([{
    formatted_address: "X3P4+XXW, Sri Lanka",
    types: ["plus_code"],
    address_components: [
      {long_name: "X3P4+XXW", types: ["plus_code"]},
      {long_name: "Unnamed Road", types: ["route"]},
      {long_name: "Hali Ela", types: ["locality"]},
    ],
  }], "X3P4+XXW");
  assert.equal(r.label, "Hali Ela");
  assert.equal(r.source, "area");
});

test("plus code only as last resort", () => {
  assert.deepEqual(pickReadableAddress([], "X3P4+XXW"),
    {label: "X3P4+XXW", source: "plus_code", plusCode: "X3P4+XXW"});
  assert.deepEqual(pickReadableAddress([]), {label: "", source: "none", plusCode: null});
});
