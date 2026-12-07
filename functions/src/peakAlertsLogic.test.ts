import {test} from "node:test";
import assert from "node:assert/strict";
import {
  DEFAULT_PEAK_CONFIG as C, cellFor, computeCellStats, isQuietHour,
  planAlerts, readPeakConfig, skipReason, nextRiderState, colomboClock,
  RiderAlertCandidate,
} from "./peakAlertsLogic";

// 2026-12-07 12:00 Asia/Colombo = 06:30 UTC
const NOON = Date.UTC(2026, 11, 7, 6, 30);
const NUGEGODA = {lat: 6.8649, lng: 79.8997};
const pts = (n: number, p = NUGEGODA) =>
  Array.from({length: n}, () => ({...p, label: "Nugegoda"}));

test("config: defaults and bad values fall back", () => {
  assert.deepEqual(readPeakConfig(undefined), C);
  const c = readPeakConfig({threshold: "x", radiusKm: 8, dailyCap: -1, enabled: false});
  assert.equal(c.threshold, 2);
  assert.equal(c.radiusKm, 8);
  assert.equal(c.dailyCap, 4);
  assert.equal(c.enabled, false);
});

test("cells: same area shares a cell, ~2km grid", () => {
  assert.equal(cellFor(6.8649, 79.8997).id, cellFor(6.8650, 79.8999).id);
  assert.notEqual(cellFor(6.8649, 79.8997).id, cellFor(6.9271, 79.8612).id);
});

test("peak: ratio >= threshold and demand >= minDemand", () => {
  const [s] = computeCellStats(pts(4), pts(2), C);
  assert.equal(s.demand, 4);
  assert.equal(s.supply, 2);
  assert.equal(s.peak, true);
  assert.equal(s.label, "Nugegoda");
});

test("peak: below threshold or too little demand is not peak", () => {
  assert.equal(computeCellStats(pts(4), pts(3), C)[0].peak, false);
  assert.equal(computeCellStats(pts(2), [], C)[0].peak, false);
  assert.equal(computeCellStats(pts(3), [], C)[0].peak, true);
});

test("peak: invalid coords ignored", () => {
  assert.equal(computeCellStats([{lat: NaN, lng: 1}, {lat: 0, lng: 0}], [], C).length, 0);
});

test("quiet hours 23:00-06:00 Colombo", () => {
  assert.equal(isQuietHour(NOON, C), false);
  assert.equal(isQuietHour(Date.UTC(2026, 11, 7, 17, 30), C), true); // 23:00
  assert.equal(isQuietHour(Date.UTC(2026, 11, 7, 0, 29), C), true); // 05:59
  assert.equal(isQuietHour(Date.UTC(2026, 11, 7, 0, 30), C), false); // 06:00
});

const rider = (o: Partial<RiderAlertCandidate> = {}): RiderAlertCandidate => ({
  riderId: "r1", lat: 6.87, lng: 79.90, online: false, status: "approved",
  cashHoldActive: false, peakAlertsEnabled: true, hasToken: true, ...o,
});

test("targeting: skip reasons", () => {
  const cell = cellFor(NUGEGODA.lat, NUGEGODA.lng);
  assert.equal(skipReason(rider(), cell, NOON, C), null);
  assert.equal(skipReason(rider({online: true}), cell, NOON, C), "online");
  assert.equal(skipReason(rider({status: "pending"}), cell, NOON, C), "not_approved");
  assert.equal(skipReason(rider({cashHoldActive: true}), cell, NOON, C), "cash_hold");
  assert.equal(skipReason(rider({peakAlertsEnabled: false}), cell, NOON, C), "opted_out");
  assert.equal(skipReason(rider({hasToken: false}), cell, NOON, C), "no_token");
  assert.equal(skipReason(rider({lat: NaN}), cell, NOON, C), "no_location");
  assert.equal(skipReason(rider({lat: 7.29, lng: 80.63}), cell, NOON, C), "too_far");
});

test("targeting: 45 min cooldown and daily cap of 4", () => {
  const cell = cellFor(NUGEGODA.lat, NUGEGODA.lng);
  const day = colomboClock(NOON).dayKey;
  assert.equal(skipReason(rider({lastSentAtMs: NOON - 44 * 60_000}), cell, NOON, C), "cooldown");
  assert.equal(skipReason(rider({lastSentAtMs: NOON - 45 * 60_000}), cell, NOON, C), null);
  assert.equal(skipReason(rider({dayKey: day, dayCount: 4}), cell, NOON, C), "daily_cap");
  assert.equal(skipReason(rider({dayKey: "2026-12-06", dayCount: 4}), cell, NOON, C), null);
});

test("nextRiderState resets on a new Colombo day", () => {
  const day = colomboClock(NOON).dayKey;
  assert.equal(nextRiderState({dayKey: day, dayCount: 2}, NOON).dayCount, 3);
  assert.equal(nextRiderState({dayKey: "2026-12-06", dayCount: 4}, NOON).dayCount, 1);
});

test("planAlerts: one alert per rider, nearest cell, none in quiet hours", () => {
  const stats = computeCellStats([...pts(5), ...pts(5, {lat: 6.84, lng: 79.92})], [], C);
  const plan = planAlerts([rider(), rider({riderId: "r2", online: true})], stats, NOON, C);
  assert.equal(plan.length, 1);
  assert.equal(plan[0].riderId, "r1");
  assert.equal(plan[0].cell.cell.id, cellFor(NUGEGODA.lat, NUGEGODA.lng).id);
  assert.equal(planAlerts([rider()], stats, Date.UTC(2026, 11, 7, 18), C).length, 0);
  assert.equal(planAlerts([rider()], stats, NOON, {...C, enabled: false}).length, 0);
});

// ---- Phase 2 ----
import {
  nearbyPeakZones, isConversion, summarizePeakLogs, parseManualBroadcast,
  planManualBroadcast, ZoneStatRow,
} from "./peakAlertsLogic";

const zone = (o: Partial<ZoneStatRow>): ZoneStatRow => ({
  cellId: "c", centerLat: NUGEGODA.lat, centerLng: NUGEGODA.lng, demand: 5, supply: 0,
  ratio: 5, peak: true, label: "Nugegoda", updatedAtMs: NOON - 60_000, ...o,
});

test("nearbyPeakZones: fresh, peak, within range, nearest first", () => {
  const rows = [
    zone({cellId: "far", centerLat: 7.2906, centerLng: 80.6337}), // Kandy
    zone({cellId: "stale", updatedAtMs: NOON - 20 * 60_000}),
    zone({cellId: "notpeak", peak: false}),
    zone({cellId: "near2", centerLat: 6.90, centerLng: 79.90}),
    zone({cellId: "near1"}),
  ];
  const z = nearbyPeakZones(rows, 6.865, 79.90, NOON, 15);
  assert.deepEqual(z.map((x) => x.cellId), ["near1", "near2"]);
  assert.deepEqual(nearbyPeakZones(rows, NaN, 79.9, NOON, 15), []);
});

test("isConversion: 30 min window, not before send", () => {
  assert.equal(isConversion(NOON, NOON + 29 * 60_000), true);
  assert.equal(isConversion(NOON, NOON + 31 * 60_000), false);
  assert.equal(isConversion(NOON, NOON - 1000), false);
});

test("summarizePeakLogs: today vs 7d, conversion rate, manual count", () => {
  const day = 86_400_000;
  const s = summarizePeakLogs([
    {riderId: "a", sentAtMs: NOON - 3_600_000, wentOnlineAtMs: NOON - 3_000_000},
    {riderId: "a", sentAtMs: NOON - 60_000, source: "manual"},
    {riderId: "b", sentAtMs: NOON - 2 * day, wentOnlineAtMs: NOON - 2 * day + 45 * 60_000},
    {riderId: "c", sentAtMs: NOON - 3 * day, wentOnlineAtMs: NOON - 3 * day + 60_000},
    {riderId: "d", sentAtMs: NOON - 9 * day},
  ], NOON);
  assert.deepEqual(s.today, {sent: 2, converted: 1, conversionRate: 0.5, uniqueRiders: 1, manual: 1});
  assert.equal(s.last7d.sent, 4);
  assert.equal(s.last7d.converted, 2);
  assert.equal(s.last7d.uniqueRiders, 3);
  assert.equal(s.daily.length, 7);
  assert.equal(s.daily[6].dayKey, "2026-12-07");
  assert.equal(summarizePeakLogs([], NOON).today.conversionRate, null);
});

test("parseManualBroadcast: validates input", () => {
  assert.throws(() => parseManualBroadcast({lat: "x", lng: 1}, C));
  assert.throws(() => parseManualBroadcast({lat: 6.8, lng: 79.9, radiusKm: 99}, C));
  assert.throws(() => parseManualBroadcast({lat: 6.8, lng: 79.9, body: "x".repeat(181)}, C));
  const ok = parseManualBroadcast({lat: 6.8, lng: 79.9, label: " Nugegoda ", title: ""}, C);
  assert.equal(ok.radiusKm, C.radiusKm);
  assert.equal(ok.label, "Nugegoda");
  assert.equal(ok.title, undefined);
});

test("planManualBroadcast: skips opted-out/capped, ignores cooldown + quiet hours", () => {
  const base: RiderAlertCandidate = {
    riderId: "r", lat: NUGEGODA.lat, lng: NUGEGODA.lng, online: false, status: "approved",
    cashHoldActive: false, peakAlertsEnabled: true, hasToken: true,
  };
  const MIDNIGHT = Date.UTC(2026, 11, 7, 18, 30); // 00:00 Colombo (quiet)
  const dk = colomboClock(MIDNIGHT).dayKey;
  const riders = [
    {...base, riderId: "ok", lastSentAtMs: MIDNIGHT - 60_000},
    {...base, riderId: "optout", peakAlertsEnabled: false},
    {...base, riderId: "capped", dayKey: dk, dayCount: C.dailyCap},
    {...base, riderId: "far", lat: 7.29, lng: 80.63},
    {...base, riderId: "online", online: true},
  ];
  const plan = planManualBroadcast(riders, {...NUGEGODA, radiusKm: 5}, MIDNIGHT, C);
  assert.deepEqual(plan.map((p) => p.riderId), ["ok"]);
});
