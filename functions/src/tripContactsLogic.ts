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

export type ContactsAction = "write" | "delete" | "none";

/**
 * Decides from a trip write what to do: `write` when the trip has just become
 * accepted with a rider, `delete` when it has just ended, else `none`.
 */
export function contactsActionFor(before: Doc, after: Doc): ContactsAction {
  const was = str(before?.status, 40);
  const now = str(after?.status, 40);
  const rider = str(after?.riderId, 128) || str(after?.assignedRiderId, 128);
  if (now === "accepted" && was !== "accepted" && rider) return "write";
  if (ENDED_TRIP_STATUSES.includes(now) && !ENDED_TRIP_STATUSES.includes(was)) {
    return "delete";
  }
  return "none";
}
