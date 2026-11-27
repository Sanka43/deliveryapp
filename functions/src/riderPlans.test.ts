import test from "node:test";
import assert from "node:assert/strict";
import {
  parseRiderPlanConfig,
  DEFAULT_RIDER_PLAN_CONFIG,
} from "./riderPlans";

test("riderPlans config parsing", async (t) => {
  await t.test("falls back to DEFAULT_RIDER_PLAN_CONFIG on empty data", () => {
    const config = parseRiderPlanConfig(undefined);
    assert.deepEqual(config, DEFAULT_RIDER_PLAN_CONFIG);
  });

  await t.test("parses custom prices and durations", () => {
    const raw = {
      plan_1day: {priceLkr: 250, originalPriceLkr: 300, durationDays: 1, title: "Custom 1-Day"},
      plan_7day: {priceLkr: 950, durationDays: 7, title: "Custom 7-Day"},
    };
    const config = parseRiderPlanConfig(raw);
    assert.equal(config.plan_1day.priceLkr, 250);
    assert.equal(config.plan_1day.originalPriceLkr, 300);
    assert.equal(config.plan_1day.title, "Custom 1-Day");
    assert.equal(config.plan_7day.priceLkr, 950);
    assert.equal(config.plan_7day.originalPriceLkr, undefined);
    // Unspecified keys should fall back to defaults
    assert.equal(config.plan_14day.priceLkr, DEFAULT_RIDER_PLAN_CONFIG.plan_14day.priceLkr);
    assert.equal(config.plan_30day.priceLkr, DEFAULT_RIDER_PLAN_CONFIG.plan_30day.priceLkr);
  });

  await t.test("clamps negative or non-finite prices to default", () => {
    const raw = {
      plan_1day: {priceLkr: -50, originalPriceLkr: "invalid", durationDays: 1},
      plan_7day: {priceLkr: "invalid", durationDays: 7},
    };
    const config = parseRiderPlanConfig(raw as Record<string, unknown>);
    assert.equal(config.plan_1day.priceLkr, DEFAULT_RIDER_PLAN_CONFIG.plan_1day.priceLkr);
    assert.equal(config.plan_1day.originalPriceLkr, undefined);
    assert.equal(config.plan_7day.priceLkr, DEFAULT_RIDER_PLAN_CONFIG.plan_7day.priceLkr);
  });
});
