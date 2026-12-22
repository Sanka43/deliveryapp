import {test} from "node:test";
import assert from "node:assert/strict";
import {DRIVER_NOTE_MAX, sanitizeDriverNote} from "./rideNoteLogic";

test("sanitizeDriverNote trims whitespace", () => {
  assert.equal(sanitizeDriverNote("  gate 2  "), "gate 2");
});

test("sanitizeDriverNote caps at 200 characters", () => {
  assert.equal(sanitizeDriverNote("a".repeat(500)).length, DRIVER_NOTE_MAX);
  assert.equal(sanitizeDriverNote("b".repeat(200)), "b".repeat(200));
});

test("sanitizeDriverNote does not split emoji or Sinhala code points", () => {
  const out = sanitizeDriverNote("ක".repeat(199) + "😀😀");
  assert.equal(Array.from(out).length, DRIVER_NOTE_MAX);
  assert.ok(out.endsWith("😀"));
});

test("sanitizeDriverNote returns empty for non-strings", () => {
  assert.equal(sanitizeDriverNote(undefined), "");
  assert.equal(sanitizeDriverNote(null), "");
  assert.equal(sanitizeDriverNote({x: 1}), "");
  assert.equal(sanitizeDriverNote("   "), "");
});
