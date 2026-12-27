import {test} from "node:test";
import assert from "node:assert/strict";
import {
  exportRiderMessagesCsv,
  formatColomboDateTime,
  formatRs,
  pickLocale,
  placeholders,
  RIDER_LOCALES,
  RIDER_MESSAGES,
  RiderKey,
  renderRiderMsg,
  riderText,
} from "./riderMessages";

const keys = Object.keys(RIDER_MESSAGES) as RiderKey[];

test("pickLocale: si and ta from the rider doc", () => {
  assert.equal(pickLocale({locale: "si"}), "si");
  assert.equal(pickLocale({locale: "ta"}), "ta");
  assert.equal(pickLocale({locale: "si_LK"}), "si");
  assert.equal(pickLocale({locale: " TA-lk "}), "ta");
  assert.equal(pickLocale({locale: "en"}), "en");
});

test("pickLocale: missing or bad locale is en", () => {
  for (const doc of [undefined, null, {}, {locale: ""}, {locale: "fr"},
    {locale: 42}, {locale: null}, "si", {language: "si"}]) {
    assert.equal(pickLocale(doc), "en", JSON.stringify(doc));
  }
});

test("riderText renders all three locales", () => {
  const vars = {pickup: "Kandy", fare: formatRs(450)};
  assert.equal(riderText("ride_request.body_fare", "en", vars), "Pickup: Kandy · Rs. 450");
  assert.equal(riderText("ride_request.body_fare", "si", vars), "පිකප්: Kandy · Rs. 450");
  assert.equal(riderText("ride_request.body_fare", "ta", vars), "பிக்கப்: Kandy · Rs. 450");
});

test("riderText: bad locale falls back to en", () => {
  for (const loc of [undefined, "", "fr", "SI", 7]) {
    assert.equal(riderText("ride_cancelled.title", loc), "Ride cancelled");
  }
});

test("every key has en, si and ta text and a status", () => {
  for (const key of keys) {
    const e = RIDER_MESSAGES[key];
    for (const loc of RIDER_LOCALES) {
      assert.ok(e[loc].trim().length > 0, `${key}.${loc} empty`);
    }
    assert.ok(e.status === "draft" || e.status === "reviewed", key);
  }
});

test("placeholder parity: si and ta use exactly the en placeholders", () => {
  for (const key of keys) {
    const e = RIDER_MESSAGES[key];
    const want = placeholders(e.en);
    assert.deepEqual(placeholders(e.si), want, `${key} si`);
    assert.deepEqual(placeholders(e.ta), want, `${key} ta`);
  }
});

test("no placeholder is left once all vars are given", () => {
  for (const key of keys) {
    const vars = Object.fromEntries(placeholders(RIDER_MESSAGES[key].en).map((p) => [p, "x"]));
    for (const loc of RIDER_LOCALES) {
      assert.doesNotMatch(riderText(key, loc, vars), /\{\w+\}/, `${key} ${loc}`);
    }
  }
});

test("keyVars render catalog labels in the rider's locale", () => {
  const msg = {
    title: "doc_expired.title" as const,
    body: "doc_expired.body" as const,
    keyVars: {docs: ["doc.license", "doc.insurance"] as RiderKey[]},
  };
  assert.match(renderRiderMsg(msg, "en").body, /^Driving license, Insurance expired/);
  assert.match(renderRiderMsg(msg, "si").body, /^රියදුරු බලපත්‍රය, රක්ෂණය/);
  assert.match(renderRiderMsg(msg, "ta").body, /^ஓட்டுநர் உரிமம், காப்பீடு/);
});

test("formatRs and Colombo time are locale-independent", () => {
  assert.equal(formatRs(1250.4), "Rs. 1,250");
  assert.equal(formatRs(Number.NaN), "Rs. 0");
  // 2026-12-27T08:10Z is 13:40 in Sri Lanka.
  assert.equal(formatColomboDateTime(Date.UTC(2026, 11, 27, 8, 10)), "2026-12-27 13:40");
});

test("sheet export: header, one row per key", () => {
  const lines = exportRiderMessagesCsv().trim().split("\n");
  assert.equal(lines[0], "key,en,si,ta,status");
  assert.equal(lines.length, keys.length + 1);
});
