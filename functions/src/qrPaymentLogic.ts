/** Pure rules for BRUM bank accounts and ride QR payments. No Firestore here. */

export type PaymentAccountInput = {
  bankName: string;
  accountName: string;
  accountNumber: string;
  branch: string;
  qrImageUrl: string;
  qrImagePath: string;
  active: boolean;
  sortOrder: number;
};

type Result<T> = {ok: true; value: T} | {ok: false; error: string};

const text = (v: unknown, max: number) =>
  String(v ?? "").trim().replace(/\s+/g, " ").slice(0, max);

/**
 * Storage path of a QR image uploaded through the admin panel, or null when
 * the link points anywhere else. The app shows this image to people who are
 * about to send money, so only our own `payment_qr/` folder is accepted.
 */
export function qrPathFromUrl(url: string, projectId: string): string | null {
  let parsed: URL;
  try {
    parsed = new URL(url);
  } catch {
    return null;
  }
  if (
    parsed.protocol !== "https:" ||
    parsed.host !== "firebasestorage.googleapis.com"
  ) {
    return null;
  }
  const match = /^\/v0\/b\/([^/]+)\/o\/([^/]+)$/.exec(parsed.pathname);
  if (!match || !projectId || !match[1].startsWith(`${projectId}.`)) {
    return null;
  }
  let path: string;
  try {
    path = decodeURIComponent(match[2]);
  } catch {
    return null;
  }
  return /^payment_qr\/[\w.-]+$/.test(path) ? path : null;
}

export function parsePaymentAccount(
  raw: Record<string, unknown>,
  projectId: string,
): Result<PaymentAccountInput> {
  const bankName = text(raw.bankName, 80);
  const accountName = text(raw.accountName, 120);
  const accountNumber = String(raw.accountNumber ?? "").replace(/[\s-]/g, "");
  const branch = text(raw.branch, 80);
  if (!bankName) return {ok: false, error: "Bank name is required."};
  if (!accountName) return {ok: false, error: "Account name is required."};
  if (!/^\d{5,20}$/.test(accountNumber)) {
    return {ok: false, error: "Account number must be 5 to 20 digits."};
  }
  const qrImageUrl = String(raw.qrImageUrl ?? "").trim();
  const qrImagePath = qrImageUrl ? qrPathFromUrl(qrImageUrl, projectId) : "";
  if (qrImagePath === null) {
    return {ok: false, error: "QR image must be uploaded from the admin panel."};
  }
  const order = Math.trunc(Number(raw.sortOrder ?? 0));
  return {
    ok: true,
    value: {
      bankName,
      accountName,
      accountNumber,
      branch,
      qrImageUrl,
      qrImagePath,
      active: raw.active !== false,
      sortOrder: Number.isFinite(order) ? Math.min(Math.max(order, 0), 999) : 0,
    },
  };
}

export type QrProof = {reference: string; referenceKey: string; slipPath: string};

/** Rider's proof: a bank reference, a slip photo of their own, or both. */
export function parseQrProof(
  raw: {reference?: unknown; slipPath?: unknown},
  riderId: string,
): Result<QrProof> {
  const reference = text(raw.reference, 60);
  const referenceKey = reference.toUpperCase().replace(/[^A-Z0-9]/g, "");
  const slipPath = String(raw.slipPath ?? "").trim();
  if (slipPath) {
    const prefix = `riders/${riderId}/ride_slips/`;
    if (
      !slipPath.startsWith(prefix) ||
      !/^[\w-]+\.jpg$/.test(slipPath.slice(prefix.length))
    ) {
      return {ok: false, error: "Slip photo is not valid. Please add it again."};
    }
  }
  if (!slipPath && referenceKey.length < 4) {
    return {
      ok: false,
      error: "Enter the bank reference number or add a photo of the slip.",
    };
  }
  return {ok: true, value: {reference, referenceKey, slipPath}};
}

/**
 * What the customer picked at booking. A QR ride is stored as `cash` until an
 * admin approves the transfer, so the driver can still take cash instead and
 * the money rules stay the same; `paymentChoice` only says what to expect.
 * `bank` (direct bank transfer) is handled exactly like `qr` after the ride;
 * it is kept separate so the record shows what the customer actually chose.
 */
export function parseRidePaymentChoice(raw: unknown): {
  paymentMethod: "cash" | "payhere";
  paymentChoice: "cash" | "qr" | "bank" | "payhere";
} {
  const v = String(raw ?? "").trim().toLowerCase();
  if (v === "payhere") return {paymentMethod: "payhere", paymentChoice: "payhere"};
  return {paymentMethod: "cash", paymentChoice: v === "qr" || v === "bank" ? v : "cash"};
}

/** True while a QR payment is waiting for admin to check the bank account. */
export function isQrPaymentSubmitted(trip: Record<string, unknown>): boolean {
  const qr = trip.qrPayment as {status?: unknown} | null | undefined;
  return qr?.status === "submitted" && trip.paymentStatus !== "paid";
}

/** Null when the rider may report a QR payment for this trip, else why not. */
export function qrSubmitBlocker(
  trip: Record<string, unknown>,
  riderId: string,
): {code: "permission-denied" | "failed-precondition"; message: string} | null {
  const assigned = String(trip.riderId ?? trip.assignedRiderId ?? "").trim();
  if (!assigned || assigned !== riderId) {
    return {
      code: "permission-denied",
      message: "Only the driver of this ride can do this.",
    };
  }
  const fail = (message: string) =>
    ({code: "failed-precondition" as const, message});
  if (String(trip.status ?? "").trim().toLowerCase() !== "completed") {
    return fail("Finish the ride before taking payment.");
  }
  if (String(trip.paymentStatus ?? "").trim().toLowerCase() === "paid") {
    return fail("This ride is already paid.");
  }
  if (isQrPaymentSubmitted(trip)) {
    return fail("This payment is already being checked.");
  }
  if (!(tripFareLkr(trip) > 0)) {
    return fail("Trip fare is missing.");
  }
  return null;
}

/** Same rounding as the rider credit in riderEarnings.ts. */
export function tripFareLkr(trip: Record<string, unknown>): number {
  const fare = Math.round(Number(trip.estimatedFareLkr ?? 0));
  return Number.isFinite(fare) ? fare : 0;
}
