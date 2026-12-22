/**
 * Pure FCM payload builder for rider pushes.
 *
 * Riders on app builds that write `pushSchema >= 2` handle ride offers
 * themselves (full-screen alert, chosen sound), so they get a data-only
 * message. Older builds still need the `notification` block, or they would
 * show nothing while killed.
 */

export const RIDE_OFFER_TTL_MS = 30_000;
export const DATA_ONLY_PUSH_SCHEMA = 2;

export interface RiderPushInput {
  token: string;
  pushSchema: unknown;
  type: string;
  title: string;
  body: string;
  tripId?: string;
  orderId?: string;
  /** Ride offers only: epoch ms after which the app drops the alert. */
  expiresAtMs?: number;
  pickupLabel?: string;
  fareLkr?: number;
}

export interface RiderPushMessage {
  token: string;
  data: Record<string, string>;
  notification?: {title: string; body: string};
  android: {priority: "high"; ttl?: number};
  apns?: {payload: {aps: {sound: string}}};
}

export function readPushSchema(v: unknown): number {
  const n = typeof v === "number" ? v : Number.NaN;
  return Number.isInteger(n) && n > 0 ? n : 1;
}

export function usesDataOnly(pushSchema: unknown): boolean {
  return readPushSchema(pushSchema) >= DATA_ONLY_PUSH_SCHEMA;
}

/** Ride offers are data-only on new builds; everything else keeps its block. */
function isOffer(type: string): boolean {
  return type === "ride_request" || type === "delivery_request";
}

export function buildRiderPush(input: RiderPushInput): RiderPushMessage {
  const data: Record<string, string> = {
    type: input.type,
    title: input.title,
    body: input.body,
    tripId: input.tripId ?? "",
    orderId: input.orderId ?? "",
  };
  if (input.tripId) data.rideId = input.tripId;
  if (input.expiresAtMs !== undefined && Number.isFinite(input.expiresAtMs)) {
    data.expiresAt = String(Math.floor(input.expiresAtMs));
  }
  if (input.pickupLabel) data.pickupLabel = input.pickupLabel.slice(0, 100);
  if (input.fareLkr !== undefined && Number.isFinite(input.fareLkr)) {
    data.fareLkr = String(Math.round(input.fareLkr));
  }

  if (isOffer(input.type) && usesDataOnly(input.pushSchema)) {
    return {
      token: input.token,
      data,
      // Ride offers go stale in seconds; deliveries stay open longer.
      android: input.type === "ride_request" ?
        {priority: "high", ttl: RIDE_OFFER_TTL_MS} :
        {priority: "high"},
    };
  }
  return {
    token: input.token,
    notification: {title: input.title, body: input.body},
    data,
    android: {priority: "high"},
    apns: {payload: {aps: {sound: "default"}}},
  };
}
