import {createHash, randomUUID} from "crypto";
import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {fetchDrivingDistanceKm} from "./drivingDistance";

export type RideVehicleType = "wheel" | "bike" | "car";

export type TaxType = "fixed" | "percentage";

export type FareRates = {
  baseLkr: number;
  /** Distance in km included in the base fare (e.g. 1.0 km). */
  baseKm: number;
  /** Rate for each 500m (0.5 km) increment beyond baseKm. */
  per500mLkr: number;
  perKmLkr: number;
  minLkr: number;
  /** Surcharge per intermediate stop. Defaults to 0 for older configs. */
  perStopLkr: number;
  /** Waiting fee per minute (pickup). */
  waitingPerMinLkr: number;
  /** Free waiting minutes allowance at pickup (e.g. 3 mins). */
  freeWaitingMins: number;
  /** Mid-ride waiting fee per minute (stops and in-trip pauses). */
  midRideWaitingPerMinLkr: number;
  /** Free mid-ride waiting minutes allowance (default 0: charges from minute 1). */
  midRideFreeWaitingMins: number;
  /** Tax mode: 'fixed' (LKR) or 'percentage' (%). */
  taxType: TaxType;
  /** Tax value in LKR or %. */
  taxValue: number;
};
export type FareTable = Record<RideVehicleType, FareRates>;

export type FareBreakdown = {
  baseLkr: number;
  baseKm: number;
  extraKm: number;
  steps500m: number;
  distanceFareLkr: number;
  stopsFareLkr: number;
  pickupWaitingFareLkr: number;
  midRideWaitingFareLkr: number;
  waitingFareLkr: number;
  subtotalLkr: number;
  taxType: TaxType;
  taxValue: number;
  taxLkr: number;
  totalFareLkr: number;
};

const EARTH_RADIUS_KM = 6371.0088;

/** Max intermediate stops a customer can add between pickup and drop-off. */
export const MAX_RIDE_STOPS = 2;

/** Built-in defaults when `ride_fare_config/rates` is missing. */
export const DEFAULT_FARE_TABLE: FareTable = {
  wheel: {
    baseLkr: 150,
    baseKm: 1.0,
    per500mLkr: 20,
    perKmLkr: 40,
    minLkr: 250,
    perStopLkr: 50,
    waitingPerMinLkr: 4,
    freeWaitingMins: 3,
    midRideWaitingPerMinLkr: 4,
    midRideFreeWaitingMins: 0,
    taxType: "fixed",
    taxValue: 0,
  },
  bike: {
    baseLkr: 100,
    baseKm: 1.0,
    per500mLkr: 13,
    perKmLkr: 25,
    minLkr: 150,
    perStopLkr: 50,
    waitingPerMinLkr: 3,
    freeWaitingMins: 3,
    midRideWaitingPerMinLkr: 3,
    midRideFreeWaitingMins: 0,
    taxType: "fixed",
    taxValue: 0,
  },
  car: {
    baseLkr: 200,
    baseKm: 1.0,
    per500mLkr: 25,
    perKmLkr: 50,
    minLkr: 400,
    perStopLkr: 100,
    waitingPerMinLkr: 6,
    freeWaitingMins: 3,
    midRideWaitingPerMinLkr: 6,
    midRideFreeWaitingMins: 0,
    taxType: "fixed",
    taxValue: 0,
  },
};

const FARE_CACHE_TTL_MS = 60 * 1000;
const QUOTE_TTL_MS = 15 * 60 * 1000;

let fareCache: {table: FareTable; loadedAt: number} | null = null;

function parseFareRates(raw: unknown): FareRates | null {
  const m = (raw ?? {}) as Record<string, unknown>;
  const baseLkr = Math.floor(Number(m.baseLkr));
  const minLkr = Math.floor(Number(m.minLkr));
  const perStopLkr =
    m.perStopLkr === undefined ? 0 : Math.floor(Number(m.perStopLkr));

  const baseKm = m.baseKm === undefined ? 1.0 : Number(m.baseKm);
  const perKmLkrRaw =
    m.perKmLkr !== undefined ? Math.floor(Number(m.perKmLkr)) : NaN;
  let per500mLkr =
    m.per500mLkr !== undefined ? Math.floor(Number(m.per500mLkr)) : NaN;

  if (Number.isNaN(per500mLkr) && Number.isFinite(perKmLkrRaw)) {
    per500mLkr = Math.ceil(perKmLkrRaw / 2);
  }
  const perKmLkr = Number.isFinite(perKmLkrRaw) ?
    perKmLkrRaw :
    per500mLkr * 2;

  const waitingPerMinLkr =
    m.waitingPerMinLkr === undefined ?
      0 :
      Math.floor(Number(m.waitingPerMinLkr));
  const freeWaitingMins =
    m.freeWaitingMins === undefined ? 3 : Math.floor(Number(m.freeWaitingMins));
  const midRideWaitingPerMinLkr =
    m.midRideWaitingPerMinLkr === undefined ?
      waitingPerMinLkr :
      Math.floor(Number(m.midRideWaitingPerMinLkr));
  const midRideFreeWaitingMins =
    m.midRideFreeWaitingMins === undefined ?
      0 :
      Math.floor(Number(m.midRideFreeWaitingMins));

  const taxType: TaxType =
    String(m.taxType ?? "fixed").trim().toLowerCase() === "percentage" ?
      "percentage" :
      "fixed";
  const taxValue =
    m.taxValue === undefined ? 0 : Math.max(0, Number(m.taxValue));

  if (
    !Number.isFinite(baseLkr) ||
    !Number.isFinite(perKmLkr) ||
    !Number.isFinite(per500mLkr) ||
    !Number.isFinite(minLkr) ||
    !Number.isFinite(perStopLkr) ||
    !Number.isFinite(baseKm) ||
    !Number.isFinite(waitingPerMinLkr) ||
    !Number.isFinite(freeWaitingMins) ||
    !Number.isFinite(midRideWaitingPerMinLkr) ||
    !Number.isFinite(midRideFreeWaitingMins) ||
    !Number.isFinite(taxValue) ||
    baseLkr < 0 ||
    perKmLkr < 0 ||
    per500mLkr < 0 ||
    minLkr < 0 ||
    perStopLkr < 0 ||
    baseKm < 0 ||
    waitingPerMinLkr < 0 ||
    freeWaitingMins < 0 ||
    midRideWaitingPerMinLkr < 0 ||
    midRideFreeWaitingMins < 0 ||
    taxValue < 0
  ) {
    return null;
  }
  return {
    baseLkr,
    baseKm,
    per500mLkr,
    perKmLkr,
    minLkr,
    perStopLkr,
    waitingPerMinLkr,
    freeWaitingMins,
    midRideWaitingPerMinLkr,
    midRideFreeWaitingMins,
    taxType,
    taxValue,
  };
}

export function parseFareTable(
  data: Record<string, unknown> | undefined,
): FareTable | null {
  if (!data) {
    return null;
  }
  const bike = parseFareRates(data.bike);
  const wheel = parseFareRates(data.wheel);
  const car = parseFareRates(data.car);
  if (!bike || !wheel || !car) {
    return null;
  }
  return {bike, wheel, car};
}

/** Load admin rates from Firestore (cached ~60s). Falls back to defaults. */
export async function loadFareTable(): Promise<FareTable> {
  const now = Date.now();
  if (fareCache && now - fareCache.loadedAt < FARE_CACHE_TTL_MS) {
    return fareCache.table;
  }
  try {
    const snap = await getFirestore()
      .collection("ride_fare_config")
      .doc("rates")
      .get();
    const parsed = parseFareTable(
      snap.data() as Record<string, unknown> | undefined,
    );
    const table = parsed ?? DEFAULT_FARE_TABLE;
    fareCache = {table, loadedAt: now};
    return table;
  } catch {
    return fareCache?.table ?? DEFAULT_FARE_TABLE;
  }
}

/** Test helper — clear in-memory cache. */
export function clearFareTableCache(): void {
  fareCache = null;
}

export function haversineKm(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number,
): number {
  const toRad = (d: number) => (d * Math.PI) / 180;
  const phi1 = toRad(lat1);
  const phi2 = toRad(lat2);
  const dPhi = toRad(lat2 - lat1);
  const dLambda = toRad(lng2 - lng1);
  const a =
    Math.sin(dPhi / 2) ** 2 +
    Math.cos(phi1) * Math.cos(phi2) * Math.sin(dLambda / 2) ** 2;
  return EARTH_RADIUS_KM * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

export function computeFareBreakdown(
  vehicleType: RideVehicleType,
  distanceKm: number,
  table: FareTable = DEFAULT_FARE_TABLE,
  stopCount = 0,
  waitingMins = 0,
  midRideWaitingMins = 0,
): FareBreakdown {
  const rates = table[vehicleType] ?? DEFAULT_FARE_TABLE[vehicleType];
  const baseLkr = rates.baseLkr;
  const baseKm = rates.baseKm > 0 ? rates.baseKm : 1.0;
  const safeDistance = Math.max(0, Number(distanceKm) || 0);

  const extraKm = Math.max(0, Math.round((safeDistance - baseKm) * 10) / 10);
  const steps500m = extraKm > 0 ? Math.ceil(extraKm / 0.5) : 0;
  const per500mLkr =
    rates.per500mLkr > 0 ? rates.per500mLkr : Math.ceil(rates.perKmLkr / 2);
  const distanceFareLkr = steps500m * per500mLkr;

  const stops = Math.max(0, Math.floor(Number(stopCount) || 0));
  const stopsFareLkr = stops * (rates.perStopLkr || 0);

  const safeWaitingMins = Math.max(0, Math.floor(Number(waitingMins) || 0));
  const freeMins = Math.max(0, Math.floor(Number(rates.freeWaitingMins) || 0));
  const billableWaitingMins = Math.max(0, safeWaitingMins - freeMins);
  const pickupWaitingFareLkr = Math.ceil(
    billableWaitingMins * (rates.waitingPerMinLkr || 0),
  );

  const safeMidRideMins = Math.max(
    0,
    Math.floor(Number(midRideWaitingMins) || 0),
  );
  const midFreeMins = Math.max(
    0,
    Math.floor(Number(rates.midRideFreeWaitingMins) || 0),
  );
  const billableMidRideMins = Math.max(0, safeMidRideMins - midFreeMins);
  const midRideRate =
    rates.midRideWaitingPerMinLkr ?? rates.waitingPerMinLkr ?? 0;
  const midRideWaitingFareLkr = Math.ceil(billableMidRideMins * midRideRate);

  const waitingFareLkr = pickupWaitingFareLkr + midRideWaitingFareLkr;

  const subtotalBeforeMin =
    baseLkr + distanceFareLkr + stopsFareLkr + waitingFareLkr;
  const subtotalLkr = Math.max(rates.minLkr, subtotalBeforeMin);

  let taxLkr = 0;
  if (rates.taxType === "percentage") {
    taxLkr = Math.round((subtotalLkr * rates.taxValue) / 100);
  } else {
    taxLkr = Math.floor(rates.taxValue || 0);
  }
  const totalFareLkr = subtotalLkr + taxLkr;

  return {
    baseLkr,
    baseKm,
    extraKm,
    steps500m,
    distanceFareLkr,
    stopsFareLkr,
    pickupWaitingFareLkr,
    midRideWaitingFareLkr,
    waitingFareLkr,
    subtotalLkr,
    taxType: rates.taxType,
    taxValue: rates.taxValue,
    taxLkr,
    totalFareLkr,
  };
}

export function fareLkrForDistance(
  vehicleType: RideVehicleType,
  distanceKm: number,
  table: FareTable = DEFAULT_FARE_TABLE,
  stopCount = 0,
  waitingMins = 0,
  midRideWaitingMins = 0,
): number {
  if (!Number.isFinite(distanceKm) || distanceKm < 0) {
    return table[vehicleType]?.minLkr ?? 0;
  }
  return computeFareBreakdown(
    vehicleType,
    distanceKm,
    table,
    stopCount,
    waitingMins,
    midRideWaitingMins,
  ).totalFareLkr;
}

/** Straight-line distance across consecutive points (pickup, stops…, dropoff). */
export function multiLegKm(
  points: Array<{lat: number; lng: number}>,
): number {
  let total = 0;
  for (let i = 0; i < points.length - 1; i++) {
    total += haversineKm(
      points[i].lat,
      points[i].lng,
      points[i + 1].lat,
      points[i + 1].lng,
    );
  }
  return total;
}

function parsePlace(raw: unknown): {lat: number; lng: number; label: string} {
  const m = (raw ?? {}) as Record<string, unknown>;
  const lat = Number(m.lat);
  const lng = Number(m.lng);
  const label = String(m.label ?? "").trim();
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || !label) {
    throw new HttpsError(
      "invalid-argument",
      "pickup/dropoff need lat, lng, and label.",
    );
  }
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
    throw new HttpsError("invalid-argument", "Invalid coordinates.");
  }
  if (label.length > 240) {
    throw new HttpsError("invalid-argument", "Address label is too long.");
  }
  return {lat, lng, label};
}

function parseStops(
  raw: unknown,
): Array<{lat: number; lng: number; label: string}> {
  if (raw === undefined || raw === null) {
    return [];
  }
  if (!Array.isArray(raw)) {
    throw new HttpsError("invalid-argument", "stops must be a list.");
  }
  if (raw.length > MAX_RIDE_STOPS) {
    throw new HttpsError(
      "invalid-argument",
      `A ride can have at most ${MAX_RIDE_STOPS} stops.`,
    );
  }
  return raw.map((s) => parsePlace(s));
}

function parseVehicle(raw: unknown): RideVehicleType {
  const v = String(raw ?? "").trim().toLowerCase();
  if (v === "wheel" || v === "bike" || v === "car") {
    return v;
  }
  throw new HttpsError(
    "invalid-argument",
    "vehicleType must be wheel, bike, or car.",
  );
}

async function calculateTripDistanceKm(
  points: Array<{lat: number; lng: number}>,
  avoid?: string,
): Promise<number> {
  const straightLine = Math.round(multiLegKm(points) * 10) / 10;
  if (straightLine < 0.1) {
    return straightLine;
  }
  let totalKm = 0;
  let allLegsOk = true;
  for (let i = 0; i < points.length - 1; i++) {
    const origin = points[i];
    const dest = points[i + 1];
    let legKm: number | null = null;
    try {
      legKm = await fetchDrivingDistanceKm(
        origin.lat,
        origin.lng,
        dest.lat,
        dest.lng,
        avoid,
      );
    } catch {
      legKm = null;
    }
    if (legKm != null && Number.isFinite(legKm) && legKm > 0) {
      totalKm += legKm;
    } else {
      allLegsOk = false;
      break;
    }
  }
  if (!allLegsOk || totalKm <= 0) {
    return straightLine;
  }
  return Math.round(totalKm * 10) / 10;
}

async function createQuoteDocs(
  customerId: string,
  pickup: {lat: number; lng: number; label: string},
  dropoff: {lat: number; lng: number; label: string},
  vehicleTypes: RideVehicleType[],
  stops: Array<{lat: number; lng: number; label: string}> = [],
): Promise<
  Array<{
    quoteId: string;
    vehicleType: RideVehicleType;
    distanceKm: number;
    fareLkr: number;
    breakdown: FareBreakdown;
    expiresAtMs: number;
    trafficLabel: string;
  }>
> {
  const points = [pickup, ...stops, dropoff];
  const straightLineKm = Math.round(multiLegKm(points) * 10) / 10;
  if (straightLineKm < 0.1) {
    throw new HttpsError(
      "invalid-argument",
      "Pickup and drop-off are too close.",
    );
  }

  // Pre-calculate driving distance: avoid expressways/tolls for two-wheelers and wheels,
  // standard driving distance for cars. Falls back to straightLineKm if API unavailable.
  const needsHighwayAvoid = vehicleTypes.some((v) => v === "bike" || v === "wheel");
  const needsCar = vehicleTypes.some((v) => v === "car");

  const [avoidKm, directKm] = await Promise.all([
    needsHighwayAvoid
      ? calculateTripDistanceKm(points, "highways|tolls")
      : Promise.resolve(straightLineKm),
    needsCar
      ? calculateTripDistanceKm(points)
      : Promise.resolve(straightLineKm),
  ]);

  const fareTable = await loadFareTable();
  const expiresAt = Timestamp.fromMillis(Date.now() + QUOTE_TTL_MS);
  const expiresAtMs = expiresAt.toMillis();
  const db = getFirestore();
  const batch = db.batch();
  const quotes: Array<{
    quoteId: string;
    vehicleType: RideVehicleType;
    distanceKm: number;
    fareLkr: number;
    breakdown: FareBreakdown;
    expiresAtMs: number;
    trafficLabel: string;
  }> = [];

  for (const vehicleType of vehicleTypes) {
    const distanceKm =
      (vehicleType === "bike" || vehicleType === "wheel")
        ? avoidKm
        : directKm;
    const quoteId = randomUUID();
    const breakdown = computeFareBreakdown(
      vehicleType,
      distanceKm,
      fareTable,
      stops.length,
      0,
    );
    const fareLkr = breakdown.totalFareLkr;
    batch.set(db.collection("ride_fare_quotes").doc(quoteId), {
      customerId,
      vehicleType,
      pickup,
      dropoff,
      stops,
      distanceKm,
      fareLkr,
      breakdown,
      expiresAt,
      createdAt: FieldValue.serverTimestamp(),
    });
    quotes.push({
      quoteId,
      vehicleType,
      distanceKm,
      fareLkr,
      breakdown,
      expiresAtMs,
      trafficLabel: "Normal traffic",
    });
  }

  await batch.commit();
  return quotes;
}

export const quoteRideFare = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to get a fare quote.");
    }

    const vehicleType = parseVehicle(request.data?.vehicleType);
    const pickup = parsePlace(request.data?.pickup);
    const dropoff = parsePlace(request.data?.dropoff);
    const stops = parseStops(request.data?.stops);
    const [quote] = await createQuoteDocs(
      request.auth.uid,
      pickup,
      dropoff,
      [vehicleType],
      stops,
    );
    return quote;
  },
);

/** One round-trip for all vehicle fares (Bike / Wheel / Car). */
export const quoteRideFares = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to get a fare quote.");
    }

    const pickup = parsePlace(request.data?.pickup);
    const dropoff = parsePlace(request.data?.dropoff);
    const stops = parseStops(request.data?.stops);
    const quotes = await createQuoteDocs(
      request.auth.uid,
      pickup,
      dropoff,
      ["bike", "wheel", "car"],
      stops,
    );
    return {quotes};
  },
);

export async function loadValidQuote(
  quoteId: string,
  uid: string,
): Promise<{
  vehicleType: RideVehicleType;
  pickup: {lat: number; lng: number; label: string};
  dropoff: {lat: number; lng: number; label: string};
  stops: Array<{lat: number; lng: number; label: string}>;
  distanceKm: number;
  fareLkr: number;
  breakdown?: FareBreakdown;
}> {
  const snap = await getFirestore()
    .collection("ride_fare_quotes")
    .doc(quoteId)
    .get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Fare quote not found.");
  }
  const data = snap.data()!;
  if (String(data.customerId) !== uid) {
    throw new HttpsError("permission-denied", "This quote is not yours.");
  }
  if (data.usedTripId) {
    throw new HttpsError("failed-precondition", "Fare quote already used.");
  }
  const expiresAt = data.expiresAt as Timestamp | undefined;
  if (!expiresAt || expiresAt.toMillis() < Date.now()) {
    throw new HttpsError("failed-precondition", "Fare quote expired.");
  }
  const vehicleType = parseVehicle(data.vehicleType);
  const distanceKm = Number(data.distanceKm);
  const fareLkr = Math.floor(Number(data.fareLkr));
  const stops = Array.isArray(data.stops) ? parseStops(data.stops) : [];
  const rawBreakdown = data.breakdown as Record<string, unknown> | undefined;

  let breakdown: FareBreakdown | undefined;
  if (rawBreakdown && typeof rawBreakdown === "object") {
    breakdown = {
      baseLkr: Math.floor(Number(rawBreakdown.baseLkr || 0)),
      baseKm: Number(rawBreakdown.baseKm || 1.0),
      extraKm: Number(rawBreakdown.extraKm || 0),
      steps500m: Math.floor(Number(rawBreakdown.steps500m || 0)),
      distanceFareLkr: Math.floor(Number(rawBreakdown.distanceFareLkr || 0)),
      stopsFareLkr: Math.floor(Number(rawBreakdown.stopsFareLkr || 0)),
      pickupWaitingFareLkr: Math.floor(
        Number(rawBreakdown.pickupWaitingFareLkr || 0),
      ),
      midRideWaitingFareLkr: Math.floor(
        Number(rawBreakdown.midRideWaitingFareLkr || 0),
      ),
      waitingFareLkr: Math.floor(Number(rawBreakdown.waitingFareLkr || 0)),
      subtotalLkr: Math.floor(Number(rawBreakdown.subtotalLkr || 0)),
      taxType:
        String(rawBreakdown.taxType ?? "fixed").toLowerCase() === "percentage" ?
          "percentage" :
          "fixed",
      taxValue: Number(rawBreakdown.taxValue || 0),
      taxLkr: Math.floor(Number(rawBreakdown.taxLkr || 0)),
      totalFareLkr: Math.floor(Number(rawBreakdown.totalFareLkr || fareLkr)),
    };
  }

  return {
    vehicleType,
    pickup: parsePlace(data.pickup),
    dropoff: parsePlace(data.dropoff),
    // Older quote docs predate this field — default to no stops.
    stops,
    distanceKm,
    fareLkr,
    breakdown,
  };
}

/** Shared PayHere merchant config, used by both the ride and order checkouts. */
export function payHereConfig(): {
  merchantId: string;
  merchantSecret: string;
  /**
   * Secret for the "Domain" integration (mnd.lk) — separate from
   * merchantSecret ("Mobile App") because PayHere issues a distinct secret
   * per registered domain/app. Falls back to merchantSecret if unset, so a
   * missing env var degrades to the pre-split behavior rather than throwing.
   */
  domainMerchantSecret: string;
  sandbox: boolean;
  returnUrl: string;
  cancelUrl: string;
  notifyUrl: string;
  checkoutPageUrl: string;
} {
  const merchantId = (process.env.PAYHERE_MERCHANT_ID ?? "").trim();
  const merchantSecret = (process.env.PAYHERE_MERCHANT_SECRET ?? "").trim();
  const domainMerchantSecret =
    (process.env.PAYHERE_DOMAIN_MERCHANT_SECRET ?? "").trim() ||
    merchantSecret;
  const mode = (process.env.PAYHERE_MODE ?? "sandbox").trim().toLowerCase();
  const returnUrl =
    (process.env.PAYHERE_RETURN_URL ?? "").trim() ||
    "https://mnd-masterndelivery.web.app/rides/pay-return";
  const cancelUrl =
    (process.env.PAYHERE_CANCEL_URL ?? "").trim() ||
    "https://mnd-masterndelivery.web.app/rides/pay-cancel";
  const notifyUrl =
    (process.env.PAYHERE_NOTIFY_URL ?? "").trim() ||
    "https://asia-south1-mnd-masterndelivery.cloudfunctions.net/payHereNotify";
  // Server-hosted self-submitting checkout form. Every caller (mnd.lk web,
  // and all mobile apps' in-app WebViews) loads this same URL, so the POST
  // to PayHere always carries this one domain's Origin/Referer — PayHere
  // only needs a single "Domain" integration authorized for it, instead of
  // one authorization per calling app.
  const checkoutPageUrl =
    (process.env.PAYHERE_CHECKOUT_PAGE_URL ?? "").trim() ||
    "https://mnd.lk/payhere-checkout";

  if (!merchantId || !merchantSecret) {
    throw new HttpsError(
      "failed-precondition",
      "PayHere is not configured (PAYHERE_MERCHANT_ID / PAYHERE_MERCHANT_SECRET).",
    );
  }

  return {
    merchantId,
    merchantSecret,
    domainMerchantSecret,
    sandbox: mode !== "live",
    returnUrl,
    cancelUrl,
    notifyUrl,
    checkoutPageUrl,
  };
}

/** PayHere checkout hash: MD5(merchant_id + order_id + amount + currency + MD5(merchant_secret)). */
export function payHereCheckoutHash(
  merchantId: string,
  orderId: string,
  amount: string,
  currency: string,
  merchantSecret: string,
): string {
  const secretHash = createHash("md5")
    .update(merchantSecret)
    .digest("hex")
    .toUpperCase();
  return createHash("md5")
    .update(merchantId + orderId + amount + currency + secretHash)
    .digest("hex")
    .toUpperCase();
}

export function payHereNotifyHash(
  merchantId: string,
  orderId: string,
  amount: string,
  currency: string,
  statusCode: string,
  merchantSecret: string,
): string {
  const secretHash = createHash("md5")
    .update(merchantSecret)
    .digest("hex")
    .toUpperCase();
  return createHash("md5")
    .update(merchantId + orderId + amount + currency + statusCode + secretHash)
    .digest("hex")
    .toUpperCase();
}
