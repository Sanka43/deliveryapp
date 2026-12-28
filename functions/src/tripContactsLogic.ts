/**
 * Pure builders for the data both sides of a ride see once it is accepted:
 * `trips/{id}.riderSnapshot`, `trips/{id}.customerSnapshot` (no phones) and
 * `trips/{id}/contacts/current` (phones). Only whitelisted fields are copied.
 */

/** Trip statuses during which the contacts doc exists and may be read. */
export const ACTIVE_TRIP_STATUSES = ["accepted", "arrived", "in_progress"];

/** Statuses that end a trip; the contacts doc is deleted on these. */
export const ENDED_TRIP_STATUSES = ["completed", "cancelled"];

type Doc = Record<string, unknown> | undefined | null;

const str = (v: unknown, max: number): string =>
  typeof v === "string" ? v.trim().slice(0, max) : "";

export interface RiderSnapshot {
  name: string;
  photoUrl: string | null;
  vehicleNumber: string;
  vehicleType: string;
  rating: number | null;
  acceptedAt: unknown;
}

export interface CustomerSnapshot {
  name: string;
}

export interface TripContacts {
  riderName: string;
  riderPhone: string;
  customerName: string;
  customerPhone: string;
}

export function riderDisplayName(rider: Doc): string {
  return str(rider?.fullName, 120) || str(rider?.name, 120) || "Rider";
}

export function customerDisplayName(customer: Doc): string {
  return str(customer?.displayName, 120) || str(customer?.name, 120) ||
    str(customer?.fullName, 120) || "Customer";
}

/**
 * `rating` comes only from the server aggregate (`riders.rating` written by
 * riderRatings.ts); it is null until the rider has at least one rating.
 */
export function buildRiderSnapshot(rider: Doc, acceptedAt: unknown): RiderSnapshot {
  const photo = str(rider?.profilePhotoUrl, 2048);
  const count = typeof rider?.ratingCount === "number" ? rider.ratingCount : 0;
  const rating = typeof rider?.rating === "number" &&
    Number.isFinite(rider.rating) && count > 0 ? rider.rating : null;
  return {
    name: riderDisplayName(rider),
    photoUrl: /^https:\/\//.test(photo) ? photo : null,
    vehicleNumber: str(rider?.vehicleNumber, 32),
    vehicleType: str(rider?.vehicleType, 32),
    rating,
    acceptedAt: acceptedAt ?? null,
  };
}

export function buildCustomerSnapshot(customer: Doc): CustomerSnapshot {
  return {name: customerDisplayName(customer)};
}

/** Customer phone: the number given at booking, else the profile phone. */
export function buildTripContacts(trip: Doc, rider: Doc, customer: Doc): TripContacts {
  return {
    riderName: riderDisplayName(rider),
    riderPhone: str(rider?.phone, 20),
    customerName: customerDisplayName(customer),
    customerPhone: str(trip?.contactPhone, 20) || str(customer?.phone, 20),
  };
}

/**
 * A completed trip keeps its snapshots (the rating screen shows the driver);
 * its contacts doc is still deleted.
 */
export function keepsSnapshots(trip: Doc): boolean {
  return str(trip?.status, 40) === "completed";
}

export type ContactsAction = "write" | "clear" | "none";

/**
 * The rider who may read `contacts/current`. Keyed on `riderId` only, the
 * same field the rules check, so we never write a doc its rider can't read.
 */
export function tripRiderId(trip: Doc): string {
  return str(trip?.riderId, 128);
}

export function isActiveTrip(trip: Doc): boolean {
  return ACTIVE_TRIP_STATUSES.includes(str(trip?.status, 40)) &&
    tripRiderId(trip) !== "";
}

/**
 * From a trip write: `write` when the trip is active with a rider and its
 * snapshots are missing or were taken for another rider; `clear` when it was
 * active and no longer is (completed, cancelled, back to searching, deleted);
 * else `none`.
 */
export function contactsActionFor(before: Doc, after: Doc): ContactsAction {
  if (isActiveTrip(after)) {
    const fresh = !isActiveTrip(before) ||
      tripRiderId(before) !== tripRiderId(after) ||
      !after?.riderSnapshot || !after?.customerSnapshot;
    return fresh ? "write" : "none";
  }
  if (isActiveTrip(before)) return "clear";
  const hasSnapshots = !!(after?.riderSnapshot || after?.customerSnapshot);
  if (hasSnapshots && !keepsSnapshots(after)) return "clear";
  return "none";
}
