import {randomUUID} from "crypto";
import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {onDocumentUpdated} from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";
import {assertAdmin} from "./adminAuth";
import {notifyRider} from "./riderNotify";
import {formatRs} from "./riderMessages";
import {payHereCheckoutHash, payHereConfig} from "./rideFare";

export type RiderPlanKey = "plan_1day" | "plan_7day" | "plan_14day" | "plan_30day";

export type RiderPlanItem = {
  durationDays: number;
  priceLkr: number;
  originalPriceLkr?: number;
  title: string;
};

export type RiderPlanConfig = Record<RiderPlanKey, RiderPlanItem>;

export const DEFAULT_RIDER_PLAN_CONFIG: RiderPlanConfig = {
  plan_1day: {durationDays: 1, priceLkr: 200, title: "1-Day Plan"},
  plan_7day: {durationDays: 7, priceLkr: 800, title: "7-Day Plan"},
  plan_14day: {durationDays: 14, priceLkr: 1400, title: "14-Day Plan"},
  plan_30day: {durationDays: 30, priceLkr: 2500, title: "30-Day Plan"},
};

const PLAN_CACHE_TTL_MS = 60 * 1000;
let planCache: {config: RiderPlanConfig; loadedAt: number} | null = null;

export function parseRiderPlanConfig(
  data: Record<string, unknown> | undefined,
): RiderPlanConfig {
  if (!data) {
    return DEFAULT_RIDER_PLAN_CONFIG;
  }
  const result: Partial<RiderPlanConfig> = {};
  const keys: RiderPlanKey[] = ["plan_1day", "plan_7day", "plan_14day", "plan_30day"];

  for (const k of keys) {
    const raw = data[k] as Record<string, unknown> | undefined;
    const def = DEFAULT_RIDER_PLAN_CONFIG[k];
    if (raw) {
      const priceLkr = Math.floor(Number(raw.priceLkr));
      const rawOrig = raw.originalPriceLkr;
      const originalPriceLkr =
        rawOrig != null && !Number.isNaN(Number(rawOrig)) && Number(rawOrig) > 0
          ? Math.floor(Number(rawOrig))
          : undefined;
      const durationDays = Math.floor(Number(raw.durationDays)) || def.durationDays;
      result[k] = {
        durationDays,
        priceLkr: Number.isFinite(priceLkr) && priceLkr >= 0 ? priceLkr : def.priceLkr,
        ...(originalPriceLkr != null && originalPriceLkr > 0 ? {originalPriceLkr} : {}),
        title: String(raw.title || def.title),
      };
    } else {
      result[k] = def;
    }
  }

  return result as RiderPlanConfig;
}

export async function loadRiderPlanConfig(): Promise<RiderPlanConfig> {
  const now = Date.now();
  if (planCache && now - planCache.loadedAt < PLAN_CACHE_TTL_MS) {
    return planCache.config;
  }
  try {
    const snap = await getFirestore()
      .collection("platform_config")
      .doc("rider_plans")
      .get();
    const config = snap.exists
      ? parseRiderPlanConfig(snap.data() as Record<string, unknown>)
      : DEFAULT_RIDER_PLAN_CONFIG;
    planCache = {config, loadedAt: now};
    return config;
  } catch (err) {
    logger.warn("loadRiderPlanConfig failed, falling back to defaults", err);
    return planCache?.config ?? DEFAULT_RIDER_PLAN_CONFIG;
  }
}

/**
 * Initiates a PayHere checkout for a rider subscription plan.
 */
export const createRiderPlanCheckout = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to purchase a plan.");
    }
    const riderUid = request.auth.uid;
    const planKey = String(request.data?.planKey ?? "").trim() as RiderPlanKey;

    const validKeys: RiderPlanKey[] = [
      "plan_1day",
      "plan_7day",
      "plan_14day",
      "plan_30day",
    ];
    if (!validKeys.includes(planKey)) {
      throw new HttpsError(
        "invalid-argument",
        `Invalid planKey. Must be one of: ${validKeys.join(", ")}`,
      );
    }

    const db = getFirestore();
    const riderSnap = await db.collection("riders").doc(riderUid).get();
    if (!riderSnap.exists) {
      throw new HttpsError("not-found", "Rider profile not found.");
    }
    const riderData = riderSnap.data() || {};
    const riderName = String(
      riderData.fullName || riderData.displayName || "Rider",
    ).trim();
    const riderPhone = String(riderData.phone || "").trim();
    const riderEmail = String(riderData.email || `${riderUid}@riders.mnd.app`).trim();

    const config = await loadRiderPlanConfig();
    const selectedPlan = config[planKey] || DEFAULT_RIDER_PLAN_CONFIG[planKey];
    const priceLkr = selectedPlan.priceLkr;
    const durationDays = selectedPlan.durationDays;

    const purchaseId = `plan_${randomUUID()}`;
    const amount = priceLkr.toFixed(2);
    const currency = "LKR";

    const cfg = payHereConfig();
    const hash = payHereCheckoutHash(
      cfg.merchantId,
      purchaseId,
      amount,
      currency,
      cfg.domainMerchantSecret,
    );

    await db.collection("rider_plan_purchases").doc(purchaseId).set({
      purchaseId,
      riderId: riderUid,
      riderName,
      riderPhone,
      riderEmail,
      planKey,
      planTitle: selectedPlan.title,
      durationDays,
      priceLkr,
      ...(selectedPlan.originalPriceLkr != null ? {originalPriceLkr: selectedPlan.originalPriceLkr} : {}),
      status: "pending",
      paymentProvider: "payhere",
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    const checkoutUrl = cfg.sandbox
      ? "https://sandbox.payhere.lk/pay/checkout"
      : "https://www.payhere.lk/pay/checkout";

    const riderReturnUrl = `${cfg.checkoutPageUrl.replace("/payhere-checkout", "/payhere-return")}?type=rider_plan&id=${encodeURIComponent(purchaseId)}`;

    return {
      purchaseId,
      checkoutUrl,
      checkoutPageUrl: `${cfg.checkoutPageUrl}?type=rider_plan&id=${encodeURIComponent(purchaseId)}`,
      fields: {
        merchant_id: cfg.merchantId,
        return_url: riderReturnUrl,
        cancel_url: cfg.cancelUrl,
        notify_url: cfg.notifyUrl,
        order_id: purchaseId,
        items: `BRUM Rider Subscription - ${selectedPlan.title}`,
        currency,
        amount,
        first_name: riderName.split(" ")[0] || "Rider",
        last_name: riderName.split(" ").slice(1).join(" ") || "BRUM",
        email: riderEmail,
        phone: riderPhone,
        address: "Sri Lanka",
        city: "Sri Lanka",
        country: "Sri Lanka",
        hash,
      },
    };
  },
);

/**
 * Activates rider subscription plan on payment confirmation.
 */
export async function activateRiderPlan(
  purchaseId: string,
  transactionId?: string,
  paidAmountLkr?: number,
): Promise<void> {
  const db = getFirestore();
  const purchaseRef = db.collection("rider_plan_purchases").doc(purchaseId);

  await db.runTransaction(async (tx) => {
    const purchaseSnap = await tx.get(purchaseRef);
    if (!purchaseSnap.exists) {
      throw new HttpsError("not-found", "Plan purchase record not found.");
    }
    const data = purchaseSnap.data()!;
    if (data.status === "paid" && data.paymentTransactionId === transactionId) {
      return; // Already processed
    }

    const expectedLkr = Number(data.priceLkr);
    if (paidAmountLkr != null) {
      const paidCents = Math.round(Number(paidAmountLkr) * 100);
      const expectedCents = Math.round(expectedLkr * 100);
      if (!Number.isFinite(paidCents) || paidCents !== expectedCents) {
        logger.warn("activateRiderPlan amount mismatch", {
          purchaseId,
          paidAmountLkr,
          expectedLkr,
        });
      }
    }

    const riderId = String(data.riderId);
    const durationDays = Number(data.durationDays) || 1;
    const planKey = String(data.planKey);
    const planTitle = String(data.planTitle || `${durationDays}-Day Plan`);

    const activePlanRef = db
      .collection("riders")
      .doc(riderId)
      .collection("active_plan")
      .doc("current");

    const currentPlanSnap = await tx.get(activePlanRef);
    let baseTime = Date.now();
    if (currentPlanSnap.exists) {
      const currentData = currentPlanSnap.data()!;
      const currentExpiry = currentData.expiresAt as Timestamp | undefined;
      if (
        currentData.status === "active" &&
        currentExpiry &&
        currentExpiry.toMillis() > baseTime
      ) {
        // Extend existing active plan duration
        baseTime = currentExpiry.toMillis();
      }
    }

    const newExpiresAt = Timestamp.fromMillis(
      baseTime + durationDays * 24 * 60 * 60 * 1000,
    );

    // 1. Update purchase
    tx.update(purchaseRef, {
      status: "paid",
      paymentTransactionId: transactionId || null,
      paidAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    // 2. Set active plan
    tx.set(
      activePlanRef,
      {
        planKey,
        planTitle,
        durationDays,
        priceLkr: expectedLkr,
        status: "active",
        purchasedAt: FieldValue.serverTimestamp(),
        expiresAt: newExpiresAt,
        lastPurchaseId: purchaseId,
        paymentTransactionId: transactionId || null,
        updatedAt: FieldValue.serverTimestamp(),
      },
      {merge: true},
    );

    // 3. Send notification to rider
    const notifRef = db.collection("notifications").doc();
    tx.set(notifRef, {
      userId: riderId,
      type: "rider_plan",
      title: "Subscription Activated!",
      body: `Your ${planTitle} is now active. You can go online and accept unlimited rides!`,
      read: false,
      createdAt: FieldValue.serverTimestamp(),
    });
  });

  logger.info("Rider plan activated successfully", {purchaseId});
}

/**
 * Grants a one-time 3-day free trial to a rider upon approval.
 */
export async function grantRiderFreeTrial(riderId: string): Promise<boolean> {
  const db = getFirestore();
  const riderRef = db.collection("riders").doc(riderId);
  const activePlanRef = riderRef.collection("active_plan").doc("current");

  return await db.runTransaction(async (tx) => {
    const riderSnap = await tx.get(riderRef);
    if (!riderSnap.exists) {
      return false;
    }
    const rData = riderSnap.data()!;
    const status = String(rData.status ?? "").trim().toLowerCase();
    if (status !== "approved" && status !== "active") {
      return false;
    }
    if (rData.freeTrialClaimed === true) {
      return false; // Trial already claimed once
    }

    const currentPlanSnap = await tx.get(activePlanRef);
    let baseTime = Date.now();
    if (currentPlanSnap.exists) {
      const currentData = currentPlanSnap.data()!;
      const currentExpiry = currentData.expiresAt as Timestamp | undefined;
      if (
        currentData.status === "active" &&
        currentExpiry &&
        currentExpiry.toMillis() > baseTime
      ) {
        baseTime = currentExpiry.toMillis();
      }
    }

    const trialDurationDays = 3;
    const expiresAt = Timestamp.fromMillis(
      baseTime + trialDurationDays * 24 * 60 * 60 * 1000,
    );

    // 1. Mark trial claimed on rider profile
    tx.update(riderRef, {
      freeTrialClaimed: true,
      freeTrialClaimedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    // 2. Provision active plan
    tx.set(
      activePlanRef,
      {
        planKey: "plan_free_trial",
        planTitle: "3-Day Free Trial",
        durationDays: trialDurationDays,
        priceLkr: 0,
        status: "active",
        isFreeTrial: true,
        purchasedAt: FieldValue.serverTimestamp(),
        expiresAt,
        updatedAt: FieldValue.serverTimestamp(),
      },
      {merge: true},
    );

    // 3. Notify rider
    const notifRef = db.collection("notifications").doc();
    tx.set(notifRef, {
      userId: riderId,
      type: "rider_plan",
      title: "3-Day Free Trial Active!",
      body: "Welcome to BRUM! Enjoy 3 days of free unlimited rides and deliveries.",
      read: false,
      createdAt: FieldValue.serverTimestamp(),
    });

    logger.info("Granted 3-day free trial to rider", {riderId});
    return true;
  });
}

/**
 * Callable endpoint to let an approved rider claim their one-time free trial.
 */
export const claimRiderFreeTrial = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to claim free trial.");
    }
    const riderUid = request.auth.uid;
    const success = await grantRiderFreeTrial(riderUid);
    if (!success) {
      const db = getFirestore();
      const riderSnap = await db.collection("riders").doc(riderUid).get();
      if (riderSnap.data()?.freeTrialClaimed === true) {
        throw new HttpsError(
          "already-exists",
          "Free trial has already been claimed for this account.",
        );
      }
      throw new HttpsError(
        "failed-precondition",
        "Your account must be approved by admin before claiming the free trial.",
      );
    }
    return {ok: true, message: "3-day free trial activated successfully!"};
  },
);

/**
 * Firestore trigger: grants free trial automatically when a rider's status becomes approved.
 */
export const onRiderApprovalGrantFreeTrial = onDocumentUpdated(
  {document: "riders/{riderId}", region: "asia-south1"},
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) {
      return;
    }
    const prevStatus = String(before.status ?? "").trim().toLowerCase();
    const nextStatus = String(after.status ?? "").trim().toLowerCase();

    if (
      (nextStatus === "approved" || nextStatus === "active") &&
      prevStatus !== "approved" &&
      prevStatus !== "active"
    ) {
      await grantRiderFreeTrial(event.params.riderId);
    }
  },
);

/**
 * Callable endpoint to verify or refresh the activation status of a rider plan purchase.
 * If in PayHere sandbox mode and requested to complete test, activates the purchase.
 */
export const verifyRiderPlanPurchase = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to verify purchase.");
    }
    const riderUid = request.auth.uid;
    const purchaseId = String(request.data?.purchaseId ?? "").trim();
    if (!purchaseId) {
      throw new HttpsError("invalid-argument", "purchaseId is required.");
    }

    const db = getFirestore();
    const purchaseRef = db.collection("rider_plan_purchases").doc(purchaseId);
    const snap = await purchaseRef.get();
    if (!snap.exists) {
      throw new HttpsError("not-found", "Purchase record not found.");
    }
    const data = snap.data()!;
    if (data.riderId !== riderUid) {
      throw new HttpsError("permission-denied", "You do not own this purchase.");
    }

    const isSandbox = payHereConfig().sandbox;
    const autoActivateSandbox = request.data?.sandboxComplete === true && isSandbox;

    if (data.status === "active") {
      return {status: "active", activated: true, planKey: data.planKey};
    }

    if (autoActivateSandbox) {
      await activateRiderPlan(purchaseId, `sandbox_test_${Date.now()}`, Number(data.priceLkr) || 0);
      return {status: "active", activated: true, planKey: data.planKey, sandbox: true};
    }

    return {status: String(data.status || "pending"), activated: false, planKey: data.planKey};
  },
);

/**
 * Purchases and immediately activates a subscription plan using the rider's in-app wallet balance.
 */
export const buyRiderPlanWithWallet = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to purchase a plan.");
    }
    const riderUid = request.auth.uid;
    const planKey = String(request.data?.planKey ?? "").trim() as RiderPlanKey;

    const validKeys: RiderPlanKey[] = [
      "plan_1day",
      "plan_7day",
      "plan_14day",
      "plan_30day",
    ];
    if (!validKeys.includes(planKey)) {
      throw new HttpsError(
        "invalid-argument",
        `Invalid planKey. Must be one of: ${validKeys.join(", ")}`,
      );
    }

    const db = getFirestore();
    const riderRef = db.collection("riders").doc(riderUid);
    const riderSnap = await riderRef.get();
    if (!riderSnap.exists) {
      throw new HttpsError("not-found", "Rider profile not found.");
    }
    const riderData = riderSnap.data() || {};
    const riderStatus = String(riderData.status ?? "").trim().toLowerCase();
    if (riderStatus !== "approved" && riderStatus !== "active") {
      throw new HttpsError(
        "permission-denied",
        "Your account is not approved to buy plans.",
      );
    }

    const config = await loadRiderPlanConfig();
    const selectedPlan = config[planKey] || DEFAULT_RIDER_PLAN_CONFIG[planKey];
    const priceLkr = selectedPlan.priceLkr;
    const durationDays = selectedPlan.durationDays;
    const riderName = String(riderData.fullName || riderData.displayName || "Rider").trim();
    const riderPhone = String(riderData.phone || "").trim();

    const purchaseId = `plan_wallet_${randomUUID()}`;
    const walletRef = riderRef.collection("wallet").doc("summary");
    const txnRef = riderRef.collection("transactions").doc(`txn_${purchaseId}`);
    const purchaseRef = db.collection("rider_plan_purchases").doc(purchaseId);
    const activePlanRef = riderRef.collection("active_plan").doc("current");

    let newExpiresAtMillis = 0;
    let updatedBalanceLkr = 0;

    await db.runTransaction(async (tx) => {
      const walletSnap = await tx.get(walletRef);
      const w = walletSnap.data() || {};
      const currentBalance = Number(w.balanceLkr ?? 0);

      if (currentBalance < priceLkr) {
        throw new HttpsError(
          "failed-precondition",
          `Insufficient wallet balance. You have Rs. ${Math.floor(currentBalance)}, but this plan costs Rs. ${priceLkr}.`,
        );
      }

      updatedBalanceLkr = currentBalance - priceLkr;

      // 1. Deduct wallet balance
      tx.set(
        walletRef,
        {
          balanceLkr: updatedBalanceLkr,
          updatedAt: FieldValue.serverTimestamp(),
        },
        {merge: true},
      );

      // 2. Add transaction ledger record
      tx.set(txnRef, {
        type: "subscription_payment",
        status: "completed",
        amountLkr: -priceLkr,
        planKey,
        purchaseId,
        title: "Subscription Purchase",
        subtitle: `${selectedPlan.title} (Wallet)`,
        createdAt: FieldValue.serverTimestamp(),
      });

      // 3. Record purchase
      tx.set(purchaseRef, {
        purchaseId,
        riderId: riderUid,
        riderName,
        riderPhone,
        planKey,
        planTitle: selectedPlan.title,
        durationDays,
        priceLkr,
        status: "paid",
        paymentProvider: "wallet",
        paidAt: FieldValue.serverTimestamp(),
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      // 4. Calculate plan expiry
      const currentPlanSnap = await tx.get(activePlanRef);
      let baseTime = Date.now();
      if (currentPlanSnap.exists) {
        const currentData = currentPlanSnap.data()!;
        const currentExpiry = currentData.expiresAt as Timestamp | undefined;
        if (
          currentData.status === "active" &&
          currentExpiry &&
          currentExpiry.toMillis() > baseTime
        ) {
          baseTime = currentExpiry.toMillis();
        }
      }

      newExpiresAtMillis = baseTime + durationDays * 24 * 60 * 60 * 1000;
      const newExpiresAt = Timestamp.fromMillis(newExpiresAtMillis);

      // 5. Activate active_plan
      tx.set(
        activePlanRef,
        {
          planKey,
          planTitle: selectedPlan.title,
          durationDays,
          priceLkr,
          status: "active",
          purchasedAt: FieldValue.serverTimestamp(),
          expiresAt: newExpiresAt,
          lastPurchaseId: purchaseId,
          paymentProvider: "wallet",
          updatedAt: FieldValue.serverTimestamp(),
        },
        {merge: true},
      );
    });

    // Send push + inbox notification
    await notifyRider({
      riderId: riderUid,
      notificationId: `plan_${purchaseId}`,
      type: "rider_plan",
      msg: {
        title: "plan_active.title",
        body: "plan_active_wallet.body",
        vars: {plan: selectedPlan.title},
      },
      amountLkr: priceLkr,
    });

    logger.info("Purchased rider plan via wallet", {
      riderUid,
      planKey,
      priceLkr,
      updatedBalanceLkr,
    });

    return {
      success: true,
      purchaseId,
      planKey,
      priceLkr,
      newBalanceLkr: updatedBalanceLkr,
      expiresAt: new Date(newExpiresAtMillis).toISOString(),
    };
  },
);

/**
 * Submits a bank transfer deposit slip for manual Admin verification and approval.
 */
export const submitRiderPlanBankTransfer = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to submit bank transfer.");
    }
    const riderUid = request.auth.uid;
    const planKey = String(request.data?.planKey ?? "").trim() as RiderPlanKey;
    const slipImageUrl = String(request.data?.slipImageUrl ?? "").trim();
    const reference = String(request.data?.reference ?? "").trim();

    if (!slipImageUrl) {
      throw new HttpsError("invalid-argument", "Bank deposit slip photo is required.");
    }

    const validKeys: RiderPlanKey[] = [
      "plan_1day",
      "plan_7day",
      "plan_14day",
      "plan_30day",
    ];
    if (!validKeys.includes(planKey)) {
      throw new HttpsError(
        "invalid-argument",
        `Invalid planKey. Must be one of: ${validKeys.join(", ")}`,
      );
    }

    const db = getFirestore();
    const riderSnap = await db.collection("riders").doc(riderUid).get();
    if (!riderSnap.exists) {
      throw new HttpsError("not-found", "Rider profile not found.");
    }
    const riderData = riderSnap.data() || {};
    const riderName = String(riderData.fullName || riderData.displayName || "Rider").trim();
    const riderPhone = String(riderData.phone || "").trim();
    const riderEmail = String(riderData.email || `${riderUid}@riders.mnd.app`).trim();

    const config = await loadRiderPlanConfig();
    const selectedPlan = config[planKey] || DEFAULT_RIDER_PLAN_CONFIG[planKey];

    const purchaseId = `plan_bank_${randomUUID()}`;

    await db.collection("rider_plan_purchases").doc(purchaseId).set({
      purchaseId,
      riderId: riderUid,
      riderName,
      riderPhone,
      riderEmail,
      planKey,
      planTitle: selectedPlan.title,
      durationDays: selectedPlan.durationDays,
      priceLkr: selectedPlan.priceLkr,
      status: "pending_approval",
      paymentProvider: "bank_transfer",
      reference: reference || null,
      slipImageUrl,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });

    await notifyRider({
      riderId: riderUid,
      notificationId: `plan_slip_${purchaseId}`,
      type: "rider_plan",
      msg: {
        title: "plan_slip.title",
        body: "plan_slip.body",
        vars: {plan: selectedPlan.title, amount: formatRs(selectedPlan.priceLkr)},
      },
      amountLkr: selectedPlan.priceLkr,
    });

    logger.info("Submitted rider plan bank transfer", {
      riderUid,
      purchaseId,
      planKey,
      priceLkr: selectedPlan.priceLkr,
    });

    return {
      success: true,
      purchaseId,
      status: "pending_approval",
      planTitle: selectedPlan.title,
      priceLkr: selectedPlan.priceLkr,
    };
  },
);

/**
 * Admin action: Approves a pending bank transfer slip and activates the rider's plan.
 */
export const adminApproveRiderPlanPurchase = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Admin authentication required.");
    }
    await assertAdmin(request.auth.uid);

    const purchaseId = String(request.data?.purchaseId ?? "").trim();
    if (!purchaseId) {
      throw new HttpsError("invalid-argument", "purchaseId is required.");
    }

    const db = getFirestore();
    const purchaseRef = db.collection("rider_plan_purchases").doc(purchaseId);
    const snap = await purchaseRef.get();
    if (!snap.exists) {
      throw new HttpsError("not-found", "Purchase record not found.");
    }
    const data = snap.data()!;
    const status = String(data.status ?? "").trim().toLowerCase();
    if (status === "paid") {
      return {success: true, purchaseId, alreadyApproved: true};
    }
    if (status !== "pending_approval" && status !== "pending") {
      throw new HttpsError(
        "failed-precondition",
        `Cannot approve purchase with status "${status}".`,
      );
    }

    // Activate the plan using existing transaction engine
    await activateRiderPlan(purchaseId, "bank_transfer_approved", Number(data.priceLkr) || 0);

    // Send push notification to rider
    await notifyRider({
      riderId: data.riderId,
      notificationId: `plan_approved_${purchaseId}`,
      type: "rider_plan",
      msg: {
        title: "plan_approved.title",
        body: "plan_approved.body",
        vars: {plan: String(data.planTitle ?? "")},
      },
      amountLkr: Number(data.priceLkr) || 0,
    });

    logger.info("Admin approved rider plan bank transfer", {
      adminUid: request.auth.uid,
      purchaseId,
      riderId: data.riderId,
    });

    return {success: true, purchaseId, status: "paid"};
  },
);

/**
 * Admin action: Rejects a pending bank transfer slip.
 */
export const adminRejectRiderPlanPurchase = onCall(
  {region: "asia-south1"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Admin authentication required.");
    }
    await assertAdmin(request.auth.uid);

    const purchaseId = String(request.data?.purchaseId ?? "").trim();
    const reason = String(request.data?.reason ?? "").trim();
    if (!purchaseId) {
      throw new HttpsError("invalid-argument", "purchaseId is required.");
    }

    const db = getFirestore();
    const purchaseRef = db.collection("rider_plan_purchases").doc(purchaseId);
    const snap = await purchaseRef.get();
    if (!snap.exists) {
      throw new HttpsError("not-found", "Purchase record not found.");
    }
    const data = snap.data()!;
    const status = String(data.status ?? "").trim().toLowerCase();
    if (status === "rejected") {
      return {success: true, purchaseId, alreadyRejected: true};
    }
    if (status === "paid") {
      throw new HttpsError("failed-precondition", "Cannot reject an already paid purchase.");
    }

    await purchaseRef.update({
      status: "rejected",
      rejectionReason: reason || "Bank transfer slip could not be verified.",
      rejectedAt: FieldValue.serverTimestamp(),
      rejectedBy: request.auth.uid,
      updatedAt: FieldValue.serverTimestamp(),
    });

    // Notify rider
    await notifyRider({
      riderId: data.riderId,
      notificationId: `plan_rejected_${purchaseId}`,
      type: "rider_plan",
      msg: {
        title: "plan_rejected.title",
        body: reason ? "plan_rejected.body_reason" : "plan_rejected.body",
        vars: {plan: String(data.planTitle ?? ""), reason: String(reason ?? "")},
      },
    });

    logger.info("Admin rejected rider plan bank transfer", {
      adminUid: request.auth.uid,
      purchaseId,
      riderId: data.riderId,
      reason,
    });

    return {success: true, purchaseId, status: "rejected"};
  },
);
