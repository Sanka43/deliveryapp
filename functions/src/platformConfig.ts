import {getFirestore} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {DEFAULT_DELIVERY_FEE_CONFIG, DeliveryFeeConfig} from "./deliveryFee";
import {
  CashOwedLimits,
  DEFAULT_MAX_CASH_OWED_LKR,
  DEFAULT_ORDER_RIDER_COMMISSION_LKR,
  DEFAULT_RIDE_COMMISSION_LKR,
  readLkrConfig,
} from "./riderCashLogic";
import {RiderFeeRate, resolveFeeRate} from "./riderFeeLogic";
import {SERVICE_CHARGE_PERCENT} from "./serviceCharge";
import {IPG_FEE_PERCENT} from "./ipgFee";

/**
 * Admin-editable knobs from the "Fees & commissions" page in mnd_web
 * (`platform_config/fees`): `minDeliveryFeeLkr` / `pricePerKmLkr` feed the
 * delivery-fee curve, `serviceChargePercent` is the "Order commission" field
 * (which is the platform service charge shown to customers, not a separate
 * per-order commission). `rideCommissionType` ("fixed" | "percent") picks
 * whether a rider without a plan pays `rideCommissionLkr` or
 * `rideCommissionPercent` of the fare per ride; the `orderRiderCommission*`
 * trio does the same out of the delivery fee. `maxRiderBrumOwedLkr`
 * (fees) and `maxRiderShopOwedLkr` (shop money from COD orders) are how much a
 * rider may owe before new jobs stop being claimable; until the admin sets
 * them, the older single limit (`maxRiderCashOwedLkr`, then
 * `maxRiderCashInHandLkr`) is used for each. `ipgFeePercent` is the payment-gateway
 * processing fee added to the total only when paying online via PayHere.
 * includedKm / maxFee / flatFallback aren't exposed
 * there and stay fixed at their code defaults. Missing doc, missing fields,
 * or a read error all fall back to the hardcoded defaults so checkout never
 * breaks on a config problem.
 */
/** Flat surcharge added to a delivery order marked "Emergency" at checkout. */
export const DEFAULT_EMERGENCY_FEE_LKR = 200;

export type PlatformFeeConfig = {
  delivery: DeliveryFeeConfig;
  serviceChargePercent: number;
  rideFeeRate: RiderFeeRate;
  deliveryFeeRate: RiderFeeRate;
  cashOwedLimits: CashOwedLimits;
  ipgFeePercent: number;
  emergencyFeeLkr: number;
};

const DEFAULT_PLATFORM_FEE_CONFIG: PlatformFeeConfig = {
  delivery: DEFAULT_DELIVERY_FEE_CONFIG,
  serviceChargePercent: SERVICE_CHARGE_PERCENT,
  rideFeeRate: {type: "fixed", value: DEFAULT_RIDE_COMMISSION_LKR},
  deliveryFeeRate: {type: "fixed", value: DEFAULT_ORDER_RIDER_COMMISSION_LKR},
  cashOwedLimits: {
    brumLkr: DEFAULT_MAX_CASH_OWED_LKR,
    shopLkr: DEFAULT_MAX_CASH_OWED_LKR,
  },
  ipgFeePercent: IPG_FEE_PERCENT,
  emergencyFeeLkr: DEFAULT_EMERGENCY_FEE_LKR,
};

export async function loadPlatformFeeConfig(): Promise<PlatformFeeConfig> {
  try {
    const snap = await getFirestore()
      .collection("platform_config")
      .doc("fees")
      .get();
    if (!snap.exists) {
      return DEFAULT_PLATFORM_FEE_CONFIG;
    }
    const d = snap.data() ?? {};
    const minimumFeeLkr = Number(d.minDeliveryFeeLkr);
    const perKmAfterIncludedLkr = Number(d.pricePerKmLkr);
    const serviceChargePercent = Number(d.serviceChargePercent);
    const ipgFeePercent = Number(d.ipgFeePercent);
    const oldOwedLimit = d.maxRiderCashOwedLkr ?? d.maxRiderCashInHandLkr;
    return {
      delivery: {
        ...DEFAULT_DELIVERY_FEE_CONFIG,
        minimumFeeLkr:
          Number.isFinite(minimumFeeLkr) && minimumFeeLkr > 0
            ? minimumFeeLkr
            : DEFAULT_DELIVERY_FEE_CONFIG.minimumFeeLkr,
        perKmAfterIncludedLkr:
          Number.isFinite(perKmAfterIncludedLkr) && perKmAfterIncludedLkr > 0
            ? perKmAfterIncludedLkr
            : DEFAULT_DELIVERY_FEE_CONFIG.perKmAfterIncludedLkr,
      },
      serviceChargePercent:
        Number.isFinite(serviceChargePercent) &&
        serviceChargePercent >= 0 &&
        serviceChargePercent <= 100
          ? serviceChargePercent
          : SERVICE_CHARGE_PERCENT,
      rideFeeRate: resolveFeeRate({
        type: d.rideCommissionType,
        fixedLkr: readLkrConfig(d.rideCommissionLkr, DEFAULT_RIDE_COMMISSION_LKR),
        percent: d.rideCommissionPercent,
      }),
      deliveryFeeRate: resolveFeeRate({
        type: d.orderRiderCommissionType,
        fixedLkr: readLkrConfig(
          d.orderRiderCommissionLkr,
          DEFAULT_ORDER_RIDER_COMMISSION_LKR,
        ),
        percent: d.orderRiderCommissionPercent,
      }),
      cashOwedLimits: {
        brumLkr: readLkrConfig(
          d.maxRiderBrumOwedLkr ?? oldOwedLimit,
          DEFAULT_MAX_CASH_OWED_LKR,
        ),
        shopLkr: readLkrConfig(
          d.maxRiderShopOwedLkr ?? oldOwedLimit,
          DEFAULT_MAX_CASH_OWED_LKR,
        ),
      },
      ipgFeePercent:
        Number.isFinite(ipgFeePercent) &&
        ipgFeePercent >= 0 &&
        ipgFeePercent <= 100
          ? ipgFeePercent
          : IPG_FEE_PERCENT,
      emergencyFeeLkr: readLkrConfig(
        d.emergencyFeeLkr,
        DEFAULT_EMERGENCY_FEE_LKR,
      ),
    };
  } catch (err) {
    logger.warn("loadPlatformFeeConfig failed, using defaults", err);
    return DEFAULT_PLATFORM_FEE_CONFIG;
  }
}
