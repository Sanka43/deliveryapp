/**
 * BRUM web admin — Firestore CRUD aligned with mnd_customer:
 * collections: orders, trips, customers, vendors, products, banners, coupons, offers, shop_categories, shop_types, grocery_aisles, riders, store_ratings, ride_fare_config (see firebase_collections.dart).
 * Auth: Firebase Email/Password; Firestore customers/{uid}.role must be "admin".
 */
(function () {
  const COL = {
    customers: "customers",
    riders: "riders",
    riderLocations: "rider_locations",
    vendors: "vendors",
    products: "products",
    banners: "banners",
    coupons: "coupons",
    offers: "offers",
    shopCategories: "shop_categories",
    shopTypes: "shop_types",
    groceryAisles: "grocery_aisles",
    orders: "orders",
    trips: "trips",
    jobs: "jobs",
    jobApplications: "job_applications",
    jobReports: "job_reports",
    platformConfig: "platform_config",
    platformFeesDoc: "fees",
    riderPlansDoc: "rider_plans",
    riderPlanPurchases: "rider_plan_purchases",
    rideFareConfig: "ride_fare_config",
    riderCashLedger: "cash_ledger",
    riderCashSettlements: "cash_settlements",
    riderWithdrawals: "withdrawals",
    vendorPayouts: "payouts",
    storeRatings: "store_ratings",
    supportThreads: "support_threads",
    vendorSupportThreads: "vendor_support_threads",
  };

  const ACTIVE_DELIVERY_STATUSES = ["out_for_delivery", "picked_up", "on_the_way"];
  // "searching" included so a ride request with no driver ever claiming it
  // is visible to admin instead of sitting invisible forever.
  const ACTIVE_TRIP_STATUSES = ["searching", "accepted", "arrived", "in_progress"];
  const STALE_LOCATION_MS = 3 * 60 * 1000;
  /** Same Maps key as mnd_customer EnvConfig.googleMapsApiKey default. */
  const GOOGLE_MAPS_JS_KEY = "AIzaSyB3kvkvDZ7QRu_MJnpuWKt2Bgr_qtXN5FI";

  const PLATFORM_FEES_DEFAULTS = {
    serviceChargePercent: 5,
    // What a pay-per-ride rider owes BRUM per completed ride: a flat amount
    // or a percentage of the fare. Riders on an active plan owe nothing.
    // Mirrors functions/src/riderFeeLogic.ts.
    rideCommissionType: "fixed",
    rideCommissionLkr: 0,
    rideCommissionPercent: 0,
    // Same for deliveries; the percentage is of the delivery fee.
    orderRiderCommissionType: "fixed",
    orderRiderCommissionLkr: 0,
    orderRiderCommissionPercent: 0,
    // What a rider may owe before new jobs stop: BRUM fees, and shop money
    // from COD orders. 0 = no limit. Mirrors DEFAULT_MAX_CASH_OWED_LKR in
    // functions/src/riderCashLogic.ts.
    maxRiderBrumOwedLkr: 7000,
    maxRiderShopOwedLkr: 7000,
    minDeliveryFeeLkr: 120,
    pricePerKmLkr: 42,
    shopMonthlyCommissionPercent: 1,
    // Payment-gateway processing fee, added to the order total only when
    // paying online via PayHere. Mirrors IPG_FEE_PERCENT in
    // functions/src/ipgFee.ts.
    ipgFeePercent: 3.3,
    // Flat surcharge added to a delivery order marked "Emergency" at
    // checkout. Mirrors DEFAULT_EMERGENCY_FEE_LKR in
    // functions/src/platformConfig.ts.
    emergencyFeeLkr: 200,
  };

  /** platform_config/fees document -> cache.platformFees. */
  function parsePlatformFees(d) {
    const D = PLATFORM_FEES_DEFAULTS;
    const num = (v, fallback) => (v == null || !Number.isFinite(Number(v)) ? fallback : Number(v));
    const type = (v) => (v === "percent" ? "percent" : "fixed");
    // Older configs have one limit for everything; the server falls back to it too.
    const oldLimit = num(d.maxRiderCashOwedLkr, num(d.maxRiderCashInHandLkr, D.maxRiderBrumOwedLkr));
    return {
      serviceChargePercent: num(d.serviceChargePercent, D.serviceChargePercent),
      rideCommissionType: type(d.rideCommissionType),
      rideCommissionLkr: num(d.rideCommissionLkr, 0),
      rideCommissionPercent: num(d.rideCommissionPercent, 0),
      orderRiderCommissionType: type(d.orderRiderCommissionType),
      orderRiderCommissionLkr: num(d.orderRiderCommissionLkr, 0),
      orderRiderCommissionPercent: num(d.orderRiderCommissionPercent, 0),
      maxRiderBrumOwedLkr: num(d.maxRiderBrumOwedLkr, oldLimit),
      maxRiderShopOwedLkr: num(d.maxRiderShopOwedLkr, oldLimit),
      minDeliveryFeeLkr: Number(d.minDeliveryFeeLkr) || D.minDeliveryFeeLkr,
      pricePerKmLkr: Number(d.pricePerKmLkr) || D.pricePerKmLkr,
      shopMonthlyCommissionPercent: num(d.shopMonthlyCommissionPercent, D.shopMonthlyCommissionPercent),
      ipgFeePercent: num(d.ipgFeePercent, D.ipgFeePercent),
      emergencyFeeLkr: num(d.emergencyFeeLkr, D.emergencyFeeLkr),
    };
  }

  /** "Shops LKR x · BRUM LKR y", or "" until the server has stored the split. */
  function riderOwedSplitText(r) {
    const owed = Number(r.cashOwedToAdminLkr) || 0;
    if (owed <= 0 || r.cashOwedShopLkr == null) return "";
    const shop = Math.min(owed, Number(r.cashOwedShopLkr) || 0);
    return `BRUM ${fmtMoney(owed - shop)} · Shops ${fmtMoney(shop)}`;
  }

  const DEFAULT_RIDE_FARES = {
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

  const DEFAULT_RIDER_PLAN_PRICES = {
    plan_1day: { durationDays: 1, priceLkr: 200, originalPriceLkr: null, title: "1-Day Plan" },
    plan_7day: { durationDays: 7, priceLkr: 800, originalPriceLkr: null, title: "7-Day Plan" },
    plan_14day: { durationDays: 14, priceLkr: 1400, originalPriceLkr: null, title: "14-Day Plan" },
    plan_30day: { durationDays: 30, priceLkr: 2500, originalPriceLkr: null, title: "30-Day Plan" },
  };

  const RIDE_FARE_VEHICLES = [
    {
      id: "bike",
      label: "Bike",
      capacity: 1,
      blurb: "Fast solo trips",
      icon: `<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="6.5" cy="16.5" r="3.25"/><circle cx="17.5" cy="16.5" r="3.25"/><path d="M6.5 16.5 10 8h3.5l2.5 5.5M10 8l-2 5.5h5"/></svg>`,
    },
    {
      id: "wheel",
      label: "Wheel",
      capacity: 3,
      blurb: "Tuk / three-wheeler",
      icon: `<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="7" cy="17" r="2.75"/><circle cx="17" cy="17" r="2.75"/><path d="M4.5 17H3l1.2-6.5A2 2 0 0 1 6.16 9H11l1.5 4h4.2a2 2 0 0 1 1.9 1.37L19.5 17H17M11 9V6.5A1.5 1.5 0 0 1 12.5 5H15"/></svg>`,
    },
    {
      id: "car",
      label: "Car",
      capacity: 4,
      blurb: "Comfort rides",
      icon: `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 16.5V14l1.5-5A2 2 0 0 1 7.4 7.5h9.2A2 2 0 0 1 18.5 9l1.5 5v2.5"/><path d="M4 14h16"/><circle cx="7.5" cy="17" r="1.75"/><circle cx="16.5" cy="17" r="1.75"/></svg>`,
    },
  ];

  const JOB_CATEGORIES = [
    "Part Time",
    "Full Time",
    "Remote",
    "Weekend",
    "Internship",
    "Event Jobs",
    "Delivery",
    "Freelance",
  ];

  const JOB_TYPES = [
    "Part Time",
    "Full Time",
    "Temporary",
    "Weekend",
    "Freelance",
    "Remote",
    "Internship",
    "Event Staff",
  ];

  /** One-shot reads; avoids stale cache sync over the Listen channel. */
  const FS_GET_SERVER = { source: "server" };

  // "delivered" is deliberately not selectable here — only the rider app's
  // own "Confirm delivered" flow (completeDeliveryOrder) computes the real
  // productCashLkr / amountDueFromCustomer / deliveryFee for the order.
  // Setting status straight to "delivered" from this form bypasses that
  // calculation entirely, leaving those fields at 0 and undercharging the
  // rider for cash they actually owe. An order that's genuinely already
  // delivered still shows "Delivered" here (resolveOrderStatusOptions keeps
  // the current status visible) — this only blocks *setting* it that way.
  const ORDER_STATUSES_DELIVERY = [
    "placed",
    "confirmed",
    "preparing",
    "ready",
    "out_for_delivery",
    "on_the_way",
    "cancelled",
  ];

  const ORDER_STATUSES_SELF_PICKUP = [
    "placed",
    "confirmed",
    "preparing",
    "ready",
    "completed",
    "cancelled",
  ];

  /** @deprecated use orderStatusesFor() */
  const ORDER_STATUSES = ORDER_STATUSES_DELIVERY;

  let db = null;
  let auth = null;
  let functionsClient = null;
  let currentView = "dashboard";
  let cache = {
    orders: [],
    trips: [],
    vendors: [],
    products: [],
    banners: [],
    coupons: [],
    offers: [],
    shopCategories: [],
    shopTypes: [],
    groceryAisles: [],
    riders: [],
    customers: [],
    jobs: [],
    jobApplications: [],
    jobReports: [],
    platformFees: { ...PLATFORM_FEES_DEFAULTS },
    riderPlans: null,
    riderPlanPurchases: [],
    riderPlanPurchasesHistory: [],
    monthlyInvoices: [],
    ratings: [],
    rideFares: null,
    ongoingJobs: [],
    cashSettlements: [],
    cashSettlementsHistory: [],
    cashRiders: [],
    withdrawals: [],
    vendorPayouts: [],
    productCashSettledToShop: [],
    refundRequests: [],
    supportThreads: [],
    vendorSupportThreads: [],
    couponsExpiringSoon: [],
    productCash: {
      owed: [],
      remittance_requested: [],
      remitted_to_admin: [],
      settled_to_shop: [],
    },
  };

  let ongoingUnsubs = [];
  let riderSubscriptionsUnsubs = [];
  let riderSubscriptionsErrors = {};
  let riderTrackUnsub = null;
  let riderTrackMap = null;
  let riderTrackRiderMarker = null;
  let riderTrackPickupMarker = null;
  let riderTrackDropoffMarker = null;
  let googleMapsLoadPromise = null;
  let dashboardUnsubs = [];
  let dashboardRerenderTimer = null;
  let riderCashUnsubs = [];
  let withdrawalsUnsubs = [];
  let vendorPayoutsUnsubs = [];
  let productCashUnsubs = [];
  let refundRequestsUnsubs = [];

  const elAuthGate = document.getElementById("auth-gate");
  const elLogout = document.getElementById("btn-logout");
  const elPageTitle = document.getElementById("page-title");
  const elViews = document.querySelectorAll("[data-view]");
  const elNav = document.querySelectorAll(".nav-btn");
  const elTopEmail = document.getElementById("topbar-email");

  const modalBackdrop = document.getElementById("modal-backdrop");
  const modalTitle = document.getElementById("modal-title");
  const modalBody = document.getElementById("modal-body");
  const modalCancel = document.getElementById("modal-cancel");
  const modalSave = document.getElementById("modal-save");

  let modalMode = null;
  let modalEditId = null;
  const productImageUrlCache = new Map();
  const productImageBlobUrls = [];

  const ui = () => window.MndUI || {};

  function toast(msg, type) {
    const t = ui().showToast;
    if (t) t(msg, type);
  }

  /** Human-readable message from a Firebase callable error (never empty). */
  function callableErrorMessage(err) {
    const code = String((err && err.code) || "").replace(/^functions\//, "");
    const msg = String((err && err.message) || "").trim();
    if (code === "permission-denied") return msg || "You are not allowed to do this.";
    if (code === "unauthenticated") return "Session expired - sign in again.";
    if (code === "unavailable" || code === "deadline-exceeded") return "Network problem - nothing was saved. Try again.";
    if (code === "internal" || !msg || msg.toLowerCase() === "internal") return "Server error - nothing was saved. Try again.";
    return msg;
  }

  async function callAdmin(name, data) {
    if (!functionsClient) throw new Error("Cloud Functions are not available. Reload the page.");
    try {
      const res = await functionsClient.httpsCallable(name)(data);
      return res.data;
    } catch (err) {
      const e = new Error(callableErrorMessage(err));
      e.code = err && err.code;
      throw e;
    }
  }
  window.callAdmin = callAdmin;
  window.callableErrorMessage = callableErrorMessage;

  function initFirebase() {
    const boot = window.MndFirebase.initFirebase();
    auth = boot.auth;
    db = boot.db;
    functionsClient = boot.functions || window.MndFirebase.functions;
  }

  function assertAdmin(uid) {
    return window.MndFirebase.assertAdmin(uid);
  }

  function hideAuthGate() {
    if (elAuthGate) {
      elAuthGate.classList.add("hidden");
    }
  }

  function redirectToLogin(message) {
    window.MndAuthRoutes.goLogin(message);
  }

  function escapeHtml(s) {
    if (window.MndDom) return window.MndDom.esc(s);
    if (s == null) return "";
    return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/'/g, "&#39;");
  }

  function safeUrl(u) {
    if (window.MndDom && window.MndDom.safeUrl) return window.MndDom.safeUrl(u);
    const t = u == null ? "" : String(u).trim();
    return /^(https:\/\/|blob:)/i.test(t) ? t : "";
  }

  function fmtMoney(n) {
    const v = Number(n) || 0;
    return `LKR ${v.toLocaleString()}`;
  }

  function fmtTs(val) {
    if (!val) return "—";
    try {
      if (typeof val.toDate === "function") return val.toDate().toLocaleString();
      if (val.seconds != null) return new Date(val.seconds * 1000).toLocaleString();
    } catch (_) {}
    return "—";
  }

  function badgeClass(status) {
    const s = String(status || "").toLowerCase();
    if (s === "placed" || s === "confirmed") return "badge-preparing";
    if (s === "preparing" || s === "ready") return "badge-preparing";
    if (
      s === "out_for_delivery" ||
      s === "on_the_way" ||
      s === "picked_up" ||
      s === "accepted" ||
      s === "arrived" ||
      s === "in_progress"
    ) {
      return "badge-out";
    }
    if (s === "delivered" || s === "completed") return "badge-delivered";
    if (s === "cancelled") return "badge-cancelled";
    return "badge-pending";
  }

  function statusLabel(s) {
    const k = String(s || "").toLowerCase();
    const map = {
      placed: "Placed",
      confirmed: "Confirmed",
      preparing: "Preparing",
      ready: "Ready",
      out_for_delivery: "Out for delivery",
      picked_up: "Picked up",
      on_the_way: "On the way",
      delivered: "Delivered",
      completed: "Collected",
      cancelled: "Cancelled",
      searching: "Searching",
      accepted: "Accepted",
      arrived: "Arrived",
      in_progress: "In progress",
      paid: "Paid",
      pending: "Pending",
      refunded: "Refunded",
      failed: "Failed",
    };
    return map[k] || s || "—";
  }

  function orderMissedByShop(o) {
    if (!o) return false;
    return (
      String(o.cancellationReason || "").trim() === "vendor_no_response" ||
      o.adminEscalated === true
    );
  }

  function missedByShopBadge(o) {
    if (!orderMissedByShop(o)) return "";
    return ` <span class="badge badge-cancelled">Missed by shop</span>`;
  }

  function fmtDateTime(val) {
    if (!val) return "—";
    try {
      let d = null;
      if (typeof val.toDate === "function") d = val.toDate();
      else if (val.seconds != null) d = new Date(val.seconds * 1000);
      else if (typeof val === "string" && val.trim()) d = new Date(val);
      else if (val instanceof Date) d = val;
      if (d && !Number.isNaN(d.getTime())) return d.toLocaleString();
    } catch (_) {}
    return "—";
  }

  function tsMillis(val) {
    if (!val) return 0;
    try {
      if (typeof val.toDate === "function") return val.toDate().getTime();
      if (val.seconds != null) return Number(val.seconds) * 1000;
      if (typeof val === "number") return val;
      if (typeof val === "string" && val.trim()) {
        const t = Date.parse(val);
        return Number.isNaN(t) ? 0 : t;
      }
    } catch (_) {}
    return 0;
  }

  function isSelfPickupOrder(o) {
    const mode = String(o?.fulfillmentMode || "")
      .trim()
      .toLowerCase()
      .replace(/_/g, "");
    return mode === "selfpickup";
  }

  function orderStatusesFor(o) {
    return isSelfPickupOrder(o) ? ORDER_STATUSES_SELF_PICKUP : ORDER_STATUSES_DELIVERY;
  }

  /** Keeps the current status visible even if it no longer fits the fulfillment mode. */
  function resolveOrderStatusOptions(o) {
    const base = orderStatusesFor(o);
    const current = String(o?.status || "").toLowerCase();
    if (current && !base.includes(current)) {
      const withoutCancelled = base.filter((s) => s !== "cancelled");
      return [...withoutCancelled, current, "cancelled"];
    }
    return base;
  }

  function orderAddrLine(data) {
    const a = data.deliveryAddress;
    if (!a || typeof a !== "object") return "—";
    const p = [a.line1, a.line2, a.city].filter(Boolean).join(", ");
    return p || "—";
  }

  /** Firestore GeoPoint or plain lat/lng on vendor / rider docs. */
  function readLatLng(obj) {
    if (!obj || typeof obj !== "object") return null;
    const loc = obj.location;
    if (loc != null && typeof loc === "object") {
      const la = Number(loc.latitude);
      const ln = Number(loc.longitude);
      if (Number.isFinite(la) && Number.isFinite(ln)) return { lat: la, lng: ln };
    }
    const la1 = Number(obj.latitude);
    const ln1 = Number(obj.longitude);
    if (Number.isFinite(la1) && Number.isFinite(ln1)) return { lat: la1, lng: ln1 };
    const la2 = Number(obj.currentLatitude ?? obj.lat);
    const ln2 = Number(obj.currentLongitude ?? obj.lng);
    if (Number.isFinite(la2) && Number.isFinite(ln2)) return { lat: la2, lng: ln2 };
    return null;
  }

  function haversineKm(lat1, lng1, lat2, lng2) {
    const R = 6371;
    const toRad = (d) => (d * Math.PI) / 180;
    const dLat = toRad(lat2 - lat1);
    const dLng = toRad(lng2 - lng1);
    const a =
      Math.sin(dLat / 2) ** 2 +
      Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return R * c;
  }

  function riderRegistrationStatus(r) {
    return String(r.status || "pending").trim().toLowerCase();
  }

  function riderIsApproved(r) {
    const s = riderRegistrationStatus(r);
    return s === "approved" || s === "active";
  }

  function riderStatusBadge(statusRaw) {
    const s = String(statusRaw || "pending").toLowerCase();
    if (s === "approved" || s === "active") {
      return `<span class="badge badge-delivered">Approved</span>`;
    }
    if (s === "rejected") {
      return `<span class="badge badge-cancelled">Rejected</span>`;
    }
    return `<span class="badge badge-pending">Pending</span>`;
  }

  const RIDER_VEHICLE_TYPE_LABELS = {
    bike: "Bike",
    three_wheeler: "Three Wheeler",
    car: "Car",
    van: "Car",
  };

  const RIDER_LANGUAGE_LABELS = {
    en: "English",
    si: "සිංහල",
    ta: "தமிழ்",
  };

  const RIDER_VEHICLE_PHOTO_LABELS = {
    front: "Front",
    back: "Back",
    left: "Left",
    right: "Right",
    interior: "Interior",
  };

  function riderVehicleTypeLabel(raw) {
    const v = String(raw || "").trim().toLowerCase();
    return RIDER_VEHICLE_TYPE_LABELS[v] || raw || "—";
  }

  function riderLanguageLabel(code) {
    const key = String(code || "").trim().toLowerCase();
    return RIDER_LANGUAGE_LABELS[key] || code || "—";
  }

  function riderNestedObject(r, key) {
    const val = r?.[key];
    return val && typeof val === "object" ? val : {};
  }

  function riderLicense(r) {
    const nested = riderNestedObject(r, "license");
    return {
      number: nested.number,
      expiry: nested.expiry || r?.licenseExpiresAt,
      frontUrl: nested.frontUrl || r?.licensePhotoUrl,
      backUrl: nested.backUrl || r?.licensePhotoBackUrl,
    };
  }

  function riderInsurance(r) {
    const nested = riderNestedObject(r, "insurance");
    return {
      expiry: nested.expiry || r?.insuranceExpiresAt,
      photoUrl: nested.photoUrl || r?.insurancePhotoUrl,
    };
  }

  function riderRevenueLicence(r) {
    const nested = riderNestedObject(r, "revenueLicence");
    return {
      expiry: nested.expiry || r?.revenueLicenseExpiresAt,
      photoUrl: nested.photoUrl || r?.revenueLicensePhotoUrl,
    };
  }

  function riderOwnership(r) {
    return riderNestedObject(r, "ownership");
  }

  function riderVehicleInfo(r) {
    return riderNestedObject(r, "vehicle");
  }

  function fmtDate(val) {
    if (!val) return "—";
    try {
      if (typeof val.toDate === "function") return val.toDate().toLocaleDateString();
      if (val.seconds != null) return new Date(val.seconds * 1000).toLocaleDateString();
      if (typeof val === "string" && val.trim()) {
        const d = new Date(val);
        if (!Number.isNaN(d.getTime())) return d.toLocaleDateString();
      }
    } catch (_) {}
    return "—";
  }

  function riderVehicleLabel(r) {
    const type = riderVehicleTypeLabel(r.vehicleType || (typeof r.vehicle === "string" ? r.vehicle : ""));
    const num = r.vehicleNumber || "";
    const vehicle = riderVehicleInfo(r);
    const details = [vehicle.brand, vehicle.model].filter(Boolean).join(" ").trim();
    if (type && num) {
      return details ? `${type} · ${details} · ${num}` : `${type} · ${num}`;
    }
    return type || num || details || "—";
  }

  function riderAvatarHtml(r, className = "") {
    const url = compactText(r?.profilePhotoUrl);
    const classes = `rider-avatar ${className}`.trim();
    if (url) {
      return `<img class="${escapeHtml(classes)}" src="${escapeHtml(safeUrl(url))}" alt="" loading="lazy" />`;
    }
    const name = riderDisplayName(r);
    const initials = name
      .split(/\s+/)
      .filter(Boolean)
      .map((part) => part[0])
      .join("")
      .slice(0, 2)
      .toUpperCase();
    return `<div class="${escapeHtml(classes)} rider-avatar--fallback">${escapeHtml(initials || "?")}</div>`;
  }

  function riderDocLink(url, label) {
    if (!url) return "—";
    return `<a class="rider-doc-link" href="${escapeHtml(safeUrl(url))}" target="_blank" rel="noopener">${escapeHtml(label)}</a>`;
  }

  function riderPhotoThumb(url, label) {
    if (!url) return "";
    return `<a class="rider-photo-thumb" href="${escapeHtml(safeUrl(url))}" target="_blank" rel="noopener" title="${escapeHtml(label)}">
      <img src="${escapeHtml(safeUrl(url))}" alt="${escapeHtml(label)}" loading="lazy" />
      <span>${escapeHtml(label)}</span>
    </a>`;
  }

  function riderIdentityDocsHtml(r) {
    const license = riderLicense(r);
    const items = [
      riderPhotoThumb(r.profilePhotoUrl, "Profile"),
      riderPhotoThumb(r.nicPhotoUrl, "NIC"),
      riderPhotoThumb(license.frontUrl, "License (front)"),
      riderPhotoThumb(license.backUrl, "License (back)"),
      riderPhotoThumb(riderInsurance(r).photoUrl, "Insurance"),
      riderPhotoThumb(riderRevenueLicence(r).photoUrl, "Revenue licence"),
    ].filter(Boolean);
    if (!items.length) {
      return `<div class="rider-profile-empty">No document photos uploaded.</div>`;
    }
    return `<div class="rider-photo-grid">${items.join("")}</div>`;
  }

  function riderVehiclePhotosHtml(r) {
    const photos = riderNestedObject(r, "vehiclePhotos");
    const items = ["front", "back", "left", "right", "interior"]
      .filter((side) => photos[side])
      .map((side) => riderPhotoThumb(photos[side], RIDER_VEHICLE_PHOTO_LABELS[side] || side));
    if (!items.length) {
      return `<div class="rider-profile-empty">No vehicle photos uploaded.</div>`;
    }
    return `<div class="rider-photo-grid">${items.join("")}</div>`;
  }

  function riderServicesHtml(r) {
    const tags = [];
    if (r.acceptsDelivery !== false) {
      tags.push('<span class="badge badge-delivered">Delivery</span>');
    }
    if (r.acceptsPassengerRides !== false) {
      tags.push('<span class="badge badge-preparing">Passenger rides</span>');
    }
    return tags.length ? tags.join(" ") : '<span class="muted">—</span>';
  }

  function bindRiderRowOpen(tbody) {
    tbody.querySelectorAll("[data-view-rider]").forEach((row) => {
      const open = () => openRiderDetailView(row.getAttribute("data-view-rider"));
      row.addEventListener("click", (e) => {
        if (e.target.closest("button, a, input, select, textarea")) return;
        open();
      });
      row.addEventListener("keydown", (e) => {
        if (e.key !== "Enter" && e.key !== " ") return;
        if (e.target.closest("button, a, input, select, textarea")) return;
        e.preventDefault();
        open();
      });
    });
  }

  function vendorApprovalStatus(v) {
    return String(v.approvalStatus || "pending").trim().toLowerCase();
  }

  function vendorIsPending(v) {
    const s = vendorApprovalStatus(v);
    return s !== "approved" && s !== "rejected";
  }

  function countPendingVendors() {
    return cache.vendors.filter((v) => vendorIsPending(v)).length;
  }

  function countPendingJobs() {
    return cache.jobs.filter((j) => String(j.status || "").toLowerCase() === "pending").length;
  }

  function countPendingRiders() {
    return cache.riders.filter((r) => riderRegistrationStatus(r) === "pending").length;
  }

  function updatePendingRiderNavBadge() {
    const n = countPendingRiders();
    const navBadge = document.getElementById("nav-pending-riders");
    if (navBadge) {
      if (n > 0) {
        navBadge.textContent = String(n);
        navBadge.hidden = false;
      } else {
        navBadge.hidden = true;
      }
    }
    const stat = document.getElementById("stat-riders-pending");
    if (stat) {
      stat.textContent = String(n);
    }
  }

  function updatePendingShopNavBadge() {
    const n = countPendingVendors();
    const navBadge = document.getElementById("nav-pending-shops");
    if (navBadge) {
      if (n > 0) {
        navBadge.textContent = String(n);
        navBadge.hidden = false;
      } else {
        navBadge.hidden = true;
      }
    }
    const stat = document.getElementById("stat-shops-pending");
    if (stat) stat.textContent = String(n);
  }

  function updatePendingJobNavBadge() {
    const n = countPendingJobs();
    const navBadge = document.getElementById("nav-pending-jobs");
    if (navBadge) {
      if (n > 0) {
        navBadge.textContent = String(n);
        navBadge.hidden = false;
      } else {
        navBadge.hidden = true;
      }
    }
    const stat = document.getElementById("stat-jobs-pending");
    if (stat) stat.textContent = String(n);
  }

  function updatePendingApprovalsNavBadge() {
    const n = countPendingVendors() + countPendingJobs() + countPendingRiders();
    const navBadge = document.getElementById("nav-pending-approvals");
    if (navBadge) {
      if (n > 0) {
        navBadge.textContent = String(n);
        navBadge.hidden = false;
      } else {
        navBadge.hidden = true;
      }
    }
  }

  function updateAllApprovalBadges() {
    updatePendingRiderNavBadge();
    updatePendingShopNavBadge();
    updatePendingJobNavBadge();
    updatePendingApprovalsNavBadge();
  }

  function riderIsOnline(r) {
    if (!riderIsApproved(r)) {
      return false;
    }
    if (r.online === true) {
      return true;
    }
    const s = riderRegistrationStatus(r);
    return s === "online";
  }

  function riderDisplayName(r) {
    const firstLast = [r.firstName, r.lastName].filter(Boolean).join(" ").trim();
    return r.fullName || firstLast || r.displayName || r.name || r.id || "—";
  }

  function compactText(...values) {
    for (const value of values) {
      const text = String(value || "").trim();
      if (text) return text;
    }
    return "";
  }

  function customerById(customerId) {
    const id = String(customerId || "").trim();
    if (!id) return null;
    return cache.customers.find((x) => x.id === id || x.uid === id) || null;
  }

  function customerDisplayName(orderOrCustomer) {
    const source =
      orderOrCustomer && (orderOrCustomer.customerId || orderOrCustomer.uid)
        ? customerById(orderOrCustomer.customerId || orderOrCustomer.uid) || orderOrCustomer
        : orderOrCustomer;
    const firstLast = [source?.firstName, source?.lastName].filter(Boolean).join(" ").trim();
    return compactText(
      source?.customerName,
      source?.displayName,
      source?.fullName,
      firstLast,
      source?.name,
      source?.phoneNumber,
      source?.phone,
      "Unknown customer"
    );
  }

  function customerRole(u) {
    return String(u?.role || "customer").trim().toLowerCase() || "customer";
  }

  function customerRoleBadge(roleRaw) {
    const role = customerRole({ role: roleRaw });
    if (role === "admin") return `<span class="badge badge-preparing">Admin</span>`;
    if (role === "vendor") return `<span class="badge badge-out">Vendor</span>`;
    return `<span class="badge badge-delivered">Customer</span>`;
  }

  function customerInitials(u) {
    const name = customerDisplayName(u);
    const parts = name
      .split(/\s+/)
      .map((p) => p.trim())
      .filter(Boolean);
    if (parts.length >= 2) return `${parts[0][0]}${parts[1][0]}`.toUpperCase();
    if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
    return "CU";
  }

  function customerPhone(u) {
    return compactText(u?.phoneNumber, u?.phone, u?.mobile);
  }

  function customerEmail(u) {
    return compactText(u?.email);
  }

  function customerOrderCount(uid) {
    const id = String(uid || "").trim();
    if (!id) return 0;
    return cache.orders.filter((o) => String(o.customerId || "").trim() === id).length;
  }

  function customerAvatarHtml(u, className = "") {
    const url = compactText(u?.photoUrl, u?.photoURL, u?.avatarUrl, u?.imageUrl);
    const classes = `customer-avatar ${className}`.trim();
    if (url) {
      return `<img class="${escapeHtml(classes)}" src="${escapeHtml(safeUrl(url))}" alt="" loading="lazy" />`;
    }
    return `<div class="${escapeHtml(classes)}">${escapeHtml(customerInitials(u))}</div>`;
  }

  function vendorByOrder(order) {
    const id = compactText(order?.vendorId, order?.vendorStoreId, order?.storeId);
    if (!id) return null;
    return cache.vendors.find((x) => x.id === id || x.vendorStoreId === id) || null;
  }

  function shopDisplayName(order) {
    const vendor = vendorByOrder(order);
    return compactText(order?.storeName, vendor?.name, vendor?.storeName, vendor?.displayName, "Unknown shop");
  }

  function orderDisplayNumber(order) {
    return compactText(order?.trackingNumber, "Order");
  }

  function orderItemRows(order) {
    const items = Array.isArray(order?.items) ? order.items : [];
    if (!items.length) {
      return `<div class="order-detail-empty">No item details recorded.</div>`;
    }
    const rows = items
      .map((item) => {
        const qty = Number(item.quantity) || 1;
        const name = compactText(item.productName, item.name, item.title, "Item");
        const size = compactText(item.selectedSize, item.size);
        const extras = Array.isArray(item.extras)
          ? item.extras
              .map((extra) => compactText(extra?.name))
              .filter(Boolean)
              .join(", ")
          : "";
        const meta = [size, extras].filter(Boolean).join(" · ");
        const unit = Number(item.unitPrice ?? item.basePrice) || 0;
        const total = Number(item.lineTotal ?? item.totalPrice) || unit * qty;
        return `<div class="order-detail-item">
          <div>
            <strong>${escapeHtml(name)}</strong>
            ${meta ? `<small>${escapeHtml(meta)}</small>` : ""}
            <small>${escapeHtml(String(qty))} x ${fmtMoney(unit)}</small>
          </div>
          <div class="order-detail-item__price">${fmtMoney(total)}</div>
        </div>`;
      })
      .join("");
    return `<div class="order-detail-items">
      <div class="order-detail-item order-detail-item--head">
        <span>Item</span>
        <span>Amount</span>
      </div>
      ${rows}
    </div>`;
  }

  function orderDetailValue(label, value) {
    return `<div class="order-detail-field">
      <span>${escapeHtml(label)}</span>
      <strong>${escapeHtml(value || "—")}</strong>
    </div>`;
  }

  function orderDetailLine(label, value, extraClass = "") {
    return `<div class="order-detail-line ${extraClass}">
      <span>${escapeHtml(label)}</span>
      <strong>${escapeHtml(value || "—")}</strong>
    </div>`;
  }

  function paymentMethodLabel(value) {
    const key = String(value || "").trim();
    const map = {
      cashOnDelivery: "Cash on delivery",
      cod: "Cash on delivery",
      card: "Card",
      online: "Online",
      cash: "Cash",
      payhere: "PayHere",
      bank_qr: "BRUM QR",
    };
    return map[key] || key || "—";
  }

  function fmtCoordPair(pt) {
    if (!pt) return "—";
    return `${Number(pt.lat).toFixed(5)}, ${Number(pt.lng).toFixed(5)}`;
  }

  async function getVendorDocForOrder(vendorId) {
    const vid = String(vendorId || "").trim();
    if (!vid) return null;
    let v = cache.vendors.find((x) => x.id === vid);
    if (v) return v;
    const snap = await db.collection(COL.vendors).doc(vid).get(FS_GET_SERVER);
    if (!snap.exists) return null;
    return { id: snap.id, ...snap.data() };
  }

  // openAssignRiderModal moved to js/views/orders.js (Phase 2 file-split)
  // — exposed as window.openAssignRiderModal there.

  function openModal(title, html, mode, editId) {
    modalTitle.textContent = title;
    modalBody.innerHTML = html;
    modalMode = mode;
    modalEditId = editId;
    if (mode === "product-pick-shop") {
      modalSave.textContent = "Next";
    } else {
      modalSave.textContent = "Save";
    }
    const dialog = modalBackdrop.querySelector(".modal");
    if (dialog) {
      dialog.classList.toggle(
        "modal--wide",
        mode === "assign-rider" ||
          mode === "job-applications" ||
          mode === "order-detail" ||
          mode === "trip-detail" ||
          mode === "customer-profile" ||
          mode === "rider-profile" ||
          mode === "banner" ||
          mode === "job" ||
          mode === "rider-track" ||
          mode === "rider-cash-ledger" ||
          mode === "product" ||
          mode === "product-pick-shop"
      );
    }
    modalBackdrop.classList.add("visible");
    if (window.MndFocusTrap && dialog) window.MndFocusTrap.activate(dialog);
  }

  function teardownRiderTrack() {
    if (typeof riderTrackUnsub === "function") {
      try {
        riderTrackUnsub();
      } catch (_) {}
    }
    riderTrackUnsub = null;
    riderTrackMap = null;
    riderTrackRiderMarker = null;
    riderTrackPickupMarker = null;
    riderTrackDropoffMarker = null;
  }

  function closeModal() {
    if (modalMode === "rider-track") {
      teardownRiderTrack();
    }
    if (window.MndFocusTrap) window.MndFocusTrap.deactivate();
    modalBackdrop.classList.remove("visible");
    modalMode = null;
    modalEditId = null;
    const dialog = modalBackdrop.querySelector(".modal");
    if (dialog) dialog.classList.remove("modal--wide");
    modalSave.style.display = "inline-flex";
    modalSave.textContent = "Save";
    if (modalCancel) modalCancel.textContent = "Cancel";
  }

  modalCancel.addEventListener("click", closeModal);
  modalBackdrop.addEventListener("click", (e) => {
    if (e.target === modalBackdrop) closeModal();
  });
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape" && modalBackdrop.classList.contains("visible")) closeModal();
  });

  modalBody.addEventListener("click", async (e) => {
    const appBtn = e.target.closest("[data-app-status]");
    if (appBtn && modalMode === "job-applications" && modalEditId) {
      const appId = appBtn.getAttribute("data-app-id");
      const status = appBtn.getAttribute("data-app-status");
      if (!appId || !status) return;
      const label = status === "booked" ? "book this applicant" : status;
      if (!confirm(`Mark application as ${label}?`)) return;
      appBtn.disabled = true;
      try {
        await updateJobApplicationStatus(appId, status);
        await loadJobApplications();
        await refreshJobApplicationsModal(modalEditId);
        if (currentView === "jobs") renderPublishedJobs();
      } catch (err) {
        alert(err.message || String(err));
      } finally {
        appBtn.disabled = false;
      }
      return;
    }

    const approveRiderBtn = e.target.closest("[data-detail-approve-rider]");
    if (approveRiderBtn && modalMode === "rider-profile" && modalEditId) {
      approveRiderBtn.disabled = true;
      try {
        await approveRider(modalEditId);
        openRiderDetailView(modalEditId);
      } catch (err) {
        toast(err.message || "Could not approve the rider.", "error");
      } finally {
        approveRiderBtn.disabled = false;
      }
      return;
    }

    const rejectRiderBtn = e.target.closest("[data-detail-reject-rider]");
    if (rejectRiderBtn && modalMode === "rider-profile" && modalEditId) {
      rejectRiderBtn.disabled = true;
      try {
        await rejectRider(modalEditId);
        openRiderDetailView(modalEditId);
      } catch (err) {
        alert(err.message || String(err));
      } finally {
        rejectRiderBtn.disabled = false;
      }
      return;
    }

    const editRiderBtn = e.target.closest("[data-detail-edit-rider]");
    if (editRiderBtn && modalMode === "rider-profile" && modalEditId) {
      closeModal();
      openRiderModal(modalEditId);
      return;
    }

    const btn = e.target.closest("[data-assign-rider]");
    if (!btn || modalMode !== "assign-rider") return;
    const riderId = btn.getAttribute("data-assign-rider");
    const orderId = btn.getAttribute("data-assign-order");
    if (!riderId || !orderId || !db) return;
    e.preventDefault();
    try {
      btn.disabled = true;
      await db.collection(COL.orders).doc(orderId).update({
        riderId,
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      });
      closeModal();
      await loadOrders();
      if (currentView === "orders") {
        await loadOrdersPage("first");
        renderOrders();
      }
      if (currentView === "dashboard") renderDashboard();
    } catch (err) {
      toast(err.message || "Could not assign the rider.", "error");
      btn.disabled = false;
    }
  });

  const titles = {
    dashboard: "Dashboard",
    orders: "Orders",
    rides: "Rides",
    "cash-flow": "Cash Flow",
    "payhere-log": "PayHere Payments",
    "bank-qr": "Bank & QR",
    "peak-alerts": "Peak alerts",
    vendors: "Vendors",
    products: "Products",
    banners: "Banners",
    coupons: "Coupons",
    offers: "Offers",
    "shop-types": "Shop types",
    jobs: "Jobs",
    approvals: "Approvals",
    riders: "Riders",
    "ongoing-riders": "Ongoing riders",
    customers: "Customers",
    support: "Support",
    "rider-cash": "Rider cash",
    withdrawals: "Withdrawals",
    "vendor-payouts": "Vendor payouts",
    "shop-cash": "Shop cash",
    refunds: "Refund requests",
    "vendor-support": "Vendor support",
    "ride-fares": "Ride fares",
    ratings: "Rating Management",
    "platform-fees": "Fees & commissions",
    "rider-plans": "Rider Plans",
    "rider-subscriptions": "Rider Subscriptions",
    help: "Setup",
  };

  function stopOngoingListeners() {
    for (const unsub of ongoingUnsubs) {
      try {
        if (typeof unsub === "function") unsub();
      } catch (_) {}
    }
    ongoingUnsubs = [];
  }

  // Renamed from showView: still the single place that swaps view sections
  // and kicks off data loading. Reachable directly (legacy call sites are
  // all gone — see Router.register below) and through window.__legacyShowView,
  // which Router uses as the bridge for every view not yet split into its
  // own js/views/<name>.js module (see mnd_web redesign plan, Phase 1/2/3).
  function __legacyShowView(name) {
    if (currentView === "ongoing-riders" && name !== "ongoing-riders") {
      stopOngoingListeners();
    }
    if (currentView === "support" && name !== "support") {
      stopSupportListeners();
    }
    if (currentView === "vendor-support" && name !== "vendor-support") {
      stopVendorSupportListeners();
    }
    if (currentView === "dashboard" && name !== "dashboard") {
      stopDashboardListeners();
    }
    if (currentView === "rider-cash" && name !== "rider-cash") {
      stopRiderCashListeners();
    }
    if (currentView === "withdrawals" && name !== "withdrawals") {
      stopWithdrawalsListeners();
    }
    if (currentView === "vendor-payouts" && name !== "vendor-payouts") {
      stopVendorPayoutsListeners();
    }
    if (currentView === "shop-cash" && name !== "shop-cash") {
      stopProductCashListeners();
    }
    if (currentView === "refunds" && name !== "refunds") {
      stopRefundRequestsListeners();
    }
    if (currentView === "rider-subscriptions" && name !== "rider-subscriptions") {
      stopRiderSubscriptionsListeners();
    }
    if (currentView === "cash-flow" && name !== "cash-flow" && window.stopCashFlowListeners) {
      window.stopCashFlowListeners();
    }
    if (currentView === "bank-qr" && name !== "bank-qr" && window.stopBankQrListeners) {
      window.stopBankQrListeners();
    }
    currentView = name;
    elPageTitle.textContent = titles[name] || name;
    let targetSection = null;
    elViews.forEach((v) => {
      const isTarget = v.getAttribute("data-view") === name;
      v.hidden = !isTarget;
      if (isTarget) targetSection = v;
    });
    elNav.forEach((b) => {
      const isActive = b.getAttribute("data-nav") === name;
      b.classList.toggle("active", isActive);
      if (isActive) b.setAttribute("aria-current", "page");
      else b.removeAttribute("aria-current");
    });
    const skeleton = window.MndSkeleton;
    if (skeleton && targetSection) skeleton.showIn(targetSection);
    loadViewData(name)
      .then(() => {
        if (skeleton && targetSection) skeleton.hide(targetSection);
      })
      .catch((e) => {
        toast(e.message || String(e), "error");
        if (skeleton && targetSection) {
          skeleton.showError(targetSection, e.message || String(e), () => __legacyShowView(name));
        }
      });
  }
  window.__legacyShowView = __legacyShowView;

  if (window.MndRouter) {
    Object.keys(titles).forEach((name) => {
      window.MndRouter.register(name, () => window.__legacyShowView(name));
    });
  }

  // ---------------------------------------------------------------------
  // Bridge for js/views/*.js (Phase 2 file-split): dashboard.js, orders.js,
  // shop-approvals.js, job-approvals.js and rider-approvals.js were cut
  // out of this file verbatim. They call back into these shared
  // helpers/state exactly as before — a bare, unqualified identifier
  // inside another script's own closure falls through to `window` when
  // not found locally (same mechanism window.__legacyShowView above
  // already relies on), so nothing here is new state or new behavior,
  // just exposing what already existed so the moved code keeps working.
  // db is reassigned once by initFirebase(), so it's a live getter rather
  // than a plain snapshot; everything else here is a stable reference.
  // ---------------------------------------------------------------------
  Object.defineProperty(window, "db", { get: () => db, configurable: true });
  window.COL = COL;
  window.cache = cache;
  window.FS_GET_SERVER = FS_GET_SERVER;
  window.ORDER_STATUSES = ORDER_STATUSES;
  window.toast = toast;
  window.openModal = openModal;
  window.closeModal = closeModal;
  window.modalSave = modalSave;
  window.escapeHtml = escapeHtml;
  window.safeUrl = safeUrl;
  window.fmtMoney = fmtMoney;
  window.fmtTs = fmtTs;
  window.fmtCoordPair = fmtCoordPair;
  window.badgeClass = badgeClass;
  window.statusLabel = statusLabel;
  window.missedByShopBadge = missedByShopBadge;
  window.orderMissedByShop = orderMissedByShop;
  window.placeLabel = placeLabel;
  window.adminCancelTrip = adminCancelTrip;
  window.getCurrentView = () => currentView;
  window.resolveProductShopName = resolveProductShopName;
  window.productShopFilterOptions = productShopFilterOptions;
  window.productDisplayImageUrl = productDisplayImageUrl;
  window.openProductModal = openProductModal;
  window.deleteProduct = deleteProduct;
  window.isSelfPickupOrder = isSelfPickupOrder;
  window.resolveOrderStatusOptions = resolveOrderStatusOptions;
  window.orderAddrLine = orderAddrLine;
  window.orderDisplayNumber = orderDisplayNumber;
  window.orderItemRows = orderItemRows;
  window.orderDetailLine = orderDetailLine;
  window.paymentMethodLabel = paymentMethodLabel;
  window.readLatLng = readLatLng;
  window.haversineKm = haversineKm;
  window.getVendorDocForOrder = getVendorDocForOrder;
  window.compactText = compactText;
  window.customerById = customerById;
  window.customerDisplayName = customerDisplayName;
  window.shopDisplayName = shopDisplayName;
  window.riderRegistrationStatus = riderRegistrationStatus;
  window.riderDisplayName = riderDisplayName;
  window.riderVehicleLabel = riderVehicleLabel;
  window.riderIsOnline = riderIsOnline;
  window.bindRiderRowOpen = bindRiderRowOpen;
  window.vendorIsPending = vendorIsPending;
  window.countPendingVendors = countPendingVendors;
  window.countPendingJobs = countPendingJobs;
  window.countPendingRiders = countPendingRiders;
  window.updateAllApprovalBadges = updateAllApprovalBadges;
  window.loadRiders = loadRiders;
  window.loadVendors = loadVendors;
  window.loadOrders = loadOrders;
  window.loadViewData = loadViewData;
  window.approveVendor = approveVendor;
  window.rejectVendor = rejectVendor;
  window.openVendorModal = openVendorModal;
  window.approveJob = approveJob;
  window.rejectJob = rejectJob;
  window.approveRider = approveRider;
  window.rejectRider = rejectRider;
  window.ACTIVE_TRIP_STATUSES = ACTIVE_TRIP_STATUSES;
  window.riderById = riderById;
  window.tripPickupDropoff = tripPickupDropoff;
  window.riderVehicleTypeLabel = riderVehicleTypeLabel;
  window.loadTrips = loadTrips;
  window.riderIsApproved = riderIsApproved;
  window.riderCashInHand = riderCashInHand;
  Object.defineProperty(window, "auth", { get: () => auth, configurable: true });
  window.fmtDateTime = fmtDateTime;
  window.tsMillis = tsMillis;
  window.openRiderDetailView = openRiderDetailView;

  /**
   * Dashboard real-time — every widget-backing collection is a live
   * onSnapshot listener instead of a one-shot get(), so the whole
   * dashboard updates the instant Firestore changes (a new order, a rider
   * going online, a withdrawal request) with no polling and no manual
   * Refresh. Listeners are started here on nav-in and torn down in
   * __legacyShowView the moment the admin navigates to another view —
   * they never run in the background once you've left the dashboard, and
   * the other views that read these same cache fields (Vendors, Riders,
   * Job approvals, ...) still do their own one-shot load when you land on
   * them, same as before.
   *
   * vendors/jobs/riders each merge two listeners (a capped general query
   * + a dedicated pending-status query), mirroring the one-shot
   * loadVendors()/loadJobs()/loadRiders() above — a plain capped query can
   * silently drop a pending row once the collection grows past the cap,
   * so approvals get their own always-included query.
   */
  function scheduleDashboardRerender() {
    if (currentView !== "dashboard") return;
    if (dashboardRerenderTimer) return;
    // Coalesce the burst of near-simultaneous callbacks each listener
    // fires on initial attach (and any tight cluster of live updates)
    // into a single re-render instead of one per collection.
    dashboardRerenderTimer = setTimeout(() => {
      dashboardRerenderTimer = null;
      if (currentView === "dashboard" && window.renderDashboard) window.renderDashboard();
    }, 150);
  }

  function attachDashboardListener(ref, onData) {
    return new Promise((resolve) => {
      let settled = false;
      const unsub = ref.onSnapshot(
        (snap) => {
          onData(snap);
          if (!settled) {
            settled = true;
            resolve();
          }
          scheduleDashboardRerender();
        },
        (err) => {
          console.error(err);
          if (!settled) {
            settled = true;
            resolve();
          }
        }
      );
      dashboardUnsubs.push(unsub);
    });
  }

  function stopDashboardListeners() {
    dashboardUnsubs.forEach((unsub) => {
      try {
        unsub();
      } catch (_) {}
    });
    dashboardUnsubs = [];
    if (dashboardRerenderTimer) {
      clearTimeout(dashboardRerenderTimer);
      dashboardRerenderTimer = null;
    }
  }

  /**
   * Runs on every page from sign-in to sign-out, because a rider cannot take
   * new jobs until their QR payment is checked.
   */
  let paymentAlertsOn = false;
  function startPaymentAlerts() {
    if (paymentAlertsOn) return;
    paymentAlertsOn = true;
    const counts = { qr: 0, unpaid: 0 };
    const watch = (key, query, message) => {
      let first = true;
      query.onSnapshot((snap) => {
        counts[key] = snap.size;
        const badge = document.getElementById("nav-bank-qr");
        if (badge) {
          badge.textContent = String(counts.qr + counts.unpaid);
          badge.hidden = counts.qr + counts.unpaid === 0;
        }
        if (!first) {
          snap.docChanges().filter((c) => c.type === "added")
            .forEach((c) => toast(message(c.doc.data()), "warning"));
        }
        first = false;
      }, (e) => console.error("payment alerts:", key, e));
    };
    watch(
      "qr",
      db.collection("qr_payments").where("status", "==", "submitted"),
      (p) => `QR payment to check: ${fmtMoney(p.amountLkr)} (${p.tripNumber || "ride"}). Open Bank & QR.`
    );
    watch(
      "unpaid",
      db.collection("admin_alerts").where("type", "==", "ride_not_paid").where("status", "==", "open"),
      (a) => `Customer didn't pay: ${fmtMoney(a.fareLkr)} (${a.tripNumber || "ride"}). Open Bank & QR.`
    );
  }

  async function startDashboardListeners() {
    stopDashboardListeners();
    const docsOf = (snap) => snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    const withParentId = (snap) =>
      snap.docs.map((d) => ({
        id: d.id,
        parentDocId: d.ref.parent.parent ? d.ref.parent.parent.id : "",
        ...d.data(),
      }));

    const waits = [];

    waits.push(
      attachDashboardListener(db.collection(COL.orders).orderBy("createdAt", "desc").limit(200), (snap) => {
        cache.orders = docsOf(snap).filter((d) => !d.deletedAt);
      })
    );

    waits.push(
      attachDashboardListener(db.collection(COL.trips).orderBy("createdAt", "desc").limit(200), (snap) => {
        cache.trips = docsOf(snap);
      })
    );

    // Vendors: merge capped-general + pending-status listeners.
    {
      let general = new Map();
      let pending = new Map();
      const recompute = () => {
        const byId = new Map(general);
        pending.forEach((v, id) => byId.set(id, v));
        cache.vendors = Array.from(byId.values());
        updatePendingShopNavBadge();
      };
      waits.push(
        attachDashboardListener(db.collection(COL.vendors).orderBy("name").limit(300), (snap) => {
          general = new Map(snap.docs.map((d) => [d.id, { id: d.id, ...d.data() }]));
          recompute();
        })
      );
      waits.push(
        attachDashboardListener(db.collection(COL.vendors).where("approvalStatus", "==", "pending"), (snap) => {
          pending = new Map(snap.docs.map((d) => [d.id, { id: d.id, ...d.data() }]));
          recompute();
        })
      );
    }

    // Jobs: merge capped-general + pending-status listeners.
    {
      let general = new Map();
      let pending = new Map();
      const recompute = () => {
        const byId = new Map(general);
        pending.forEach((v, id) => byId.set(id, v));
        cache.jobs = Array.from(byId.values());
        updatePendingJobNavBadge();
      };
      waits.push(
        attachDashboardListener(db.collection(COL.jobs).orderBy("createdAt", "desc").limit(200), (snap) => {
          general = new Map(snap.docs.map((d) => [d.id, { id: d.id, ...d.data() }]));
          recompute();
        })
      );
      waits.push(
        attachDashboardListener(db.collection(COL.jobs).where("status", "==", "pending"), (snap) => {
          pending = new Map(snap.docs.map((d) => [d.id, { id: d.id, ...d.data() }]));
          recompute();
        })
      );
    }

    // Riders: merge capped-all + pending-status listeners. cache.cashRiders
    // is derived purely from cache.riders (see startRiderCashListeners()), so it's
    // recomputed here too rather than needing its own query.
    {
      let all = new Map();
      let pending = new Map();
      const recompute = () => {
        const byId = new Map(all);
        pending.forEach((v, id) => byId.set(id, v));
        cache.riders = Array.from(byId.values());
        cache.cashRiders = cache.riders
          .filter((r) => riderCashInHand(r) > 0 || r.cashHoldActive === true)
          .sort((a, b) => riderCashInHand(b) - riderCashInHand(a));
        updateAllApprovalBadges();
      };
      waits.push(
        attachDashboardListener(db.collection(COL.riders).limit(200), (snap) => {
          all = new Map(snap.docs.map((d) => [d.id, { id: d.id, ...d.data() }]));
          recompute();
        })
      );
      waits.push(
        attachDashboardListener(db.collection(COL.riders).where("status", "==", "pending"), (snap) => {
          pending = new Map(snap.docs.map((d) => [d.id, { id: d.id, ...d.data() }]));
          recompute();
        })
      );
    }

    waits.push(
      attachDashboardListener(db.collection(COL.customers).limit(300), (snap) => {
        cache.customers = docsOf(snap);
      })
    );

    waits.push(
      attachDashboardListener(db.collection(COL.offers).orderBy("createdAt", "desc").limit(300), (snap) => {
        cache.offers = docsOf(snap);
        updatePendingOffersBadge();
      })
    );

    waits.push(
      attachDashboardListener(db.collection(COL.jobReports).orderBy("createdAt", "desc").limit(200), (snap) => {
        cache.jobReports = docsOf(snap);
      })
    );

    waits.push(
      attachDashboardListener(db.collection(COL.storeRatings).orderBy("createdAt", "desc").limit(300), (snap) => {
        cache.ratings = docsOf(snap);
      })
    );

    waits.push(
      attachDashboardListener(
        db
          .collectionGroup(COL.riderWithdrawals)
          // Includes "paid" (not just pending/approved) so the dashboard's
          // Income-vs-outgoings chart can show money that actually went
          // out, not only still-queued requests.
          .where("status", "in", ["pending", "approved", "paid"])
          .orderBy("createdAt", "desc")
          .limit(100),
        (snap) => {
          cache.withdrawals = withParentId(snap).map((w) => ({ ...w, riderDocId: w.parentDocId }));
        }
      )
    );

    waits.push(
      attachDashboardListener(
        db
          .collectionGroup(COL.vendorPayouts)
          .where("status", "in", ["pending", "paid"])
          .orderBy("createdAt", "desc")
          .limit(100),
        (snap) => {
          cache.vendorPayouts = withParentId(snap).map((p) => ({ ...p, vendorDocId: p.parentDocId }));
        }
      )
    );

    waits.push(
      // COD product-cash settled to shops (adminMarkProductCashSettledToShop,
      // functions/src/productCash.ts) — this is a completely separate money
      // path from the `payouts` subcollection above (that one is online/
      // PayHere wallet payouts only). Most shop "payouts" in practice are
      // this COD flow, so the outgoings chart was missing them entirely.
      // No orderBy/limit, matching startProductCashListeners()'s existing
      // choice for this exact field: an admin-wide top-N-by-delivery-date
      // cap would risk dropping a just-settled order whose original
      // delivery date was old, which is exactly the case that matters here.
      attachDashboardListener(
        db.collection(COL.orders).where("productCashStatus", "==", "settled_to_shop"),
        (snap) => {
          cache.productCashSettledToShop = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
        }
      )
    );

    waits.push(
      attachDashboardListener(
        db
          .collectionGroup(COL.riderCashSettlements)
          .where("status", "==", "requested")
          .orderBy("requestedAt", "desc")
          .limit(100),
        (snap) => {
          cache.cashSettlements = withParentId(snap).map((s) => ({ ...s, riderDocId: s.parentDocId }));
        }
      )
    );

    waits.push(
      attachDashboardListener(db.collection(COL.supportThreads).orderBy("lastMessageAt", "desc").limit(200), (snap) => {
        cache.supportThreads = docsOf(snap);
        updatePendingSupportNavBadge();
      })
    );

    waits.push(
      attachDashboardListener(
        db.collection(COL.vendorSupportThreads).orderBy("lastMessageAt", "desc").limit(200),
        (snap) => {
          cache.vendorSupportThreads = docsOf(snap);
          updatePendingVendorSupportNavBadge();
        }
      )
    );

    waits.push(
      attachDashboardListener(db.collection(COL.platformConfig).doc(COL.platformFeesDoc), (snap) => {
        if (!snap.exists) {
          cache.platformFees = { ...PLATFORM_FEES_DEFAULTS };
          return;
        }
        cache.platformFees = parsePlatformFees(snap.data() || {});
      })
    );

    waits.push(
      attachDashboardListener(db.collection(COL.coupons).limit(200), (snap) => {
        cache.couponsExpiringSoon = docsOf(snap);
      })
    );

    waits.push(
      attachDashboardListener(
        db.collection(COL.riderPlanPurchases).where("status", "==", "pending_approval").limit(100),
        (snap) => {
          setRiderSubscriptionsNavBadge(snap.size);
        }
      )
    );

    await Promise.all(waits);
  }

  async function loadViewData(name) {
    if (!db || !auth.currentUser) return;
    if (window.MndFirebase.ensureFirestoreAuth) {
      await window.MndFirebase.ensureFirestoreAuth();
    }
    await loadViewDataInner(name);
    if (ui().setLastSync) ui().setLastSync();
  }

  async function loadViewDataInner(name) {
    if (name === "dashboard") {
      // Real-time: every dashboard-visible collection is a live onSnapshot
      // listener (started here, stopped in __legacyShowView the moment the
      // admin navigates away) instead of a one-shot fetch, so the widgets
      // update the instant Firestore changes — no polling, no manual
      // Refresh needed. See startDashboardListeners().
      await startDashboardListeners();
    }
    if (name === "orders") await Promise.all([loadOrdersPage("first"), loadCustomers(), loadVendors()]);
    if (name === "rides") await Promise.all([loadTrips(), loadCustomers(), loadRiders()]);
    if (name === "cash-flow") {
      if (cache.riders.length === 0) await loadRiders();
      await window.startCashFlowListeners();
    }
    if (name === "payhere-log" && window.loadPayHereLog) await window.loadPayHereLog();
    if (name === "bank-qr" && window.startBankQrListeners) await window.startBankQrListeners();
    if (name === "peak-alerts" && window.loadPeakAlerts) await window.loadPeakAlerts();
    if (name === "vendors" || name === "approvals") {
      await loadVendors();
    }
    if (name === "approvals") await loadJobs();
    if (name === "jobs") {
      await loadJobs();
      await loadJobApplications();
      await loadJobReports();
    }
    if (name === "products") {
      await Promise.all([loadProducts(), loadVendors(), loadGroceryAisles()]);
    }
    if (name === "banners") await loadBanners();
    if (name === "coupons") await loadCoupons();
    if (name === "offers") await Promise.all([loadOffers(), loadVendors()]);
    if (name === "shop-types") await loadShopTypes();
    if (name === "riders" || name === "approvals") {
      await loadRiders();
    }
    if (name === "ongoing-riders") {
      if (cache.riders.length === 0) await loadRiders();
      await startOngoingJobsListeners();
    }
    if (name === "customers") await Promise.all([loadCustomers(), loadOrders()]);
    if (name === "support") await startSupportThreadsListener();
    if (name === "vendor-support") await startVendorSupportThreadsListener();
    if (name === "withdrawals") await startWithdrawalsListeners();
    if (name === "vendor-payouts") await startVendorPayoutsListeners();
    if (name === "shop-cash") await startProductCashListeners();
    if (name === "refunds") await startRefundRequestsListeners();
    if (name === "rider-cash") await startRiderCashListeners();
    if (name === "ride-fares") await loadRideFares();
    if (name === "ratings") await loadRatings();
    if (name === "rider-plans") await loadRiderPlanPrices();
    if (name === "rider-plans") renderRiderPlansForm();
    if (name === "rider-subscriptions") await startRiderSubscriptionsListeners();
    if (name === "platform-fees") {
      await Promise.all([loadPlatformFees(), loadVendors()]);
      seedInvoiceMonthInput();
      await loadMonthlyInvoicesForSelectedMonth();
    }
    if (name === "dashboard") renderDashboard();
    if (name === "cash-flow" && window.renderCashFlow) window.renderCashFlow();
    if (name === "orders") renderOrders();
    if (name === "rides") renderTrips();
    if (name === "vendors") renderVendors();
    if (name === "approvals") renderApprovals();
    if (name === "jobs") {
      renderPublishedJobs();
      renderJobReports();
    }
    if (name === "products" && window.renderProducts) window.renderProducts();
    if (name === "banners") renderBanners();
    if (name === "coupons") renderCoupons();
    if (name === "offers") {
      renderOfferApprovals();
      renderOffers();
    }
    if (name === "shop-types") {
      renderShopCategories();
      renderShopTypes();
      renderGroceryAisles();
    }
    if (name === "riders") renderRiders();
    if (name === "ongoing-riders") renderOngoingRiders();
    if (name === "customers") renderCustomers();
    if (name === "ride-fares") renderRideFares();
    if (name === "ratings") renderRatings();
    if (name === "platform-fees") {
      renderPlatformFeesForm();
      loadPlatformFeesHistory();
      renderMonthlyInvoices();
    }
  }

  async function loadOrders() {
    try {
      const q = db.collection(COL.orders).orderBy("createdAt", "desc").limit(200);
      const snap = await q.get(FS_GET_SERVER);
      cache.orders = snap.docs.map((d) => ({ id: d.id, ...d.data() })).filter((d) => !d.deletedAt);
    } catch (_) {
      const snap = await db.collection(COL.orders).limit(200).get(FS_GET_SERVER);
      cache.orders = snap.docs.map((d) => ({ id: d.id, ...d.data() })).filter((d) => !d.deletedAt);
    }
  }

  // findOrder / loadOrdersPage moved to js/views/orders.js (Phase 2
  // file-split), along with the ordersPager/ordersPageDocs state they
  // own — exposed as window.findOrder / window.loadOrdersPage there.

  async function loadTrips() {
    try {
      const q = db.collection(COL.trips).orderBy("createdAt", "desc").limit(200);
      const snap = await q.get(FS_GET_SERVER);
      cache.trips = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.trips).limit(200).get(FS_GET_SERVER);
      cache.trips = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    }
  }

  async function loadVendors() {
    let list;
    try {
      const snap = await db.collection(COL.vendors).orderBy("name").limit(300).get(FS_GET_SERVER);
      list = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.vendors).limit(300).get(FS_GET_SERVER);
      list = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      list.sort((a, b) => String(a.name || "").localeCompare(String(b.name || "")));
    }
    // Same fix as loadRiders(): a plain capped query can silently drop a
    // pending store once the vendors collection grows past 300 docs (return
    // order for the general list isn't guaranteed to surface newer rows).
    // Merge in a dedicated server-side filter so shop approvals never miss one.
    try {
      const pendingSnap = await db
        .collection(COL.vendors)
        .where("approvalStatus", "==", "pending")
        .get(FS_GET_SERVER);
      const byId = new Map(list.map((v) => [v.id, v]));
      pendingSnap.docs.forEach((d) => byId.set(d.id, { id: d.id, ...d.data() }));
      list = Array.from(byId.values());
    } catch (_) {}
    cache.vendors = list;
    updatePendingShopNavBadge();
  }

  async function loadJobs() {
    let list;
    try {
      const snap = await db.collection(COL.jobs).orderBy("createdAt", "desc").limit(200).get(FS_GET_SERVER);
      list = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.jobs).limit(200).get(FS_GET_SERVER);
      list = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      list.sort((a, b) => {
        const ta = a.createdAt && a.createdAt.seconds ? a.createdAt.seconds : 0;
        const tb = b.createdAt && b.createdAt.seconds ? b.createdAt.seconds : 0;
        return tb - ta;
      });
    }
    // Same fix as loadRiders(): merge a dedicated pending-status query so a
    // job post can't silently fall outside the capped 200-row list.
    try {
      const pendingSnap = await db.collection(COL.jobs).where("status", "==", "pending").get(FS_GET_SERVER);
      const byId = new Map(list.map((j) => [j.id, j]));
      pendingSnap.docs.forEach((d) => byId.set(d.id, { id: d.id, ...d.data() }));
      list = Array.from(byId.values());
    } catch (_) {}
    cache.jobs = list;
    updatePendingJobNavBadge();
  }

  async function loadJobApplications() {
    if (!db) return;
    try {
      const snap = await db
        .collection(COL.jobApplications)
        .orderBy("appliedAt", "desc")
        .limit(500)
        .get(FS_GET_SERVER);
      cache.jobApplications = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.jobApplications).limit(500).get(FS_GET_SERVER);
      cache.jobApplications = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      cache.jobApplications.sort((a, b) => {
        const ta = a.appliedAt && a.appliedAt.seconds ? a.appliedAt.seconds : 0;
        const tb = b.appliedAt && b.appliedAt.seconds ? b.appliedAt.seconds : 0;
        return tb - ta;
      });
    }
  }

  // Previously collected (job_reports) with zero admin visibility — nothing
  // ever queried this collection, so reported jobs were invisible forever.
  async function loadJobReports() {
    if (!db) return;
    try {
      const snap = await db
        .collection(COL.jobReports)
        .orderBy("createdAt", "desc")
        .limit(200)
        .get(FS_GET_SERVER);
      cache.jobReports = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.jobReports).limit(200).get(FS_GET_SERVER);
      cache.jobReports = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      cache.jobReports.sort((a, b) => {
        const ta = a.createdAt && a.createdAt.seconds ? a.createdAt.seconds : 0;
        const tb = b.createdAt && b.createdAt.seconds ? b.createdAt.seconds : 0;
        return tb - ta;
      });
    }
  }

  function applicationsForJob(jobId) {
    return cache.jobApplications.filter((a) => String(a.jobId || "") === String(jobId || ""));
  }

  function countJobApplications(jobId) {
    return applicationsForJob(jobId).length;
  }

  function countBookedForJob(jobId) {
    return applicationsForJob(jobId).filter(
      (a) => String(a.status || "").toLowerCase() === "booked"
    ).length;
  }

  function jobLaborLimit(job) {
    const n = parseInt(String(job?.availableLaborCount ?? 1), 10);
    if (!Number.isFinite(n) || n < 1) return 1;
    if (n > 99) return 99;
    return n;
  }

  function canBookMoreForJob(jobId) {
    const job = cache.jobs.find((x) => x.id === jobId);
    if (!job) return false;
    return countBookedForJob(jobId) < jobLaborLimit(job);
  }

  function jobApplicationStatusBadge(status) {
    const s = String(status || "submitted").toLowerCase();
    if (s === "booked") return `<span class="badge badge-delivered">Booked</span>`;
    if (s === "shortlisted") return `<span class="badge badge-preparing">Shortlisted</span>`;
    if (s === "rejected") return `<span class="badge badge-cancelled">Rejected</span>`;
    return `<span class="badge badge-pending">Applied</span>`;
  }

  function revokeProductImageBlobUrls() {
    productImageBlobUrls.forEach((url) => {
      try {
        URL.revokeObjectURL(url);
      } catch (_) {}
    });
    productImageBlobUrls.length = 0;
  }

  async function loadProducts() {
    productImageUrlCache.clear();
    revokeProductImageBlobUrls();
    try {
      const snap = await db.collection(COL.products).orderBy("name").limit(500).get(FS_GET_SERVER);
      cache.products = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.products).limit(500).get(FS_GET_SERVER);
      cache.products = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    }
    await enrichProductsWithDisplayImages();
  }

  function pickCatalogImageUrl(map) {
    const directKeys = [
      "imageUrl",
      "imageURL",
      "image",
      "photoUrl",
      "photoURL",
      "coverImage",
      "thumbnailUrl",
      "thumbUrl",
    ];
    for (const key of directKeys) {
      const raw = map[key];
      if (typeof raw === "string") {
        const trimmed = raw.trim();
        if (trimmed) return normalizeCatalogImageUrl(trimmed);
      }
      if (raw && typeof raw === "object") {
        const nested =
          ["url", "imageUrl", "src", "downloadUrl", "downloadURL", "href"]
            .map((k) => raw[k])
            .find((v) => typeof v === "string" && v.trim()) || "";
        const trimmed = nested.trim();
        if (trimmed) return normalizeCatalogImageUrl(trimmed);
      }
    }
    for (const key of ["galleryImageUrls", "gallery", "images", "photos"]) {
      const raw = map[key];
      if (!Array.isArray(raw)) continue;
      for (const entry of raw) {
        if (typeof entry === "string") {
          const trimmed = entry.trim();
          if (trimmed) return normalizeCatalogImageUrl(trimmed);
        }
      }
    }
    return "";
  }

  function normalizeCatalogImageUrl(url) {
    if (url.startsWith("//")) return `https:${url}`;
    return url;
  }

  function firebaseStorage() {
    return window.MndFirebase.storage;
  }

  function rememberProductBlobUrl(url) {
    if (url && url.startsWith("blob:")) productImageBlobUrls.push(url);
    return url;
  }

  async function fetchStoragePathWithAuth(storagePath) {
    const user = auth?.currentUser || firebase.auth()?.currentUser;
    if (!user || !storagePath) return "";
    try {
      const token = await user.getIdToken();
      const bucket = window.__FIREBASE_CONFIG__?.storageBucket;
      if (!bucket) return "";
      const encoded = encodeURIComponent(storagePath);
      const apiUrl = `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encoded}?alt=media`;
      const res = await fetch(apiUrl, {
        headers: { Authorization: `Bearer ${token}` },
      });
      if (!res.ok) return "";
      const blob = await res.blob();
      return rememberProductBlobUrl(URL.createObjectURL(blob));
    } catch (_) {
      return "";
    }
  }

  async function tryProductStorageDownloadUrl(storeId, productId) {
    const exts = ["jpg", "jpeg", "png", "webp"];
    for (const ext of exts) {
      const path = `vendor_products/${storeId}/${productId}.${ext}`;
      try {
        const url = await firebaseStorage().ref(path).getDownloadURL();
        if (url) return url;
      } catch (_) {
        const blobUrl = await fetchStoragePathWithAuth(path);
        if (blobUrl) return blobUrl;
      }
    }
    try {
      const folderRef = firebaseStorage().ref(`vendor_products/${storeId}`);
      const listed = await folderRef.listAll();
      const match = listed.items.find((item) => {
        const name = item.name || "";
        const base = name.replace(/\.[^.]+$/, "");
        return base === productId || name.startsWith(`${productId}.`);
      });
      if (match) {
        try {
          return await match.getDownloadURL();
        } catch (_) {
          return fetchStoragePathWithAuth(match.fullPath);
        }
      }
    } catch (_) {
      /* folder list not available */
    }
    return "";
  }

  async function resolveCatalogImageRaw(raw) {
    const trimmed = String(raw || "").trim();
    if (!trimmed) return "";

    if (trimmed.startsWith("http://") || trimmed.startsWith("https://")) {
      return trimmed;
    }

    if (trimmed.startsWith("gs://")) {
      try {
        return await firebaseStorage().refFromURL(trimmed).getDownloadURL();
      } catch (_) {
        const path = trimmed.replace(/^gs:\/\/[^/]+\//, "");
        return fetchStoragePathWithAuth(path);
      }
    }

    if (trimmed.startsWith("vendor_products/")) {
      try {
        return await firebaseStorage().ref(trimmed).getDownloadURL();
      } catch (_) {
        return fetchStoragePathWithAuth(trimmed);
      }
    }

    return trimmed;
  }

  async function resolveProductImageUrl(product) {
    const id = product?.id;
    if (!id) return "";
    if (productImageUrlCache.has(id)) {
      return productImageUrlCache.get(id);
    }
    const task = (async () => {
      const fromDoc = pickCatalogImageUrl(product);
      if (fromDoc) {
        const resolved = await resolveCatalogImageRaw(fromDoc);
        if (resolved) return resolved;
      }
      const storeId = String(product.storeId || "").trim();
      const productId = String(product.id || "").trim();
      if (storeId && productId) {
        return tryProductStorageDownloadUrl(storeId, productId);
      }
      return "";
    })();
    productImageUrlCache.set(id, task);
    return task;
  }

  function isLoadableImageUrl(u) {
    return /^(https?:|blob:|data:image\/)/i.test(String(u || ""));
  }

  function productDisplayImageUrl(p) {
    if (!p) return "";
    const resolved = String(p._displayImageUrl || "").trim();
    if (resolved) return resolved;
    const fromCatalog = pickCatalogImageUrl(p);
    return isLoadableImageUrl(fromCatalog) ? fromCatalog : "";
  }

  async function enrichProductsWithDisplayImages() {
    const user = auth?.currentUser;
    if (user) {
      try {
        await user.getIdToken(true);
      } catch (_) {}
    }
    await Promise.all(
      cache.products.map(async (p) => {
        delete p._displayImageUrl;
        if (isLoadableImageUrl(pickCatalogImageUrl(p))) return;
        try {
          const resolved = await resolveProductImageUrl(p);
          if (resolved) p._displayImageUrl = resolved;
        } catch (_) {}
      })
    );
  }

  async function loadBanners() {
    try {
      const snap = await db.collection(COL.banners).orderBy("order").limit(100).get(FS_GET_SERVER);
      cache.banners = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.banners).limit(100).get(FS_GET_SERVER);
      cache.banners = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    }
  }

  async function loadCoupons() {
    if (cache.vendors.length === 0) {
      await loadVendors();
    }
    const snap = await db.collection(COL.coupons).limit(200).get(FS_GET_SERVER);
    const coupons = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    await Promise.all(
      coupons.map(async (c) => {
        try {
          const shardsSnap = await db
            .collection(COL.coupons)
            .doc(c.id)
            .collection("usage_shards")
            .get(FS_GET_SERVER);
          c.totalUsed = shardsSnap.docs.reduce((sum, s) => sum + (Number(s.data().count) || 0), 0);
        } catch (_) {
          c.totalUsed = 0;
        }
      })
    );
    coupons.sort((a, b) => a.id.localeCompare(b.id));
    cache.coupons = coupons;
    setPendingCouponsNavBadge(
      coupons.filter((c) => c.storeId && String(c.status || "").toLowerCase() === "pending").length
    );
  }

  async function loadOffers() {
    try {
      const snap = await db
        .collection(COL.offers)
        .orderBy("createdAt", "desc")
        .limit(300)
        .get(FS_GET_SERVER);
      cache.offers = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.offers).limit(300).get(FS_GET_SERVER);
      cache.offers = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    }
    updatePendingOffersBadge();
  }

  function offerEndsDate(o) {
    const raw = o?.endsAt;
    if (!raw) return null;
    if (typeof raw.toDate === "function") return raw.toDate();
    if (raw instanceof Date) return raw;
    return null;
  }

  function offerDisplayStatus(o) {
    const status = String(o?.status || "pending").toLowerCase();
    const ends = offerEndsDate(o);
    if (status === "approved" && ends && ends.getTime() <= Date.now()) {
      return "expired";
    }
    return status;
  }

  function updatePendingOffersBadge() {
    const el = document.getElementById("nav-pending-offers");
    if (!el) return;
    const n = cache.offers.filter((o) => String(o.status || "").toLowerCase() === "pending").length;
    if (n > 0) {
      el.hidden = false;
      el.textContent = String(n);
    } else {
      el.hidden = true;
      el.textContent = "0";
    }
  }

  async function loadShopCategories() {
    try {
      const snap = await db.collection(COL.shopCategories).orderBy("order").limit(200).get(FS_GET_SERVER);
      cache.shopCategories = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.shopCategories).limit(200).get(FS_GET_SERVER);
      cache.shopCategories = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      cache.shopCategories.sort((a, b) => (Number(a.order) || 0) - (Number(b.order) || 0));
    }
  }

  async function loadShopTypes() {
    await loadShopCategories();
    await loadGroceryAisles();
    try {
      const snap = await db.collection(COL.shopTypes).orderBy("order").limit(400).get(FS_GET_SERVER);
      cache.shopTypes = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.shopTypes).limit(400).get(FS_GET_SERVER);
      cache.shopTypes = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      cache.shopTypes.sort((a, b) => (Number(a.order) || 0) - (Number(b.order) || 0));
    }
  }

  async function loadGroceryAisles() {
    try {
      const snap = await db.collection(COL.groceryAisles).orderBy("order").limit(200).get(FS_GET_SERVER);
      cache.groceryAisles = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.groceryAisles).limit(200).get(FS_GET_SERVER);
      cache.groceryAisles = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      cache.groceryAisles.sort((a, b) => (Number(a.order) || 0) - (Number(b.order) || 0));
    }
  }

  function shopCategoryLabelById(categoryId) {
    if (!categoryId || typeof categoryId !== "string") return "—";
    const c = cache.shopCategories.find((x) => x.id === categoryId);
    return c ? String(c.label || "—") : "(missing category)";
  }

  function fillShopTypeCategorySelect() {
    const sel = document.getElementById("shop-type-category");
    if (!sel) return;
    const active = cache.shopCategories.filter((c) => c.active !== false);
    const cur = sel.value;
    sel.innerHTML =
      '<option value="">Select category…</option>' +
      active
        .map((c) => `<option value="${escapeHtml(c.id)}">${escapeHtml(c.label || "—")}</option>`)
        .join("");
    if (cur && [...sel.options].some((o) => o.value === cur)) {
      sel.value = cur;
    }
  }

  async function loadRiders() {
    // Plain `.limit(200)` with no `where`/`orderBy` can silently exclude a
    // brand-new pending rider once the collection has grown past 200 docs
    // (Firestore's return order for an unfiltered query isn't newest-first).
    // Fetch pending riders via a dedicated server-side filter and merge them
    // in so approvals never go missing from this list.
    const [allSnap, pendingSnap] = await Promise.all([
      db.collection(COL.riders).limit(200).get(FS_GET_SERVER),
      db.collection(COL.riders).where("status", "==", "pending").get(FS_GET_SERVER),
    ]);
    const byId = new Map();
    allSnap.docs.forEach((d) => byId.set(d.id, { id: d.id, ...d.data() }));
    pendingSnap.docs.forEach((d) => byId.set(d.id, { id: d.id, ...d.data() }));
    cache.riders = Array.from(byId.values());
    updateAllApprovalBadges();
  }

  async function loadCustomers() {
    const snap = await db.collection(COL.customers).limit(300).get(FS_GET_SERVER);
    cache.customers = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
  }

  function riderById(riderId) {
    const id = String(riderId || "").trim();
    if (!id) return null;
    return cache.riders.find((x) => x.id === id) || null;
  }

  function effectiveJobRiderId(doc) {
    return compactText(doc?.assignedRiderId, doc?.riderId);
  }

  function placeLabel(place, fallback) {
    if (!place || typeof place !== "object") return fallback || "—";
    return compactText(place.label, place.address, place.name, fallback) || "—";
  }

  function placeLatLng(place) {
    if (!place || typeof place !== "object") return null;
    const fromRead = readLatLng(place);
    if (fromRead) return fromRead;
    const la = Number(place.lat);
    const ln = Number(place.lng);
    if (Number.isFinite(la) && Number.isFinite(ln)) return { lat: la, lng: ln };
    return null;
  }

  function orderPickupDropoff(order) {
    const pickup = compactText(
      order?.pickupAddress,
      order?.storeAddress,
      order?.vendorAddress,
      shopDisplayName(order)
    );
    const dropoff = compactText(order?.deliveryAddress, order?.dropoffAddress, orderAddrLine(order));
    const pickupLL =
      readLatLng({
        latitude: order?.pickupLatitude,
        longitude: order?.pickupLongitude,
      }) ||
      readLatLng({
        latitude: order?.storeLatitude,
        longitude: order?.storeLongitude,
      });
    const dropoffLL = readLatLng({
      latitude: order?.dropoffLatitude ?? order?.deliveryLatitude,
      longitude: order?.dropoffLongitude ?? order?.deliveryLongitude,
    });
    return {
      pickupLabel: pickup || "Pickup",
      dropoffLabel: dropoff || "Dropoff",
      pickupLL,
      dropoffLL,
    };
  }

  function tripPickupDropoff(trip) {
    const pickup = trip?.pickup;
    const dropoff = trip?.dropoff;
    return {
      pickupLabel: placeLabel(pickup, "Pickup"),
      dropoffLabel: placeLabel(dropoff, "Dropoff"),
      pickupLL: placeLatLng(pickup),
      dropoffLL: placeLatLng(dropoff),
    };
  }

  function buildOngoingRowFromOrder(order) {
    const riderId = effectiveJobRiderId(order);
    if (!riderId) return null;
    const route = orderPickupDropoff(order);
    const since =
      order.riderAcceptedAt ||
      order.pickedUpAt ||
      order.onTheWayAt ||
      order.updatedAt ||
      order.createdAt;
    return {
      key: `delivery:${order.id}`,
      jobType: "delivery",
      jobId: order.id,
      riderId,
      status: String(order.status || "").toLowerCase(),
      jobLabel: `${orderDisplayNumber(order)} · ${shopDisplayName(order)}`,
      pickupLabel: route.pickupLabel,
      dropoffLabel: route.dropoffLabel,
      pickupLL: route.pickupLL,
      dropoffLL: route.dropoffLL,
      since,
      sinceMs: tsMillis(since),
      searchText: [
        order.id,
        order.trackingNumber,
        shopDisplayName(order),
        route.pickupLabel,
        route.dropoffLabel,
        riderId,
      ]
        .join(" ")
        .toLowerCase(),
    };
  }

  function buildOngoingRowFromTrip(trip) {
    const riderId = effectiveJobRiderId(trip);
    // Unlike delivery orders, a "searching" ride has no rider yet — still
    // surfaced as a row (rather than dropped) so a stuck, unclaimed ride
    // request is visible to admin instead of invisible forever.
    const route = tripPickupDropoff(trip);
    const since =
      trip.riderAcceptedAt || trip.arrivedAt || trip.startedAt || trip.updatedAt || trip.createdAt;
    const vehicle = riderVehicleTypeLabel(trip.vehicleType);
    return {
      key: `ride:${trip.id}`,
      jobType: "ride",
      jobId: trip.id,
      riderId,
      status: String(trip.status || "").toLowerCase(),
      jobLabel: `Trip ${String(trip.id).slice(0, 8)} · ${vehicle}`,
      pickupLabel: route.pickupLabel,
      dropoffLabel: route.dropoffLabel,
      pickupLL: route.pickupLL,
      dropoffLL: route.dropoffLL,
      since,
      sinceMs: tsMillis(since),
      searchText: [
        trip.id,
        trip.contactPhone,
        trip.vehicleType,
        route.pickupLabel,
        route.dropoffLabel,
        riderId,
      ]
        .join(" ")
        .toLowerCase(),
    };
  }

  function rebuildOngoingJobs(activeOrders, activeTrips) {
    const rows = [];
    for (const o of activeOrders) {
      const row = buildOngoingRowFromOrder(o);
      if (row) rows.push(row);
    }
    for (const t of activeTrips) {
      const row = buildOngoingRowFromTrip(t);
      if (row) rows.push(row);
    }
    rows.sort((a, b) => b.sinceMs - a.sinceMs);
    cache.ongoingJobs = rows;
    updateOngoingRidersNavBadge();
  }

  function updateOngoingRidersNavBadge() {
    const n = cache.ongoingJobs.length;
    const navBadge = document.getElementById("nav-ongoing-riders");
    if (!navBadge) return;
    if (n > 0) {
      navBadge.textContent = String(n);
      navBadge.hidden = false;
    } else {
      navBadge.hidden = true;
    }
  }

  /**
   * Live listeners for active deliveries + trips. Resolves after first snapshots
   * so the table can render immediately; keeps listening while the view is open.
   */
  function startOngoingJobsListeners() {
    stopOngoingListeners();
    return new Promise((resolve, reject) => {
      let ordersSnap = null;
      let tripsSnap = null;
      let settled = false;
      let ordersReady = false;
      let tripsReady = false;

      const trySettle = () => {
        if (!ordersReady || !tripsReady || settled) return;
        settled = true;
        rebuildOngoingJobs(
          (ordersSnap?.docs || []).map((d) => ({ id: d.id, ...d.data() })),
          (tripsSnap?.docs || []).map((d) => ({ id: d.id, ...d.data() }))
        );
        resolve();
      };

      const onError = (err) => {
        if (!settled) {
          settled = true;
          reject(err);
        } else {
          toast(err.message || String(err), "error");
        }
      };

      const apply = () => {
        rebuildOngoingJobs(
          (ordersSnap?.docs || []).map((d) => ({ id: d.id, ...d.data() })),
          (tripsSnap?.docs || []).map((d) => ({ id: d.id, ...d.data() }))
        );
        if (currentView === "ongoing-riders") renderOngoingRiders();
      };

      const ordersUnsub = db
        .collection(COL.orders)
        .where("status", "in", ACTIVE_DELIVERY_STATUSES)
        .limit(100)
        .onSnapshot(
          (snap) => {
            ordersSnap = snap;
            ordersReady = true;
            if (settled) apply();
            else trySettle();
          },
          onError
        );

      const tripsUnsub = db
        .collection(COL.trips)
        .where("status", "in", ACTIVE_TRIP_STATUSES)
        .limit(100)
        .onSnapshot(
          (snap) => {
            tripsSnap = snap;
            tripsReady = true;
            if (settled) apply();
            else trySettle();
          },
          onError
        );

      ongoingUnsubs = [ordersUnsub, tripsUnsub];
    });
  }

  function filteredOngoingJobs() {
    const typeFilter = (document.getElementById("filter-ongoing-type")?.value || "").trim().toLowerCase();
    const q = (document.getElementById("filter-ongoing-riders")?.value || "").trim().toLowerCase();
    let list = cache.ongoingJobs;
    if (typeFilter === "delivery" || typeFilter === "ride") {
      list = list.filter((row) => row.jobType === typeFilter);
    }
    if (q) {
      list = list.filter((row) => {
        const rider = riderById(row.riderId);
        const hay = [
          row.searchText,
          riderDisplayName(rider || {}),
          rider?.phoneNumber || rider?.phone || "",
          row.riderId,
          row.status,
          row.jobLabel,
        ]
          .join(" ")
          .toLowerCase();
        return hay.includes(q);
      });
    }
    return list;
  }

  function renderOngoingRiders() {
    const tbody = document.querySelector("#table-ongoing-riders tbody");
    if (!tbody) return;
    const list = filteredOngoingJobs();
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="7"><div class="empty-state"><div class="empty-state__icon">🛵</div>No riders on active jobs right now.</div></td></tr>`
        : list
            .map((row) => {
              const rider = riderById(row.riderId);
              const name = rider
                ? riderDisplayName(rider)
                : row.riderId || "Unassigned — searching";
              const phone = rider?.phoneNumber || rider?.phone || "—";
              const vehicle = rider ? riderVehicleLabel(rider) : "—";
              const typeBadge =
                row.jobType === "ride"
                  ? `<span class="job-type-badge job-type-badge--ride">Ride</span>`
                  : `<span class="job-type-badge job-type-badge--delivery">Delivery</span>`;
              const route = `${row.pickupLabel} → ${row.dropoffLabel}`;
              const canCancelRide =
                row.jobType === "ride" && !["completed", "cancelled"].includes(row.status);
              const actions = [];
              if (row.riderId) {
                actions.push(
                  `<button type="button" class="btn btn-primary btn-sm" data-track-rider="${escapeHtml(
                    row.key
                  )}">Map</button>`
                );
              }
              if (canCancelRide) {
                actions.push(
                  `<button type="button" class="btn btn-ghost btn-sm" data-cancel-trip="${escapeHtml(
                    row.jobId
                  )}">Cancel</button>`
                );
              }
              return `<tr>
        <td data-label="Rider">
          <div class="ongoing-rider-cell">
            <strong>${escapeHtml(name)}</strong>
            <small>${escapeHtml(phone)}</small>
            <small>${escapeHtml(vehicle)}</small>
          </div>
        </td>
        <td data-label="Job type">${typeBadge}</td>
        <td data-label="Job"><code>${escapeHtml(row.jobLabel)}</code></td>
        <td class="ongoing-route-cell" data-label="Route">${escapeHtml(route)}</td>
        <td data-label="Status"><span class="badge ${badgeClass(row.status)}">${escapeHtml(statusLabel(row.status))}</span></td>
        <td data-label="Since">${escapeHtml(fmtDateTime(row.since))}</td>
        <td class="row-actions" data-label="Actions">${actions.join(" ")}</td>
      </tr>`;
            })
            .join("");

    tbody.querySelectorAll("[data-track-rider]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const key = btn.getAttribute("data-track-rider");
        const row = cache.ongoingJobs.find((r) => r.key === key);
        if (row) openRiderTrackModal(row);
      });
    });
    tbody.querySelectorAll("[data-cancel-trip]").forEach((btn) => {
      btn.addEventListener("click", () => {
        adminCancelTrip(btn.getAttribute("data-cancel-trip"));
      });
    });
  }

  /**
   * Admin-cancels a trip directly — the only way to clear a ride stuck in
   * "searching" with no driver, or to stop an accepted/arrived/in_progress
   * ride, since there was previously no admin write path for trips at all.
   */
  async function adminCancelTrip(tripId) {
    if (!tripId || !auth.currentUser) return;
    if (!window.confirm("Cancel this ride? This cannot be undone.")) return;
    try {
      await db.collection(COL.trips).doc(tripId).update({
        status: "cancelled",
        openForRiders: false,
        cancelledBy: "admin",
        cancelReason: "admin_cancelled",
        cancelledAt: firebase.firestore.FieldValue.serverTimestamp(),
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      });
      toast("Ride cancelled.", "success");
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  function ensureGoogleMaps() {
    if (window.google?.maps) return Promise.resolve(window.google.maps);
    if (googleMapsLoadPromise) return googleMapsLoadPromise;
    googleMapsLoadPromise = new Promise((resolve, reject) => {
      const cbName = "__mndAdminMapsReady";
      window[cbName] = () => {
        try {
          delete window[cbName];
        } catch (_) {}
        if (window.google?.maps) resolve(window.google.maps);
        else reject(new Error("Google Maps failed to load"));
      };
      const script = document.createElement("script");
      script.async = true;
      script.defer = true;
      script.src = `https://maps.googleapis.com/maps/api/js?key=${encodeURIComponent(
        GOOGLE_MAPS_JS_KEY
      )}&callback=${cbName}`;
      script.onerror = () => reject(new Error("Could not load Google Maps script"));
      document.head.appendChild(script);
    });
    return googleMapsLoadPromise;
  }

  function locationAgeLabel(updatedAt) {
    const ms = tsMillis(updatedAt);
    if (!ms) return { text: "Location time unknown", stale: true };
    const age = Date.now() - ms;
    const stale = age > STALE_LOCATION_MS;
    if (age < 60_000) return { text: `Updated ${Math.max(1, Math.round(age / 1000))}s ago`, stale };
    if (age < 3_600_000) return { text: `Updated ${Math.round(age / 60_000)}m ago`, stale };
    return { text: `Updated ${Math.round(age / 3_600_000)}h ago`, stale };
  }

  function fallbackRiderLatLng(riderId) {
    const rider = riderById(riderId);
    if (!rider) return null;
    return (
      readLatLng(rider) ||
      readLatLng(rider.currentLocation) ||
      readLatLng({
        latitude: rider.currentLatitude,
        longitude: rider.currentLongitude,
      })
    );
  }

  function fitTrackMapBounds(maps, riderLL) {
    if (!riderTrackMap) return;
    const points = [];
    if (riderLL) points.push(riderLL);
    if (riderTrackPickupMarker) {
      const p = riderTrackPickupMarker.getPosition();
      if (p) points.push({ lat: p.lat(), lng: p.lng() });
    }
    if (riderTrackDropoffMarker) {
      const p = riderTrackDropoffMarker.getPosition();
      if (p) points.push({ lat: p.lat(), lng: p.lng() });
    }
    if (points.length === 0) return;
    if (points.length === 1) {
      riderTrackMap.setCenter(points[0]);
      riderTrackMap.setZoom(15);
      return;
    }
    const bounds = new maps.LatLngBounds();
    points.forEach((p) => bounds.extend(p));
    riderTrackMap.fitBounds(bounds, 48);
  }

  function updateRiderTrackMeta(loc) {
    const meta = document.getElementById("ongoing-rider-map-meta");
    if (!meta) return;
    const age = locationAgeLabel(loc?.locationUpdatedAt || loc?.updatedAt);
    meta.innerHTML = age.stale
      ? `<span class="ongoing-map-stale">${escapeHtml(age.text)} — location may be stale</span>`
      : `<span>${escapeHtml(age.text)}</span>`;
  }

  async function openRiderTrackModal(row) {
    const rider = riderById(row.riderId);
    const name = rider ? riderDisplayName(rider) : row.riderId;
    const typeLabel = row.jobType === "ride" ? "Ride" : "Delivery";
    const html = `
      <div class="ongoing-track-meta">
        <div><strong>${escapeHtml(name)}</strong> · ${escapeHtml(typeLabel)}</div>
        <div>${escapeHtml(row.jobLabel)}</div>
        <div class="ongoing-route-cell">${escapeHtml(row.pickupLabel)} → ${escapeHtml(row.dropoffLabel)}</div>
        <div><span class="badge ${badgeClass(row.status)}">${escapeHtml(statusLabel(row.status))}</span></div>
      </div>
      <div id="ongoing-rider-map-meta" class="ongoing-map-meta">Loading live location…</div>
      <div id="ongoing-rider-map" class="ongoing-rider-map" role="img" aria-label="Rider live map"></div>
    `;
    openModal(`Track — ${name}`, html, "rider-track", row.riderId);
    modalSave.style.display = "none";
    modalCancel.textContent = "Close";

    const mapEl = document.getElementById("ongoing-rider-map");
    if (!mapEl) return;

    let maps;
    try {
      maps = await ensureGoogleMaps();
    } catch (err) {
      mapEl.innerHTML = `<div class="empty-state">${escapeHtml(err.message || String(err))}</div>`;
      return;
    }
    if (modalMode !== "rider-track") return;

    const defaultCenter = { lat: 6.9271, lng: 79.8612 };
    riderTrackMap = new maps.Map(mapEl, {
      center: defaultCenter,
      zoom: 13,
      mapTypeControl: false,
      streetViewControl: false,
      fullscreenControl: true,
    });

    if (row.pickupLL) {
      riderTrackPickupMarker = new maps.Marker({
        map: riderTrackMap,
        position: row.pickupLL,
        title: "Pickup",
        label: "P",
      });
    }
    if (row.dropoffLL) {
      riderTrackDropoffMarker = new maps.Marker({
        map: riderTrackMap,
        position: row.dropoffLL,
        title: "Dropoff",
        label: "D",
      });
    }

    const applyLoc = (loc, fromFallback) => {
      const ll = loc ? readLatLng(loc) : null;
      const position = ll || (fromFallback ? fallbackRiderLatLng(row.riderId) : null);
      if (!position) {
        updateRiderTrackMeta(loc);
        const meta = document.getElementById("ongoing-rider-map-meta");
        if (meta && !ll) {
          meta.innerHTML = `<span class="ongoing-map-stale">No live GPS yet for this rider</span>`;
        }
        fitTrackMapBounds(maps, null);
        return;
      }
      if (!riderTrackRiderMarker) {
        riderTrackRiderMarker = new maps.Marker({
          map: riderTrackMap,
          position,
          title: name,
          label: "R",
        });
        fitTrackMapBounds(maps, position);
      } else {
        riderTrackRiderMarker.setPosition(position);
      }
      updateRiderTrackMeta(loc || { locationUpdatedAt: null });
    };

    const fallback = fallbackRiderLatLng(row.riderId);
    if (fallback) applyLoc({ latitude: fallback.lat, longitude: fallback.lng }, true);

    riderTrackUnsub = db
      .collection(COL.riderLocations)
      .doc(row.riderId)
      .onSnapshot(
        (snap) => {
          if (!snap.exists) {
            applyLoc(null, true);
            return;
          }
          applyLoc({ id: snap.id, ...snap.data() }, false);
        },
        (err) => {
          toast(err.message || String(err), "error");
        }
      );
  }

  // renderDashboard and its helpers (renderDashboardOrdersTrend,
  // updateDashboardQuickActions, renderDashboardRecentOrders,
  // renderDashboardApprovalPreviews) moved to js/views/dashboard.js
  // (Phase 2 file-split) — exposed on window there.

  // renderOrders / renderOrdersPaginationControls moved to
  // js/views/orders.js (Phase 2 file-split) — exposed as
  // window.renderOrders / window.renderOrdersPaginationControls there.

  // renderTrips / openTripDetails / cancelTripFromRidesTab / tripDisplayNumber moved to
  // js/views/rides.js (safe-views modularization) — exposed as window.renderTrips / window.openTripDetails there.

  function renderVendors() {
    const tbody = document.querySelector("#table-vendors tbody");
    const list = cache.vendors;
    const approvalBadge = (statusRaw) => {
      const s = String(statusRaw || "").toLowerCase();
      if (s === "approved") return `<span class="badge badge-delivered">Approved</span>`;
      if (s === "rejected") return `<span class="badge badge-cancelled">Rejected</span>`;
      if (s === "pending") return `<span class="badge badge-pending">Pending</span>`;
      return `<span class="badge badge-pending">Pending</span>`;
    };
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="6"><div class="empty-state">No vendors.</div></td></tr>`
        : list
            .map((v) => {
              const approval = String(v.approvalStatus || "pending").toLowerCase();
              const isApproved = approval === "approved";
              return `<tr>
        <td data-label="ID">${escapeHtml(v.id)}</td>
        <td data-label="Name">${escapeHtml(v.name || "—")}</td>
        <td data-label="Tag">${escapeHtml(v.tag || v.category || "—")}</td>
        <td data-label="Approval">${approvalBadge(v.approvalStatus)}</td>
        <td data-label="Active">${v.active === true ? "Yes" : "No"}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-approve-vendor="${escapeHtml(v.id)}" ${isApproved ? "disabled" : ""}>Approve</button>
          <button type="button" class="btn btn-ghost btn-sm" data-reject-vendor="${escapeHtml(v.id)}">Reject</button>
          <button type="button" class="btn btn-ghost btn-sm" data-edit-vendor="${escapeHtml(v.id)}">Edit</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-vendor="${escapeHtml(v.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-approve-vendor]").forEach((btn) => {
      btn.addEventListener("click", () => approveVendor(btn.getAttribute("data-approve-vendor")));
    });
    tbody.querySelectorAll("[data-reject-vendor]").forEach((btn) => {
      btn.addEventListener("click", () => rejectVendor(btn.getAttribute("data-reject-vendor")));
    });
    tbody.querySelectorAll("[data-edit-vendor]").forEach((btn) => {
      btn.addEventListener("click", () => openVendorModal(btn.getAttribute("data-edit-vendor")));
    });
    tbody.querySelectorAll("[data-del-vendor]").forEach((btn) => {
      btn.addEventListener("click", () => deleteVendor(btn.getAttribute("data-del-vendor")));
    });
  }

  function vendorById(id) {
    if (!id) return null;
    return cache.vendors.find((v) => v.id === id) || null;
  }

  function resolveProductShopName(p) {
    const fromProduct = String(p?.storeName || p?.vendorName || "").trim();
    if (fromProduct) return fromProduct;
    const vendor = vendorById(p?.storeId);
    if (vendor?.name) return vendor.name;
    return p?.storeId ? String(p.storeId) : "—";
  }

  function productShopFilterOptions() {
    const byId = new Map();
    cache.vendors.forEach((v) => {
      if (v.id) byId.set(v.id, v.name || v.id);
    });
    cache.products.forEach((p) => {
      if (p.storeId && !byId.has(p.storeId)) {
        byId.set(p.storeId, resolveProductShopName(p));
      }
    });
    return [...byId.entries()].sort((a, b) =>
      String(a[1]).localeCompare(String(b[1]), undefined, { sensitivity: "base" })
    );
  }

  // renderProducts and its thumb/filter helpers moved to js/views/catalog.js (safe-views modularization) —
  // exposed as window.renderProducts / window.populateProductShopFilter there.

  function renderBanners() {
    const tbody = document.querySelector("#table-banners tbody");
    const list = [...cache.banners].sort((a, b) => (Number(a.order) || 0) - (Number(b.order) || 0));
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="5"><div class="empty-state">No banners.</div></td></tr>`
        : list
            .map(
              (b) => `<tr>
        <td data-label="ID">${escapeHtml(b.id)}</td>
        <td data-label="Title">${escapeHtml(b.title || "—")}</td>
        <td data-label="Order">${Number(b.order) || 0}</td>
        <td data-label="Active">${b.active === true ? "Yes" : "No"}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-edit-banner="${escapeHtml(b.id)}">Edit</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-banner="${escapeHtml(b.id)}">Delete</button>
        </td>
      </tr>`
            )
            .join("");
    tbody.querySelectorAll("[data-edit-banner]").forEach((btn) => {
      btn.addEventListener("click", () => openBannerModal(btn.getAttribute("data-edit-banner")));
    });
    tbody.querySelectorAll("[data-del-banner]").forEach((btn) => {
      btn.addEventListener("click", () => deleteBanner(btn.getAttribute("data-del-banner")));
    });
  }

  /**
   * Vendor-submitted coupons (functions/src/coupons.ts requestVendorCoupon)
   * land in this same `coupons` collection with `storeId` + `status:
   * "pending"` — this table is the only place they can be approved, since
   * firestore.rules only lets a vendor create as pending and toggle `active`,
   * never approve their own submission.
   */
  function couponStoreLabel(c) {
    if (!c.storeId) {
      return "—";
    }
    const vendor = cache.vendors.find((v) => v.id === c.storeId);
    return vendor ? vendor.name || vendor.shopName || c.storeId : c.storeId;
  }

  function couponStatusLabel(c) {
    if (!c.storeId) {
      return `<span class="badge">Platform</span>`;
    }
    const status = String(c.status || "pending").toLowerCase();
    const cls = status === "approved" ? "badge-delivered" : status === "rejected" ? "badge-cancelled" : "badge-pending";
    return `<span class="badge ${cls}">${escapeHtml(status)}</span>`;
  }

  function renderCoupons() {
    const tbody = document.querySelector("#table-coupons tbody");
    const list = [...cache.coupons];
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="11"><div class="empty-state">No coupons yet.</div></td></tr>`
        : list
            .map((c) => {
              const discountLabel =
                c.discountType === "percent"
                  ? `${Number(c.value) || 0}%${c.maxDiscountLkr != null ? ` (max ${fmtMoney(c.maxDiscountLkr)})` : ""}`
                  : fmtMoney(c.value);
              const minOrder = c.minSubtotalLkr != null ? fmtMoney(c.minSubtotalLkr) : "—";
              const expires = fmtDate(c.expiresAt);
              const maxUses = c.maxUses != null ? String(c.maxUses) : "Unlimited";
              const perCustomer = c.perCustomerLimit != null ? String(c.perCustomerLimit) : "Unlimited";
              const status = String(c.status || "").toLowerCase();
              const approvalActions =
                c.storeId && status === "pending"
                  ? `<button type="button" class="btn btn-primary btn-sm" data-approve-coupon="${escapeHtml(c.id)}">Approve</button>
                     <button type="button" class="btn btn-ghost btn-sm" data-reject-coupon="${escapeHtml(c.id)}">Reject</button>`
                  : "";
              return `<tr>
        <td data-label="Code"><code>${escapeHtml(c.id)}</code></td>
        <td data-label="Store">${escapeHtml(couponStoreLabel(c))}</td>
        <td data-label="Status">${couponStatusLabel(c)}</td>
        <td data-label="Discount">${escapeHtml(discountLabel)}</td>
        <td data-label="Min order">${escapeHtml(minOrder)}</td>
        <td data-label="Expires">${escapeHtml(expires)}</td>
        <td data-label="Max uses">${escapeHtml(maxUses)}</td>
        <td data-label="Per customer">${escapeHtml(perCustomer)}</td>
        <td data-label="Used">${Number(c.totalUsed) || 0}</td>
        <td data-label="Active"><input type="checkbox" data-toggle-coupon="${escapeHtml(c.id)}" ${c.active === true ? "checked" : ""}></td>
        <td class="row-actions" data-label="Actions">
          ${approvalActions}
          <button type="button" class="btn btn-ghost btn-sm" data-edit-coupon="${escapeHtml(c.id)}">Edit</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-coupon="${escapeHtml(c.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-edit-coupon]").forEach((btn) => {
      btn.addEventListener("click", () => openCouponModal(btn.getAttribute("data-edit-coupon")));
    });
    tbody.querySelectorAll("[data-del-coupon]").forEach((btn) => {
      btn.addEventListener("click", () => deleteCoupon(btn.getAttribute("data-del-coupon")));
    });
    tbody.querySelectorAll("[data-approve-coupon]").forEach((btn) => {
      btn.addEventListener("click", () => approveVendorCoupon(btn.getAttribute("data-approve-coupon")));
    });
    tbody.querySelectorAll("[data-reject-coupon]").forEach((btn) => {
      btn.addEventListener("click", () => rejectVendorCoupon(btn.getAttribute("data-reject-coupon")));
    });
    tbody.querySelectorAll("[data-toggle-coupon]").forEach((el) => {
      el.addEventListener("change", async (e) => {
        const id = el.getAttribute("data-toggle-coupon");
        const checked = e.target.checked;
        try {
          await db.collection(COL.coupons).doc(id).update({ active: checked });
        } catch (err) {
          e.target.checked = !checked;
          alert(err.message || String(err));
        }
      });
    });
  }

  async function approveVendorCoupon(id) {
    if (!id) return;
    try {
      await db.collection(COL.coupons).doc(id).update({
        status: "approved",
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      });
      toast("Coupon approved", "success");
      await loadCoupons();
      renderCoupons();
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  async function rejectVendorCoupon(id) {
    if (!id) return;
    try {
      await db.collection(COL.coupons).doc(id).update({
        status: "rejected",
        active: false,
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      });
      toast("Coupon rejected", "success");
      await loadCoupons();
      renderCoupons();
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  function renderOfferApprovals() {
    const tbody = document.querySelector("#table-offer-approvals tbody");
    if (!tbody) return;
    const pending = cache.offers.filter(
      (o) => String(o.status || "").toLowerCase() === "pending"
    );
    tbody.innerHTML =
      pending.length === 0
        ? `<tr><td colspan="6"><div class="empty-state">No offers waiting for approval.</div></td></tr>`
        : pending
            .map((o) => {
              const img = (o.imageUrl || "").trim();
              const thumb = img
                ? `<img src="${escapeHtml(safeUrl(img))}" alt="" style="width:48px;height:48px;object-fit:cover;border-radius:8px" />`
                : "—";
              return `<tr>
        <td data-label="Offer">
          <div style="display:flex;gap:10px;align-items:center">
            ${thumb}
            <div>
              <strong>${escapeHtml(o.title || "—")}</strong>
              <br/><small style="color:var(--muted)"><code>${escapeHtml(o.id)}</code></small>
            </div>
          </div>
        </td>
        <td data-label="Shop">${escapeHtml(o.storeName || o.storeId || "—")}<br/><small style="color:var(--muted)"><code>${escapeHtml(o.storeId || "")}</code></small></td>
        <td data-label="Price">LKR ${Number(o.priceLkr) || 0}</td>
        <td data-label="Ends">${escapeHtml(fmtTs(o.endsAt))}</td>
        <td data-label="Created">${escapeHtml(fmtTs(o.createdAt))}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-primary btn-sm" data-approve-offer="${escapeHtml(o.id)}">Approve</button>
          <button type="button" class="btn btn-ghost btn-sm" data-reject-offer="${escapeHtml(o.id)}">Reject</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-approve-offer]").forEach((btn) => {
      btn.addEventListener("click", () => approveOffer(btn.getAttribute("data-approve-offer")));
    });
    tbody.querySelectorAll("[data-reject-offer]").forEach((btn) => {
      btn.addEventListener("click", () => rejectOffer(btn.getAttribute("data-reject-offer")));
    });
  }

  function renderOffers() {
    const tbody = document.querySelector("#table-offers tbody");
    if (!tbody) return;
    const filter = (document.getElementById("offers-status-filter")?.value || "all").toLowerCase();
    let list = [...cache.offers];
    if (filter !== "all") {
      list = list.filter((o) => offerDisplayStatus(o) === filter);
    }
    list.sort((a, b) => {
      const ta = a.createdAt?.toMillis?.() || 0;
      const tb = b.createdAt?.toMillis?.() || 0;
      return tb - ta;
    });
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="7"><div class="empty-state">No offers match this filter.</div></td></tr>`
        : list
            .map((o) => {
              const status = offerDisplayStatus(o);
              const img = (o.imageUrl || "").trim();
              const thumb = img
                ? `<img src="${escapeHtml(safeUrl(img))}" alt="" style="width:44px;height:44px;object-fit:cover;border-radius:8px" />`
                : "—";
              const rejectNote =
                status === "rejected" && o.rejectionReason
                  ? `<br/><small style="color:var(--muted)">${escapeHtml(o.rejectionReason)}</small>`
                  : "";
              return `<tr>
        <td data-label="Image">${thumb}</td>
        <td data-label="Title"><strong>${escapeHtml(o.title || "—")}</strong><br/><small style="color:var(--muted)"><code>${escapeHtml(o.id)}</code></small></td>
        <td data-label="Shop">${escapeHtml(o.storeName || o.storeId || "—")}</td>
        <td data-label="Price">LKR ${Number(o.priceLkr) || 0}</td>
        <td data-label="Status"><span class="badge">${escapeHtml(status)}</span>${rejectNote}</td>
        <td data-label="Ends">${escapeHtml(fmtTs(o.endsAt))}</td>
        <td class="row-actions" data-label="Actions">
          ${
            status === "pending"
              ? `<button type="button" class="btn btn-primary btn-sm" data-approve-offer="${escapeHtml(o.id)}">Approve</button>
                 <button type="button" class="btn btn-ghost btn-sm" data-reject-offer="${escapeHtml(o.id)}">Reject</button>`
              : ""
          }
          ${
            status === "approved"
              ? `<button type="button" class="btn btn-ghost btn-sm" data-reject-offer="${escapeHtml(o.id)}">Unpublish</button>`
              : ""
          }
          <button type="button" class="btn btn-ghost btn-sm" data-del-offer="${escapeHtml(o.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-approve-offer]").forEach((btn) => {
      btn.addEventListener("click", () => approveOffer(btn.getAttribute("data-approve-offer")));
    });
    tbody.querySelectorAll("[data-reject-offer]").forEach((btn) => {
      btn.addEventListener("click", () => rejectOffer(btn.getAttribute("data-reject-offer")));
    });
    tbody.querySelectorAll("[data-del-offer]").forEach((btn) => {
      btn.addEventListener("click", () => deleteOffer(btn.getAttribute("data-del-offer")));
    });
  }

  async function approveOffer(id) {
    if (!id || !auth.currentUser) return;
    try {
      await db.collection(COL.offers).doc(id).update({
        status: "approved",
        approvedAt: firebase.firestore.FieldValue.serverTimestamp(),
        approvedBy: auth.currentUser.uid,
        rejectionReason: firebase.firestore.FieldValue.delete(),
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      });
      toast("Offer approved", "success");
      await loadOffers();
      renderOfferApprovals();
      renderOffers();
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  async function rejectOffer(id) {
    if (!id) return;
    const reason = window.prompt("Rejection reason (optional):", "") || "";
    try {
      await db.collection(COL.offers).doc(id).update({
        status: "rejected",
        rejectionReason: reason.trim() || firebase.firestore.FieldValue.delete(),
        approvedAt: firebase.firestore.FieldValue.delete(),
        approvedBy: firebase.firestore.FieldValue.delete(),
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      });
      toast("Offer rejected / unpublished", "success");
      await loadOffers();
      renderOfferApprovals();
      renderOffers();
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  async function deleteOffer(id) {
    if (!id) return;
    if (!window.confirm("Delete this offer permanently? Sale history will be lost.")) return;
    try {
      await db.collection(COL.offers).doc(id).delete();
      toast("Offer deleted", "success");
      await loadOffers();
      renderOfferApprovals();
      renderOffers();
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  function renderShopCategories() {
    const tbody = document.querySelector("#table-shop-categories tbody");
    if (!tbody) return;
    const list = [...cache.shopCategories].sort(
      (a, b) => (Number(a.order) || 0) - (Number(b.order) || 0)
    );
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="5"><div class="empty-state">No categories. Add Food / Grocery first, then shop types.</div></td></tr>`
        : list
            .map((c) => {
              const active = c.active !== false;
              const isGrocery = c.isGrocery === true;
              return `<tr>
        <td data-label="Label">${escapeHtml(c.label || "—")}</td>
        <td data-label="Order">${Number(c.order) || 0}</td>
        <td data-label="Active"><label style="display:flex;align-items:center;gap:6px;cursor:pointer"><input type="checkbox" data-shop-category-active="${escapeHtml(c.id)}" ${active ? "checked" : ""} /> <span>${active ? "Shown" : "Hidden"}</span></label></td>
        <td data-label="Grocery"><label style="display:flex;align-items:center;gap:6px;cursor:pointer"><input type="checkbox" data-shop-category-grocery="${escapeHtml(c.id)}" ${isGrocery ? "checked" : ""} /> <span>${isGrocery ? "Grocery" : "Food"}</span></label></td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-del-shop-category="${escapeHtml(c.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-shop-category-active]").forEach((input) => {
      input.addEventListener("change", async (e) => {
        const id = e.target.getAttribute("data-shop-category-active");
        const span = e.target.closest("label")?.querySelector("span");
        try {
          await db.collection(COL.shopCategories).doc(id).update({ active: !!e.target.checked });
          if (span) span.textContent = e.target.checked ? "Shown" : "Hidden";
          await loadShopCategories();
          fillShopTypeCategorySelect();
        } catch (err) {
          alert(err.message || String(err));
          e.target.checked = !e.target.checked;
        }
      });
    });
    tbody.querySelectorAll("[data-shop-category-grocery]").forEach((input) => {
      input.addEventListener("change", async (e) => {
        const id = e.target.getAttribute("data-shop-category-grocery");
        const span = e.target.closest("label")?.querySelector("span");
        try {
          await db.collection(COL.shopCategories).doc(id).update({ isGrocery: !!e.target.checked });
          if (span) span.textContent = e.target.checked ? "Grocery" : "Food";
          await loadShopCategories();
        } catch (err) {
          alert(err.message || String(err));
          e.target.checked = !e.target.checked;
        }
      });
    });
    tbody.querySelectorAll("[data-del-shop-category]").forEach((btn) => {
      btn.addEventListener("click", () => deleteShopCategory(btn.getAttribute("data-del-shop-category")));
    });
    fillShopTypeCategorySelect();
  }

  function renderShopTypes() {
    const tbody = document.querySelector("#table-shop-types tbody");
    if (!tbody) return;
    fillShopTypeCategorySelect();
    const list = [...cache.shopTypes].sort((a, b) => {
      const ac = shopCategoryLabelById(a.categoryId);
      const bc = shopCategoryLabelById(b.categoryId);
      if (ac !== bc) {
        return ac.localeCompare(bc);
      }
      return (Number(a.order) || 0) - (Number(b.order) || 0);
    });
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="5"><div class="empty-state">No shop types. Choose a category and add labels (e.g. Restaurant).</div></td></tr>`
        : list
            .map((t) => {
              const active = t.active !== false;
              return `<tr>
        <td data-label="Category">${escapeHtml(shopCategoryLabelById(t.categoryId))}</td>
        <td data-label="Label">${escapeHtml(t.label || "—")}</td>
        <td data-label="Order">${Number(t.order) || 0}</td>
        <td data-label="Active"><label style="display:flex;align-items:center;gap:6px;cursor:pointer"><input type="checkbox" data-shop-type-active="${escapeHtml(t.id)}" ${active ? "checked" : ""} /> <span>${active ? "Shown" : "Hidden"}</span></label></td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-del-shop-type="${escapeHtml(t.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-shop-type-active]").forEach((input) => {
      input.addEventListener("change", async (e) => {
        const id = e.target.getAttribute("data-shop-type-active");
        const span = e.target.closest("label")?.querySelector("span");
        try {
          await db.collection(COL.shopTypes).doc(id).update({ active: !!e.target.checked });
          if (span) span.textContent = e.target.checked ? "Shown" : "Hidden";
        } catch (err) {
          alert(err.message || String(err));
          e.target.checked = !e.target.checked;
        }
      });
    });
    tbody.querySelectorAll("[data-del-shop-type]").forEach((btn) => {
      btn.addEventListener("click", () => deleteShopType(btn.getAttribute("data-del-shop-type")));
    });
  }

  const DEFAULT_GROCERY_AISLES = [
    "Fresh Produce",
    "Dairy",
    "Bakery",
    "Beverages",
    "Snacks",
    "Household",
    "Personal Care",
    "Other",
  ];

  function renderGroceryAisles() {
    const tbody = document.querySelector("#table-grocery-aisles tbody");
    if (!tbody) return;
    const list = [...cache.groceryAisles].sort(
      (a, b) => (Number(a.order) || 0) - (Number(b.order) || 0)
    );
    const seedBtn = document.getElementById("btn-seed-grocery-aisles");
    if (seedBtn) seedBtn.hidden = list.length > 0;
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="4"><div class="empty-state">No aisles yet. Add labels or click <strong>Seed defaults</strong>.</div></td></tr>`
        : list
            .map((a) => {
              const active = a.active !== false;
              return `<tr>
        <td data-label="Label">${escapeHtml(a.label || "—")}</td>
        <td data-label="Order">${Number(a.order) || 0}</td>
        <td data-label="Active"><label style="display:flex;align-items:center;gap:6px;cursor:pointer"><input type="checkbox" data-grocery-aisle-active="${escapeHtml(a.id)}" ${active ? "checked" : ""} /> <span>${active ? "Shown" : "Hidden"}</span></label></td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-edit-grocery-aisle="${escapeHtml(a.id)}">Edit</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-grocery-aisle="${escapeHtml(a.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-grocery-aisle-active]").forEach((input) => {
      input.addEventListener("change", async (e) => {
        const id = e.target.getAttribute("data-grocery-aisle-active");
        const row = cache.groceryAisles.find((x) => x.id === id);
        const span = e.target.closest("label")?.querySelector("span");
        try {
          await db.collection(COL.groceryAisles).doc(id).update({
            label: String(row?.label || "").trim() || "Aisle",
            order: Number(row?.order) || 0,
            active: !!e.target.checked,
          });
          if (span) span.textContent = e.target.checked ? "Shown" : "Hidden";
          await loadGroceryAisles();
        } catch (err) {
          alert(err.message || String(err));
          e.target.checked = !e.target.checked;
        }
      });
    });
    tbody.querySelectorAll("[data-edit-grocery-aisle]").forEach((btn) => {
      btn.addEventListener("click", () => editGroceryAisle(btn.getAttribute("data-edit-grocery-aisle")));
    });
    tbody.querySelectorAll("[data-del-grocery-aisle]").forEach((btn) => {
      btn.addEventListener("click", () => deleteGroceryAisle(btn.getAttribute("data-del-grocery-aisle")));
    });
  }

  // renderShopApprovals moved to js/views/shop-approvals.js, renderJobApprovals
  // to js/views/job-approvals.js (Phase 2 file-split) — exposed as
  // window.renderShopApprovals / window.renderJobApprovals there.

  function renderPublishedJobs() {
    const tbody = document.querySelector("#table-jobs-published tbody");
    if (!tbody) return;
    const list = cache.jobs.filter(
      (j) => String(j.status || "").toLowerCase() !== "pending"
    );
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="8"><div class="empty-state">No published jobs yet. Use <strong>+ Add job</strong> above.</div></td></tr>`
        : list
            .map((j) => {
              const n = countJobApplications(j.id);
              const booked = applicationsForJob(j.id).filter(
                (a) => String(a.status || "").toLowerCase() === "booked"
              ).length;
              const applicantLabel =
                n === 0
                  ? "—"
                  : booked > 0
                    ? `${n} <span class="muted-inline">(${booked} booked)</span>`
                    : String(n);
              return `<tr>
        <td data-label="Title"><strong>${escapeHtml(j.title || "—")}</strong></td>
        <td data-label="Company">${escapeHtml(j.companyName || "—")}</td>
        <td data-label="Salary">${escapeHtml(j.salary || "—")}</td>
        <td data-label="Workers">${jobLaborLimit(j)} workers</td>
        <td data-label="Status"><span class="badge ${j.status === "active" ? "badge-delivered" : "badge-pending"}">${escapeHtml(j.status || "—")}</span></td>
        <td data-label="Applicants">${applicantLabel}</td>
        <td data-label="Posted">${escapeHtml(fmtTs(j.createdAt))}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-primary btn-sm" data-job-apps="${escapeHtml(j.id)}">Applications${n > 0 ? ` (${n})` : ""}</button>
          <button type="button" class="btn btn-ghost btn-sm" data-edit-job="${escapeHtml(j.id)}">Edit</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-job="${escapeHtml(j.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-job-apps]").forEach((btn) => {
      btn.addEventListener("click", () => openJobApplicationsModal(btn.getAttribute("data-job-apps")));
    });
    tbody.querySelectorAll("[data-edit-job]").forEach((btn) => {
      btn.addEventListener("click", () => openJobModal(btn.getAttribute("data-edit-job")));
    });
    tbody.querySelectorAll("[data-del-job]").forEach((btn) => {
      btn.addEventListener("click", () => deleteJob(btn.getAttribute("data-del-job")));
    });
  }

  function renderJobReports() {
    const tbody = document.querySelector("#table-job-reports tbody");
    if (!tbody) return;
    const list = cache.jobReports;
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="5"><div class="empty-state">No reported jobs.</div></td></tr>`
        : list
            .map((r) => {
              const job = cache.jobs.find((x) => x.id === r.jobId);
              return `<tr>
        <td data-label="Job"><strong>${escapeHtml(job ? job.title : r.jobId || "—")}</strong></td>
        <td data-label="Reason">${escapeHtml(r.reason || "—")}</td>
        <td data-label="Reported by">${escapeHtml(r.reporterId || "—")}</td>
        <td data-label="Reported">${escapeHtml(fmtTs(r.createdAt))}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-dismiss-job-report="${escapeHtml(r.id)}">Dismiss</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-dismiss-job-report]").forEach((btn) => {
      btn.addEventListener("click", () => dismissJobReport(btn.getAttribute("data-dismiss-job-report")));
    });
  }

  async function dismissJobReport(id) {
    if (!id) return;
    try {
      await db.collection(COL.jobReports).doc(id).delete();
      cache.jobReports = cache.jobReports.filter((r) => r.id !== id);
      renderJobReports();
      toast("Report dismissed.", "success");
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  function renderJobApplicationRow(app, jobId) {
    const status = String(app.status || "submitted").toLowerCase();
    const cv = app.cvUrl
      ? `<a href="${escapeHtml(safeUrl(app.cvUrl))}" target="_blank" rel="noopener">CV</a>`
      : "";
    const bio = app.bio ? `<p class="app-bio">${escapeHtml(app.bio)}</p>` : "";
    const slotsOpen = canBookMoreForJob(jobId);
    const actions =
      status === "booked" || status === "rejected"
        ? ""
        : `<div class="row-actions" style="margin-top: 0.5rem; flex-wrap: wrap">
          ${status !== "shortlisted" ? `<button type="button" class="btn btn-ghost btn-sm" data-app-status="shortlisted" data-app-id="${escapeHtml(app.id)}">Shortlist</button>` : ""}
          <button type="button" class="btn btn-primary btn-sm" data-app-status="booked" data-app-id="${escapeHtml(app.id)}" ${slotsOpen ? "" : "disabled"}>${slotsOpen ? "Book" : "Slots full"}</button>
          <button type="button" class="btn btn-ghost btn-sm" data-app-status="rejected" data-app-id="${escapeHtml(app.id)}">Reject</button>
        </div>`;
    return `<div class="job-app-card">
      <div class="job-app-card-head">
        <strong>${escapeHtml(app.applicantName || "—")}</strong>
        ${jobApplicationStatusBadge(status)}
      </div>
      <div class="job-app-meta">
        <span>Phone: <a href="tel:${escapeHtml(String(app.applicantPhone || "").replace(/\s/g, ""))}">${escapeHtml(app.applicantPhone || "—")}</a></span>
        <span>Applied: ${escapeHtml(fmtTs(app.appliedAt))}</span>
        ${app.bookedAt ? `<span>Booked: ${escapeHtml(fmtTs(app.bookedAt))}</span>` : ""}
        ${cv ? `<span>${cv}</span>` : ""}
      </div>
      ${bio}
      ${actions}
    </div>`;
  }

  function jobApplicationsModalHtml(job, apps) {
    const submitted = apps.filter((a) => String(a.status || "").toLowerCase() === "submitted");
    const shortlisted = apps.filter((a) => String(a.status || "").toLowerCase() === "shortlisted");
    const booked = apps.filter((a) => String(a.status || "").toLowerCase() === "booked");
    const rejected = apps.filter((a) => String(a.status || "").toLowerCase() === "rejected");
    const limit = jobLaborLimit(job);
    const slotsLabel = `${booked.length} / ${limit} booked`;
    const row = (list) => list.map((a) => renderJobApplicationRow(a, job.id)).join("");
    const sections = [];
    if (booked.length) {
      sections.push(`<h4 class="app-section-title">Booked (${booked.length})</h4>${row(booked)}`);
    }
    if (shortlisted.length) {
      sections.push(
        `<h4 class="app-section-title">Shortlisted (${shortlisted.length})</h4>${row(shortlisted)}`
      );
    }
    if (submitted.length) {
      sections.push(
        `<h4 class="app-section-title">New applications (${submitted.length})</h4>${row(submitted)}`
      );
    }
    if (rejected.length) {
      sections.push(
        `<h4 class="app-section-title">Rejected (${rejected.length})</h4>${row(rejected)}`
      );
    }
    const body =
      apps.length === 0
        ? `<div class="empty-state">No applications yet for this job.</div>`
        : sections.join("");
    return `<p style="color: var(--muted); margin-top: 0">${escapeHtml(job.companyName || "")} · ${escapeHtml(job.location || "")}</p>
      <p style="margin: 8px 0 12px"><strong>${escapeHtml(slotsLabel)}</strong> · max ${limit} worker${limit === 1 ? "" : "s"}</p>
      <div id="job-apps-modal-list">${body}</div>`;
  }

  async function openJobApplicationsModal(jobId) {
    const job = cache.jobs.find((x) => x.id === jobId);
    if (!job || !db) return;
    try {
      const snap = await db
        .collection(COL.jobApplications)
        .where("jobId", "==", jobId)
        .orderBy("appliedAt", "desc")
        .get(FS_GET_SERVER);
      const fresh = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      cache.jobApplications = cache.jobApplications
        .filter((a) => String(a.jobId || "") !== String(jobId))
        .concat(fresh);
    } catch (_) {
      const snap = await db
        .collection(COL.jobApplications)
        .where("jobId", "==", jobId)
        .get(FS_GET_SERVER);
      const fresh = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      cache.jobApplications = cache.jobApplications
        .filter((a) => String(a.jobId || "") !== String(jobId))
        .concat(fresh);
    }
    const apps = applicationsForJob(jobId);
    openModal(
      `Applications — ${job.title || "Job"}`,
      jobApplicationsModalHtml(job, apps),
      "job-applications",
      jobId
    );
    modalSave.style.display = "none";
  }

  async function refreshJobApplicationsModal(jobId) {
    if (!jobId || modalMode !== "job-applications" || modalEditId !== jobId) return;
    const job = cache.jobs.find((x) => x.id === jobId);
    if (!job) return;
    const apps = applicationsForJob(jobId);
    modalBody.innerHTML = jobApplicationsModalHtml(job, apps);
    modalSave.style.display = "none";
  }

  async function updateJobApplicationStatus(applicationId, status) {
    if (!applicationId || !status || !db) return;
    if (status === "booked") {
      const appDoc = await db.collection(COL.jobApplications).doc(applicationId).get(FS_GET_SERVER);
      if (!appDoc.exists) throw new Error("Application not found.");
      const app = appDoc.data();
      const current = String(app.status || "").toLowerCase();
      if (current !== "booked") {
        const jobId = app.jobId;
        const job = cache.jobs.find((x) => x.id === jobId);
        if (!job) {
          const jobSnap = await db.collection(COL.jobs).doc(jobId).get(FS_GET_SERVER);
          if (!jobSnap.exists) throw new Error("Job not found.");
          const limit = jobLaborLimit(jobSnap.data());
          const booked = countBookedForJob(jobId);
          if (booked >= limit) {
            throw new Error(`All ${limit} worker slot${limit === 1 ? "" : "s"} are already booked.`);
          }
        } else {
          const limit = jobLaborLimit(job);
          const booked = countBookedForJob(jobId);
          if (booked >= limit) {
            throw new Error(`All ${limit} worker slot${limit === 1 ? "" : "s"} are already booked.`);
          }
        }
      }
    }
    const patch = {
      status,
      updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
    };
    if (status === "booked") {
      patch.bookedAt = firebase.firestore.FieldValue.serverTimestamp();
    }
    await db.collection(COL.jobApplications).doc(applicationId).update(patch);
    const idx = cache.jobApplications.findIndex((a) => a.id === applicationId);
    if (idx >= 0) {
      cache.jobApplications[idx] = { ...cache.jobApplications[idx], status };
      if (status === "booked") {
        cache.jobApplications[idx].bookedAt = { seconds: Math.floor(Date.now() / 1000) };
      }
    }
  }

  function jobCategoryOptions(selected) {
    const sel = String(selected || "");
    return JOB_CATEGORIES.map(
      (c) =>
        `<option value="${escapeHtml(c)}" ${sel === c ? "selected" : ""}>${escapeHtml(c)}</option>`
    ).join("");
  }

  function jobTypeOptions(selected) {
    const sel = String(selected || "");
    return JOB_TYPES.map(
      (t) =>
        `<option value="${escapeHtml(t)}" ${sel === t ? "selected" : ""}>${escapeHtml(t)}</option>`
    ).join("");
  }

  function openJobModal(id) {
    const j = id ? cache.jobs.find((x) => x.id === id) : null;
    const status = j ? String(j.status || "active").toLowerCase() : "active";
    const counter = (fid, max, val) =>
      `<span class="bn-count" data-count-for="${fid}">${String(val || "").length}/${max}</span>`;
    const toggle = (fid, on, title, hint) =>
      `<label class="jb-toggle"><input type="checkbox" id="${fid}" ${on ? "checked" : ""}><span class="jb-toggle__sw"></span><span class="jb-toggle__txt"><strong>${title}</strong><small>${hint}</small></span></label>`;
    openModal(
      id ? "Edit job" : "Add job",
      `<div class="bn jb">
        <div class="bn-side">
          <div class="bn-side__sticky">
            <div class="bn-side__label">Live preview · jobs list in app</div>
            <div id="jb-preview" class="jb-card"></div>
            <p class="bn-side__hint">Fields marked <strong>*</strong> are required. Active jobs show in the app right away.</p>
            <div class="bn-status">
              <label class="bn-switch"><input type="checkbox" id="f-j-status-toggle" ${status === "pending" ? "" : "checked"}><span></span><b id="jb-status-txt">${status === "pending" ? "Pending approval" : "Live in app"}</b></label>
              <select id="f-j-status" hidden>
                <option value="active" ${status === "active" ? "selected" : ""}>active</option>
                <option value="pending" ${status === "pending" ? "selected" : ""}>pending</option>
              </select>
            </div>
          </div>
        </div>

        <div class="bn-form">
          <fieldset class="bn-sec">
            <legend>Job</legend>
            <div class="form-group"><label for="f-j-title">Job title * ${counter("f-j-title", 120, j?.title)}</label><input type="text" id="f-j-title" maxlength="120" value="${escapeHtml(j?.title || "")}" placeholder="e.g. Delivery helper" required></div>
            <div class="form-group"><label for="f-j-company">Company / employer *</label><input type="text" id="f-j-company" value="${escapeHtml(j?.companyName || "")}" placeholder="Business name" required></div>
            <div class="bn-row">
              <div class="form-group"><label for="f-j-cat">Category</label><select id="f-j-cat">${jobCategoryOptions(j?.category)}</select></div>
              <div class="form-group"><label for="f-j-type">Job type</label><select id="f-j-type">${jobTypeOptions(j?.type)}</select></div>
            </div>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>Pay & openings</legend>
            <div class="bn-row">
              <div class="form-group"><label for="f-j-salary">Salary / rate *</label><input type="text" id="f-j-salary" placeholder="e.g. LKR 25,000 / month" value="${escapeHtml(j?.salary || "")}" required></div>
              <div class="form-group"><label for="f-j-labor">Workers needed *</label>
                <div class="jb-step"><button type="button" data-jb-step="-1" aria-label="Fewer">−</button><input type="number" id="f-j-labor" min="1" max="99" value="${jobLaborLimit(j)}" required><button type="button" data-jb-step="1" aria-label="More">+</button></div>
              </div>
            </div>
            <p class="jb-hint">Workers needed = how many applicants you can book for this job.</p>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>Location & details</legend>
            <div class="form-group"><label for="f-j-loc">Location *</label><input type="text" id="f-j-loc" value="${escapeHtml(j?.location || "")}" placeholder="e.g. Colombo 05" required></div>
            ${toggle("f-j-remote", j?.remote, "Remote job", "Can be done from anywhere")}
            <div class="form-group"><label for="f-j-desc">Description * <em id="jb-desc-min">min 10 chars</em> ${counter("f-j-desc", 2000, j?.description)}</label><textarea id="f-j-desc" rows="5" maxlength="2000" placeholder="Duties, hours, requirements…" required>${escapeHtml(j?.description || "")}</textarea></div>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>Contact</legend>
            <div class="bn-row">
              <div class="form-group"><label for="f-j-phone">Contact phone *</label><input type="tel" id="f-j-phone" value="${escapeHtml(j?.contactPhone || "")}" placeholder="07X XXX XXXX" required></div>
              <div class="form-group"><label for="f-j-wa">WhatsApp <em>optional</em></label><input type="tel" id="f-j-wa" value="${escapeHtml(j?.whatsapp || "")}" placeholder="Same as phone if blank"></div>
            </div>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>Badges</legend>
            ${toggle("f-j-urgent", j?.urgent, "Urgent hiring", "Shows a red Urgent tag")}
            ${toggle("f-j-verified", j?.verified !== false, "Verified employer", "Shows a verified tick next to the company")}
          </fieldset>
        </div>
      </div>`,
      "job",
      id || null
    );
    modalSave.style.display = "inline-flex";
    {
      const $ = (x) => document.getElementById(x);
      const v = (x) => ($(x)?.value || "").trim();
      const draw = () => {
        const tags = [
          $("f-j-urgent").checked ? `<span class="jb-tag jb-tag--urgent">Urgent</span>` : "",
          `<span class="jb-tag">${escapeHtml(v("f-j-type") || "Job")}</span>`,
          $("f-j-remote").checked ? `<span class="jb-tag">Remote</span>` : "",
        ].join("");
        const n = parseInt(v("f-j-labor"), 10) || 1;
        $("jb-preview").innerHTML = `
          <div class="jb-card__top">${tags}</div>
          <div class="jb-card__title">${escapeHtml(v("f-j-title") || "Job title")}</div>
          <div class="jb-card__co">${escapeHtml(v("f-j-company") || "Company")}${$("f-j-verified").checked ? ' <span class="jb-tick" title="Verified">✔</span>' : ""}</div>
          <div class="jb-card__meta"><span>📍 ${escapeHtml(v("f-j-loc") || "Location")}</span><span>👥 ${n} needed</span></div>
          <div class="jb-card__pay">${escapeHtml(v("f-j-salary") || "Salary")}</div>
          <p class="jb-card__desc">${escapeHtml(v("f-j-desc") || "Description shows here.")}</p>`;
        const len = v("f-j-desc").length;
        $("jb-desc-min").classList.toggle("is-bad", len > 0 && len < 10);
        modalBody.querySelectorAll("[data-count-for]").forEach((c) => {
          const f = $(c.getAttribute("data-count-for"));
          if (f) c.textContent = `${f.value.length}/${f.maxLength}`;
        });
      };
      modalBody.querySelectorAll("input, textarea, select").forEach((el) => {
        el.addEventListener("input", draw);
        el.addEventListener("change", draw);
      });
      modalBody.querySelectorAll("[data-jb-step]").forEach((b) =>
        b.addEventListener("click", () => {
          const f = $("f-j-labor");
          f.value = Math.min(99, Math.max(1, (parseInt(f.value, 10) || 1) + Number(b.getAttribute("data-jb-step"))));
          draw();
        })
      );
      const st = $("f-j-status-toggle");
      st.addEventListener("change", () => {
        $("f-j-status").value = st.checked ? "active" : "pending";
        $("jb-status-txt").textContent = st.checked ? "Live in app" : "Pending approval";
      });
      draw();
    }
  }

  // renderRiderApprovals moved to js/views/rider-approvals.js (Phase 2
  // file-split) — exposed as window.renderRiderApprovals there.

  function renderRiders() {
    const tbody = document.querySelector("#table-riders tbody");
    const list = cache.riders;
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="7"><div class="empty-state">No riders.</div></td></tr>`
        : list
            .map((r) => {
              const name = riderDisplayName(r);
              const phone = r.phoneNumber || r.phone || "—";
              const approval = riderRegistrationStatus(r);
              const isApproved = approval === "approved" || approval === "active";
              return `<tr class="rider-row" tabindex="0" data-view-rider="${escapeHtml(r.id)}" aria-label="View rider details">
        <td data-label="Name">${escapeHtml(name)}</td>
        <td data-label="Phone">${escapeHtml(phone)}</td>
        <td data-label="Vehicle">${escapeHtml(riderVehicleLabel(r))}</td>
        <td data-label="Status">${riderStatusBadge(r.status)}</td>
        <td data-label="Online">${r.online === true ? "Yes" : "No"}</td>
        <td data-label="Cash in hand">${riderCashCell(r)}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-approve-rider="${escapeHtml(r.id)}" ${isApproved ? "disabled" : ""}>Approve</button>
          <button type="button" class="btn btn-ghost btn-sm" data-reject-rider="${escapeHtml(r.id)}">Reject</button>
          <button type="button" class="btn btn-ghost btn-sm" data-edit-rider="${escapeHtml(r.id)}">Edit</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-rider="${escapeHtml(r.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    bindRiderRowOpen(tbody);
    tbody.querySelectorAll("[data-approve-rider]").forEach((btn) => {
      btn.addEventListener("click", () => approveRider(btn.getAttribute("data-approve-rider")).catch((e) => toast(e.message || "Could not approve the rider.", "error")));
    });
    tbody.querySelectorAll("[data-reject-rider]").forEach((btn) => {
      btn.addEventListener("click", () => rejectRider(btn.getAttribute("data-reject-rider")));
    });
    tbody.querySelectorAll("[data-edit-rider]").forEach((btn) => {
      btn.addEventListener("click", () => openRiderModal(btn.getAttribute("data-edit-rider")));
    });
    tbody.querySelectorAll("[data-del-rider]").forEach((btn) => {
      btn.addEventListener("click", () => deleteRider(btn.getAttribute("data-del-rider")));
    });
  }

  function renderCustomers() {
    const tbody = document.querySelector("#table-customers tbody");
    const q = (document.getElementById("filter-customers")?.value || "").trim().toLowerCase();
    const roleFilter = (document.getElementById("filter-customer-role")?.value || "").trim().toLowerCase();
    const all = [...cache.customers].sort((a, b) => {
      const ta = a.createdAt?.seconds || 0;
      const tb = b.createdAt?.seconds || 0;
      if (ta !== tb) return tb - ta;
      return customerDisplayName(a).localeCompare(customerDisplayName(b));
    });
    const total = all.length;
    const customerN = all.filter((u) => customerRole(u) === "customer").length;
    const staffN = all.filter((u) => ["vendor", "admin"].includes(customerRole(u))).length;
    const phoneN = all.filter((u) => customerPhone(u)).length;
    const setText = (id, value) => {
      const el = document.getElementById(id);
      if (el) el.textContent = String(value);
    };
    setText("customer-stat-total", total);
    setText("customer-stat-customers", customerN);
    setText("customer-stat-staff", staffN);
    setText("customer-stat-phone", phoneN);

    let list = all;
    if (roleFilter) list = list.filter((u) => customerRole(u) === roleFilter);
    if (q) {
      list = list.filter((u) => {
        const hay = [
          customerDisplayName(u),
          customerPhone(u),
          customerEmail(u),
          customerRole(u),
          u.id,
          u.uid,
        ]
          .join(" ")
          .toLowerCase();
        return hay.includes(q);
      });
    }
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="6"><div class="empty-state">No customer profiles.</div></td></tr>`
        : list
            .map(
              (u) => `<tr>
        <td data-label="Customer">
          <div class="customer-cell">
            <div class="customer-avatar">${escapeHtml(customerInitials(u))}</div>
            <div>
              <strong>${escapeHtml(customerDisplayName(u))}</strong>
              <small>${escapeHtml(customerOrderCount(u.id))} orders loaded</small>
            </div>
          </div>
        </td>
        <td data-label="Contact">
          <div class="customer-contact">
            <strong>${escapeHtml(customerPhone(u) || "No phone")}</strong>
            <small>${escapeHtml(customerEmail(u) || "No email")}</small>
          </div>
        </td>
        <td data-label="Role">${customerRoleBadge(u.role)}</td>
        <td data-label="Job credits"><strong>${escapeHtml(String(jobPostCreditsOf(u)))}</strong></td>
        <td data-label="Joined">${escapeHtml(fmtTs(u.createdAt))}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-view-customer="${escapeHtml(u.id)}">View</button>
          <button type="button" class="btn btn-primary btn-sm" data-grant-credits="${escapeHtml(u.id)}">Grant credits</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-customer="${escapeHtml(u.id)}">Delete</button>
        </td>
      </tr>`
            )
            .join("");
    tbody.querySelectorAll("[data-view-customer]").forEach((btn) => {
      btn.addEventListener("click", () => openCustomerView(btn.getAttribute("data-view-customer")));
    });
    tbody.querySelectorAll("[data-grant-credits]").forEach((btn) => {
      btn.addEventListener("click", () => promptGrantJobCredits(btn.getAttribute("data-grant-credits")));
    });
    tbody.querySelectorAll("[data-del-customer]").forEach((btn) => {
      btn.addEventListener("click", () => deleteCustomer(btn.getAttribute("data-del-customer")));
    });
  }

  function jobPostCreditsOf(u) {
    const n = Number(u?.jobPostCredits);
    return Number.isFinite(n) && n > 0 ? Math.floor(n) : 0;
  }

  async function promptGrantJobCredits(uid) {
    if (!uid || !auth.currentUser) return;
    const u = cache.customers.find((x) => x.id === uid);
    const current = jobPostCreditsOf(u);
    const name = u ? customerDisplayName(u) : uid;
    const raw = window.prompt(
      `Grant job post credits to ${name}\nCurrent credits: ${current}\nEnter amount to add (1, 5, 10, or 20):`,
      "5"
    );
    if (raw == null) return;
    const amount = Number(String(raw).trim());
    if (![1, 5, 10, 20].includes(amount)) {
      toast("Choose 1, 5, 10, or 20 credits.", "warning");
      return;
    }
    try {
      await db.collection(COL.customers).doc(uid).set(
        {
          jobPostCredits: firebase.firestore.FieldValue.increment(amount),
          jobPostCreditsUpdatedAt: firebase.firestore.FieldValue.serverTimestamp(),
          jobPostCreditsUpdatedBy: auth.currentUser.uid,
          updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
      toast(`Granted ${amount} job credit(s).`, "success");
      await loadCustomers();
      if (currentView === "customers") renderCustomers();
    } catch (err) {
      console.error(err);
      toast(err?.message || "Could not grant credits.", "error");
    }
  }

  function openCustomerView(uid) {
    const u = cache.customers.find((x) => x.id === uid);
    if (!u) return;
    const name = customerDisplayName(u);
    const phone = customerPhone(u);
    const email = customerEmail(u);
    const role = customerRole(u);
    const allOrders = cache.orders.filter((o) => String(o.customerId || "").trim() === uid);
    const orders = allOrders.slice(0, 6);
    const deliveredOrders = allOrders.filter((o) => ["delivered", "completed"].includes(String(o.status || "").toLowerCase()));
    const spent = deliveredOrders.reduce((sum, o) => sum + (Number(o.total) || 0), 0);
    const lastOrder = allOrders[0];
    const recentOrders =
      orders.length === 0
        ? `<div class="customer-profile-empty">No orders loaded for this customer yet.</div>`
        : orders
            .map(
              (o) => `<div class="customer-timeline-item">
                <div class="customer-timeline-dot"></div>
                <div class="customer-timeline-card">
                  <div>
                    <strong>${escapeHtml(orderDisplayNumber(o))}</strong>
                    <small>${escapeHtml(shopDisplayName(o))} · ${escapeHtml(fmtTs(o.createdAt))}</small>
                  </div>
                  <div class="customer-timeline-meta">
                    <span class="badge ${badgeClass(o.status)}">${escapeHtml(statusLabel(o.status))}</span>
                    <strong>${fmtMoney(o.total)}</strong>
                  </div>
                </div>
              </div>`
            )
            .join("");
    const json = JSON.stringify(u, null, 2);
    openModal(
      "Customer profile",
      `<div class="customer-profile">
        <div class="customer-profile-cover">
          <div class="customer-profile-cover__main">
            ${customerAvatarHtml(u, "customer-avatar--xl")}
            <div>
              <div class="customer-profile-role">${customerRoleBadge(role)}</div>
              <h4>${escapeHtml(name)}</h4>
              <p>${escapeHtml(email || "No email")} ${phone ? `· ${escapeHtml(phone)}` : ""}</p>
            </div>
          </div>
          <div class="customer-profile-cover__stat">
            <span>Total spent</span>
            <strong>${fmtMoney(spent)}</strong>
          </div>
        </div>

        <div class="customer-profile-metrics">
          <div><span>Loaded orders</span><strong>${escapeHtml(String(allOrders.length))}</strong></div>
          <div><span>Delivered</span><strong>${escapeHtml(String(deliveredOrders.length))}</strong></div>
          <div><span>Job credits</span><strong>${escapeHtml(String(jobPostCreditsOf(u)))}</strong></div>
          <div><span>Last order</span><strong>${escapeHtml(lastOrder ? fmtTs(lastOrder.createdAt) : "—")}</strong></div>
        </div>

        <div class="customer-profile-page">
          <div class="customer-profile-main">
            <section class="customer-profile-section customer-profile-section--contact">
              <h5>Contact</h5>
              <div class="customer-contact-grid">
                <div class="customer-contact-card">
                  <span>Phone</span>
                  <strong>${escapeHtml(phone || "Not added")}</strong>
                </div>
                <div class="customer-contact-card">
                  <span>Email</span>
                  <strong>${escapeHtml(email || "Not added")}</strong>
                </div>
              </div>
            </section>

            <section class="customer-profile-section">
              <h5>Recent activity</h5>
              <div class="customer-timeline">${recentOrders}</div>
            </section>
          </div>

          <aside class="customer-profile-side">
            <section class="customer-profile-section">
              <h5>Account</h5>
              ${orderDetailLine("Role", role)}
              ${orderDetailLine("Job credits", String(jobPostCreditsOf(u)))}
              ${orderDetailLine("Joined", fmtTs(u.createdAt))}
              ${orderDetailLine("Updated", fmtTs(u.updatedAt))}
              ${orderDetailLine("Profile ID", u.id)}
            </section>

            <section class="customer-profile-section">
              <h5>Job membership</h5>
              <p class="customer-profile-note">Grant job post credits after offline payment. Each posted job uses 1 credit.</p>
              <div class="row-actions" style="margin-top:8px;flex-wrap:wrap;gap:6px">
                <button type="button" class="btn btn-primary btn-sm" data-grant-credits-modal="${escapeHtml(u.id)}">Grant credits</button>
              </div>
            </section>
          </aside>
        </div>

        <details class="customer-profile-raw">
          <summary>Technical profile data</summary>
          <pre>${escapeHtml(json)}</pre>
        </details>
      </div>`,
      "customer-profile",
      null
    );
    modalSave.style.display = "none";
    document.querySelectorAll("[data-grant-credits-modal]").forEach((btn) => {
      btn.addEventListener("click", () => promptGrantJobCredits(btn.getAttribute("data-grant-credits-modal")));
    });
  }

  // openOrderDetails / openOrderEdit / openOrderCreate moved to
  // js/views/orders.js (Phase 2 file-split) — exposed as
  // window.openOrderDetails / window.openOrderEdit / window.openOrderCreate
  // there.

  function openVendorModal(id) {
    const v = id ? cache.vendors.find((x) => x.id === id) : null;
    let lat = "";
    let lng = "";
    if (v && v.location && typeof v.location.latitude === "number") {
      lat = v.location.latitude;
      lng = v.location.longitude;
    } else if (v) {
      lat = v.latitude != null ? v.latitude : "";
      lng = v.longitude != null ? v.longitude : "";
    }
    openModal(
      id ? "Edit vendor" : "New vendor",
      `<div class="form-group"><label>Name</label><input type="text" id="f-v-name" value="${escapeHtml(v?.name || "")}" required></div>
      <div class="form-group"><label>Tag / category</label><input type="text" id="f-v-tag" value="${escapeHtml(v?.tag || v?.category || "")}"></div>
      <div class="form-group"><label>ETA text</label><input type="text" id="f-v-eta" value="${escapeHtml(v?.eta || "")}"></div>
      <div class="form-group"><label>Rating</label><input type="number" id="f-v-rat" step="0.1" min="0" value="${Number(v?.rating) || 0}"></div>
      <div class="form-group"><label>Image URL</label><input type="text" id="f-v-img" value="${escapeHtml(v?.imageUrl || "")}"></div>
      <div class="form-group"><label>Delivery fee (LKR number)</label><input type="number" id="f-v-fee" min="0" step="1" value="${typeof v?.deliveryFee === "number" ? v.deliveryFee : parseInt(String(v?.deliveryFee || "").replace(/\D/g, ""), 10) || 0}"></div>
      <div class="form-group"><label>Latitude (optional)</label><input type="text" id="f-v-lat" value="${lat}"></div>
      <div class="form-group"><label>Longitude (optional)</label><input type="text" id="f-v-lng" value="${lng}"></div>
      <div class="form-group"><label>Active</label><select id="f-v-act"><option value="true">Yes</option><option value="false" ${v && v.active === false ? "selected" : ""}>No</option></select></div>`,
      "vendor",
      id || null
    );
    modalSave.style.display = "inline-flex";
  }

  const PRODUCT_FOOD_ETA_PRESETS = [
    "5-10 min",
    "10-15 min",
    "15-20 min",
    "20-30 min",
    "30-45 min",
    "45-60 min",
    "1 hr",
  ];
  const PRODUCT_GROCERY_ETA_PRESETS = [
    "Ready now",
    "15-30 min",
    "30-60 min",
    "Same day",
  ];
  const PRODUCT_SIZE_LABELS = ["Small", "Medium", "Large"];
  const PRODUCT_PACK_LABELS = ["250g", "500g", "1kg", "1L", "Pack of 6", "Pack of 12"];
  const PRODUCT_MAX_FOOD = 30;
  const PRODUCT_MAX_GROCERY = 100;
  const PRODUCT_ETA_CUSTOM = "__eta_custom__";

  /** @type {{ storeId: string, storeName: string, isGrocery: boolean }} */
  let productModalCtx = { storeId: "", storeName: "", isGrocery: false };

  function vendorFieldText(raw) {
    if (raw == null) return "";
    if (typeof raw === "string") return raw.trim();
    return String(raw).trim();
  }

  function textLooksGrocery(raw) {
    const t = String(raw || "")
      .toLowerCase()
      .trim();
    if (!t) return false;
    return (
      t.includes("groc") ||
      t.includes("grosery") ||
      t.includes("grocary") ||
      t.includes("supermarket") ||
      t.includes("hypermarket") ||
      t.includes("pharmacy") ||
      t.includes("convenience") ||
      t.includes("mini mart") ||
      t.includes("minimart") ||
      t.includes("mini-mart") ||
      t === "mart" ||
      t.endsWith(" mart") ||
      t === "fresh produce" ||
      t.includes("fresh produce") ||
      (t.includes("dairy") && t.includes("store"))
    );
  }

  /** Mirror mnd_shop `isGroceryVendorDoc`. */
  function isGroceryVendorDoc(map) {
    if (!map || typeof map !== "object") return false;
    const kind = vendorFieldText(map.catalogKind).toLowerCase();
    if (kind === "grocery" || kind === "groc") return true;
    const category = vendorFieldText(map.category);
    const tag = vendorFieldText(map.tag);
    const name = vendorFieldText(map.name) || vendorFieldText(map.displayName);
    if (textLooksGrocery(category) || textLooksGrocery(tag) || textLooksGrocery(name)) {
      return true;
    }
    if (kind === "food" || kind === "restaurant" || kind === "resto") return false;
    return false;
  }

  function groceryAisleLabelsForForm() {
    const fromCache = [...(cache.groceryAisles || [])]
      .filter((a) => a.active !== false)
      .sort((a, b) => (Number(a.order) || 0) - (Number(b.order) || 0))
      .map((a) => String(a.label || "").trim())
      .filter(Boolean);
    return fromCache.length ? fromCache : DEFAULT_GROCERY_AISLES.slice();
  }

  function parseProductSizeOptions(raw) {
    if (!Array.isArray(raw)) return [];
    const out = [];
    for (const row of raw) {
      if (!row || typeof row !== "object") continue;
      const name = String(row.name || "").trim();
      if (!name) continue;
      const p = row.priceLkr ?? row.price;
      let lkr = 0;
      if (typeof p === "number") lkr = Math.round(p);
      else if (typeof p === "string") {
        lkr = parseInt(p.replace(/[^\d]/g, ""), 10) || 0;
      }
      out.push({ name, priceLkr: Math.max(0, lkr) });
    }
    return out;
  }

  function inferProductPriceKind(options, isGrocery) {
    if (isGrocery) return "pack";
    if (!options.length) return "size";
    const names = options.map((o) => o.name);
    if (names.every((n) => PRODUCT_SIZE_LABELS.includes(n))) return "size";
    if (
      names.some(
        (n) => n === "Single portion" || /^\d+\s*person$/i.test(n)
      )
    ) {
      return "portion";
    }
    if (
      names.some((n) =>
        ["Half", "Full", "Half plate", "Full plate"].includes(n)
      )
    ) {
      return "half";
    }
    if (names.every((n) => PRODUCT_PACK_LABELS.includes(n))) return "pack";
    return "size";
  }

  function productShopSelectOptionsHtml(selectedId) {
    const options = productShopFilterOptions();
    return (
      `<option value="">Select shop…</option>` +
      options
        .map(([id, label]) => {
          const v = cache.vendors.find((x) => x.id === id);
          const kind = v && isGroceryVendorDoc(v) ? "Grocery" : "Food";
          const sel = id === selectedId ? " selected" : "";
          return `<option value="${escapeHtml(id)}"${sel}>${escapeHtml(label)} (${kind})</option>`;
        })
        .join("")
    );
  }

  function updateProductShopKindBadge() {
    const sel = document.getElementById("f-p-shop");
    const badge = document.getElementById("f-p-shop-kind");
    if (!sel || !badge) return;
    const id = sel.value.trim();
    if (!id) {
      badge.hidden = true;
      badge.textContent = "";
      return;
    }
    const v = vendorById(id);
    const grocery = isGroceryVendorDoc(v);
    badge.hidden = false;
    badge.className =
      "product-kind-badge " +
      (grocery ? "product-kind-badge--grocery" : "product-kind-badge--food");
    badge.textContent = grocery ? "Grocery catalog" : "Food catalog";
  }

  function storageExtFromFile(file) {
    const name = String(file?.name || "").toLowerCase();
    if (name.endsWith(".png") || file?.type === "image/png") return "png";
    if (name.endsWith(".webp") || file?.type === "image/webp") return "webp";
    return "jpg";
  }

  async function uploadAdminProductImage(storeId, productId, file) {
    if (!file || !storeId || !productId) return "";
    const ext = storageExtFromFile(file);
    const contentType =
      ext === "png" ? "image/png" : ext === "webp" ? "image/webp" : "image/jpeg";
    const path = `vendor_products/${storeId}/${productId}.${ext}`;
    const ref = firebaseStorage().ref(path);
    await ref.put(file, { contentType });
    return ref.getDownloadURL();
  }

  function etaSelectHtml(presets, currentEta) {
    const eta = String(currentEta || "").trim();
    const isPreset = !eta || presets.includes(eta);
    const selected = isPreset ? eta || presets[0] || "" : PRODUCT_ETA_CUSTOM;
    const opts =
      presets
        .map(
          (p) =>
            `<option value="${escapeHtml(p)}"${p === selected ? " selected" : ""}>${escapeHtml(p)}</option>`
        )
        .join("") +
      `<option value="${PRODUCT_ETA_CUSTOM}"${selected === PRODUCT_ETA_CUSTOM ? " selected" : ""}>Custom…</option>`;
    return {
      selectHtml: opts,
      customValue: isPreset ? "" : eta,
      showCustom: selected === PRODUCT_ETA_CUSTOM,
    };
  }

  function presetPriceInputsHtml(labels, existingOptions) {
    const byName = new Map(existingOptions.map((o) => [o.name, o.priceLkr]));
    return labels
      .map((label, i) => {
        const val = byName.has(label) ? String(byName.get(label)) : "";
        return `<div class="product-option-row">
          <span class="product-option-label">${escapeHtml(label)}</span>
          <input type="number" min="0" step="1" class="f-p-preset-price" data-preset-label="${escapeHtml(label)}" data-preset-idx="${i}" value="${escapeHtml(val)}" placeholder="optional LKR">
        </div>`;
      })
      .join("");
  }

  function customOptionRowsHtml(rows) {
    if (!rows.length) return "";
    return rows
      .map(
        (r, i) => `<div class="product-option-row product-custom-row" data-custom-idx="${i}">
          <input type="text" class="f-p-custom-label" value="${escapeHtml(r.name || "")}" placeholder="Label">
          <input type="number" min="0" step="1" class="f-p-custom-price" value="${r.priceLkr != null ? escapeHtml(String(r.priceLkr)) : ""}" placeholder="LKR">
          <button type="button" class="btn btn-ghost btn-sm f-p-remove-custom" aria-label="Remove">×</button>
        </div>`
      )
      .join("");
  }

  function leftoverCustomOptions(options, isGrocery, priceKind) {
    const presetSet = new Set(
      isGrocery || priceKind === "pack"
        ? PRODUCT_PACK_LABELS
        : priceKind === "size"
          ? PRODUCT_SIZE_LABELS
          : priceKind === "portion"
            ? []
            : priceKind === "half"
              ? ["Half", "Full", "Half plate", "Full plate"]
              : []
    );
    if (priceKind === "portion") {
      return options.filter(
        (o) => o.name !== "Single portion" && !/^\d+\s*person$/i.test(o.name)
      );
    }
    if (priceKind === "half") {
      return options.filter((o) => !presetSet.has(o.name));
    }
    return options.filter((o) => !presetSet.has(o.name));
  }

  function portionFieldsFromOptions(options) {
    let single = "";
    let multiPersons = "2";
    let multiPrice = "";
    for (const o of options) {
      if (o.name === "Single portion") single = String(o.priceLkr);
      else {
        const m = o.name.match(/^(\d+)\s*person$/i);
        if (m) {
          multiPersons = m[1];
          multiPrice = String(o.priceLkr);
        }
      }
    }
    return { single, multiPersons, multiPrice };
  }

  function halfFieldsFromOptions(options) {
    const by = new Map(options.map((o) => [o.name, o.priceLkr]));
    return {
      half: by.has("Half")
        ? String(by.get("Half"))
        : by.has("Half plate")
          ? String(by.get("Half plate"))
          : "",
      full: by.has("Full")
        ? String(by.get("Full"))
        : by.has("Full plate")
          ? String(by.get("Full plate"))
          : "",
    };
  }

  function buildProductOptionsPanelHtml(isGrocery, existingOptions, priceKind) {
    const kind = isGrocery ? "pack" : priceKind || "size";
    let presetBlock = "";
    if (kind === "pack") {
      presetBlock = `<p class="form-hint">Enter LKR for each pack size you sell (leave blank to skip).</p>
        <div id="f-p-preset-prices">${presetPriceInputsHtml(PRODUCT_PACK_LABELS, existingOptions)}</div>`;
    } else if (kind === "size") {
      presetBlock = `<p class="form-hint">Enter LKR for each size you sell (leave blank to skip).</p>
        <div id="f-p-preset-prices">${presetPriceInputsHtml(PRODUCT_SIZE_LABELS, existingOptions)}</div>`;
    } else if (kind === "portion") {
      const pf = portionFieldsFromOptions(existingOptions);
      presetBlock = `<p class="form-hint">Price single portion and/or multi-person. Leave blank to skip.</p>
        <div id="f-p-preset-prices">
          <div class="product-option-row">
            <span class="product-option-label">Single portion</span>
            <input type="number" min="0" step="1" id="f-p-portion-single" value="${escapeHtml(pf.single)}" placeholder="optional LKR">
          </div>
          <div class="product-option-row product-option-row--portion-multi">
            <span class="product-option-label">Multi</span>
            <input type="number" min="1" max="99" step="1" id="f-p-portion-n" value="${escapeHtml(pf.multiPersons)}" title="Person count">
            <span class="product-option-suffix">person</span>
            <input type="number" min="0" step="1" id="f-p-portion-multi" value="${escapeHtml(pf.multiPrice)}" placeholder="optional LKR">
          </div>
        </div>`;
    } else {
      const hf = halfFieldsFromOptions(existingOptions);
      presetBlock = `<p class="form-hint">Enter LKR for Half and/or Full (leave blank to skip one).</p>
        <div id="f-p-preset-prices">
          <div class="product-option-row">
            <span class="product-option-label">Half</span>
            <input type="number" min="0" step="1" id="f-p-half" value="${escapeHtml(hf.half)}" placeholder="optional LKR">
          </div>
          <div class="product-option-row">
            <span class="product-option-label">Full</span>
            <input type="number" min="0" step="1" id="f-p-full" value="${escapeHtml(hf.full)}" placeholder="optional LKR">
          </div>
        </div>`;
    }
    const customs = leftoverCustomOptions(existingOptions, isGrocery, kind);
    return `${presetBlock}
      <div class="product-custom-head">
        <span>Custom options</span>
        <button type="button" class="btn btn-ghost btn-sm" id="f-p-add-custom">+ Add</button>
      </div>
      <div id="f-p-custom-options">${customOptionRowsHtml(customs)}</div>`;
  }

  function wireProductFormInteractions() {
    const modeToggle = document.getElementById("f-p-price-mode");
    const singleWrap = document.getElementById("f-p-single-price-wrap");
    const optionsWrap = document.getElementById("f-p-options-wrap");
    const kindSel = document.getElementById("f-p-price-kind");
    const optionsPanel = document.getElementById("f-p-options-panel");
    const stockToggle = document.getElementById("f-p-manage-stock");
    const stockWrap = document.getElementById("f-p-stock-wrap");
    const etaSel = document.getElementById("f-p-eta-sel");
    const etaCustom = document.getElementById("f-p-eta-custom");
    const fileInput = document.getElementById("f-p-file");
    const imgPreview = document.getElementById("f-p-img-preview");
    const imgUrl = document.getElementById("f-p-img");
    const backBtn = document.getElementById("btn-product-back");

    const refreshOptionsPanel = () => {
      if (!optionsPanel) return;
      const isGrocery = productModalCtx.isGrocery;
      const kind = isGrocery
        ? "pack"
        : kindSel
          ? kindSel.value
          : "size";
      optionsPanel.innerHTML = buildProductOptionsPanelHtml(isGrocery, [], kind);
      wireCustomOptionButtons();
    };

    const syncPriceMode = () => {
      const optionsMode = modeToggle && modeToggle.value === "options";
      if (singleWrap) singleWrap.hidden = !!optionsMode;
      if (optionsWrap) optionsWrap.hidden = !optionsMode;
    };

    modeToggle?.addEventListener("change", () => {
      syncPriceMode();
      if (modeToggle.value === "options") refreshOptionsPanel();
    });
    kindSel?.addEventListener("change", refreshOptionsPanel);
    stockToggle?.addEventListener("change", () => {
      if (stockWrap) stockWrap.hidden = !stockToggle.checked;
    });
    etaSel?.addEventListener("change", () => {
      if (!etaCustom) return;
      const custom = etaSel.value === PRODUCT_ETA_CUSTOM;
      etaCustom.hidden = !custom;
      if (custom) etaCustom.focus();
    });
    fileInput?.addEventListener("change", () => {
      const file = fileInput.files && fileInput.files[0];
      if (!file || !imgPreview) return;
      const url = URL.createObjectURL(file);
      imgPreview.src = url;
      imgPreview.hidden = false;
    });
    imgUrl?.addEventListener("change", () => {
      const u = imgUrl.value.trim();
      if (imgPreview && u && !(fileInput?.files && fileInput.files[0])) {
        imgPreview.src = u;
        imgPreview.hidden = false;
      }
    });
    backBtn?.addEventListener("click", () => {
      openProductShopStep(productModalCtx.storeId || null);
    });

    wireCustomOptionButtons();
    syncPriceMode();
  }

  function wireCustomOptionButtons() {
    document.getElementById("f-p-add-custom")?.addEventListener("click", () => {
      const box = document.getElementById("f-p-custom-options");
      if (!box) return;
      const wrap = document.createElement("div");
      wrap.className = "product-option-row product-custom-row";
      wrap.innerHTML = `<input type="text" class="f-p-custom-label" placeholder="Label">
        <input type="number" min="0" step="1" class="f-p-custom-price" placeholder="LKR">
        <button type="button" class="btn btn-ghost btn-sm f-p-remove-custom" aria-label="Remove">×</button>`;
      box.appendChild(wrap);
      wrap.querySelector(".f-p-remove-custom")?.addEventListener("click", () => wrap.remove());
    });
    document.querySelectorAll(".f-p-remove-custom").forEach((btn) => {
      btn.addEventListener("click", () => btn.closest(".product-custom-row")?.remove());
    });
  }

  function collectSizeOptionsFromForm(isGrocery) {
    const mode = document.getElementById("f-p-price-mode")?.value;
    if (mode !== "options") return [];
    const kind = isGrocery
      ? "pack"
      : document.getElementById("f-p-price-kind")?.value || "size";
    const built = [];
    const pushOpt = (name, raw) => {
      const label = String(name || "").trim();
      if (!label) return;
      const t = String(raw ?? "").trim();
      if (t === "") return;
      const n = Number(t);
      if (!Number.isFinite(n) || n < 0 || !Number.isInteger(n)) {
        throw new Error(`Invalid LKR for “${label}” (whole number ≥ 0).`);
      }
      built.push({ name: label, priceLkr: n });
    };

    if (kind === "pack" || kind === "size") {
      document.querySelectorAll(".f-p-preset-price").forEach((inp) => {
        pushOpt(inp.getAttribute("data-preset-label"), inp.value);
      });
    } else if (kind === "portion") {
      pushOpt("Single portion", document.getElementById("f-p-portion-single")?.value);
      const multiRaw = document.getElementById("f-p-portion-multi")?.value;
      if (String(multiRaw ?? "").trim() !== "") {
        let n = parseInt(document.getElementById("f-p-portion-n")?.value || "2", 10);
        if (!Number.isFinite(n) || n < 1) n = 1;
        if (n > 99) n = 99;
        pushOpt(`${n} person`, multiRaw);
      }
    } else if (kind === "half") {
      pushOpt("Half", document.getElementById("f-p-half")?.value);
      pushOpt("Full", document.getElementById("f-p-full")?.value);
    }

    document.querySelectorAll(".product-custom-row").forEach((row) => {
      const label = row.querySelector(".f-p-custom-label")?.value;
      const price = row.querySelector(".f-p-custom-price")?.value;
      if (String(label || "").trim() || String(price || "").trim()) {
        pushOpt(label, price);
      }
    });

    const seen = new Set();
    for (const o of built) {
      const key = o.name.toLowerCase();
      if (seen.has(key)) throw new Error(`Duplicate option name: ${o.name}`);
      seen.add(key);
    }
    if (!built.length) {
      throw new Error("Enter at least one option price (or add a custom option).");
    }
    return built;
  }

  function collectProductFormPayload() {
    const storeId = productModalCtx.storeId || document.getElementById("f-p-sid")?.value?.trim() || "";
    const storeName =
      productModalCtx.storeName ||
      document.getElementById("f-p-sn")?.value?.trim() ||
      "";
    const isGrocery = !!productModalCtx.isGrocery;
    const name = document.getElementById("f-p-name")?.value?.trim() || "";
    const description = document.getElementById("f-p-desc")?.value?.trim() || "";
    let lookupKey = (document.getElementById("f-p-lk")?.value || "").trim().toLowerCase();
    const active = document.getElementById("f-p-act")?.value === "true";
    const imageUrl = document.getElementById("f-p-img")?.value?.trim() || "";
    const fileInput = document.getElementById("f-p-file");
    const file = fileInput?.files && fileInput.files[0] ? fileInput.files[0] : null;

    if (!name) throw new Error("Name required.");
    if (!storeId) throw new Error("Shop required.");

    let productCategory = "";
    let manageStock = false;
    let stockQty = 0;
    if (isGrocery) {
      productCategory = document.getElementById("f-p-aisle")?.value?.trim() || "";
      if (!productCategory) throw new Error("Select a product aisle.");
      manageStock = document.getElementById("f-p-manage-stock")?.checked === true;
      if (manageStock) {
        const raw = document.getElementById("f-p-stock")?.value;
        const n = Number(raw);
        if (!Number.isFinite(n) || n < 0 || !Number.isInteger(n)) {
          throw new Error("Stock qty must be a whole number ≥ 0.");
        }
        stockQty = n;
      }
    }

    const etaSel = document.getElementById("f-p-eta-sel");
    let eta = "";
    if (etaSel) {
      if (etaSel.value === PRODUCT_ETA_CUSTOM) {
        eta = document.getElementById("f-p-eta-custom")?.value?.trim() || "";
      } else {
        eta = etaSel.value.trim();
      }
    }
    if (!eta) throw new Error(isGrocery ? "Pick a ready time." : "Pick a prep time.");
    if (eta.length > 40) throw new Error("ETA must be 40 characters or less.");

    const optionsMode = document.getElementById("f-p-price-mode")?.value === "options";
    let sizeOptions = [];
    let price = 0;
    if (optionsMode) {
      sizeOptions = collectSizeOptionsFromForm(isGrocery);
      price = sizeOptions.reduce((min, o) => Math.min(min, o.priceLkr), sizeOptions[0].priceLkr);
    } else {
      const raw = document.getElementById("f-p-price")?.value;
      const n = Number(raw);
      if (!Number.isFinite(n) || n < 0 || !Number.isInteger(n)) {
        throw new Error("Price must be a whole number ≥ 0.");
      }
      price = n;
      sizeOptions = [];
    }

    return {
      storeId,
      storeName,
      isGrocery,
      name,
      description,
      lookupKey,
      active,
      imageUrl,
      file,
      productCategory,
      manageStock,
      stockQty,
      eta,
      price,
      sizeOptions,
    };
  }

  async function saveProductFromModal() {
    const payload = collectProductFormPayload();
    const max = payload.isGrocery ? PRODUCT_MAX_GROCERY : PRODUCT_MAX_FOOD;
    if (!modalEditId) {
      const count = (cache.products || []).filter((p) => p.storeId === payload.storeId).length;
      if (count >= max) {
        throw new Error(`Maximum ${max} products per shop.`);
      }
    }

    const ref = modalEditId
      ? db.collection(COL.products).doc(modalEditId)
      : db.collection(COL.products).doc();
    const productId = ref.id;

    let imageUrl = payload.imageUrl;
    if (payload.file) {
      imageUrl = await uploadAdminProductImage(payload.storeId, productId, payload.file);
    }

    let lookupKey = payload.lookupKey;
    if (!lookupKey) lookupKey = productId.toLowerCase();

    const data = {
      storeId: payload.storeId,
      storeName: payload.storeName || "",
      name: payload.name,
      description: payload.description,
      price: payload.price,
      imageUrl: imageUrl || "",
      lookupKey,
      active: payload.active,
      stockQty: payload.manageStock ? payload.stockQty : modalEditId ? Number(cache.products.find((x) => x.id === modalEditId)?.stockQty) || 0 : 0,
      manageStock: payload.manageStock,
      eta: payload.eta,
      productCategory: payload.productCategory,
      sizeOptions: payload.sizeOptions.map((o) => ({
        name: o.name,
        priceLkr: o.priceLkr,
      })),
    };

    await ref.set(data, { merge: true });
  }

  function openProductShopStep(prefillStoreId) {
    const filterSel = document.getElementById("filter-product-shop");
    const selected =
      prefillStoreId ||
      (filterSel && filterSel.value ? filterSel.value : "") ||
      "";
    modalSave.textContent = "Next";
    modalSave.style.display = "inline-flex";
    openModal(
      "New product — select shop",
      `<div class="product-form product-form--shop" data-product-step="shop">
        <p class="form-hint">Choose the shop first. The form will match food or grocery catalogs like the vendor app.</p>
        <div class="form-group">
          <label for="f-p-shop">Shop</label>
          <select id="f-p-shop" required>${productShopSelectOptionsHtml(selected)}</select>
        </div>
        <div id="f-p-shop-kind" class="product-kind-badge" hidden></div>
      </div>`,
      "product-pick-shop",
      null
    );
    updateProductShopKindBadge();
    document.getElementById("f-p-shop")?.addEventListener("change", updateProductShopKindBadge);
  }

  function openProductFormStep(storeId, product) {
    const vendor = vendorById(storeId);
    const isGrocery =
      isGroceryVendorDoc(vendor) ||
      (!vendor &&
        (String(product?.productCategory || "").trim() !== "" ||
          product?.manageStock === true));
    const storeName =
      (vendor && (vendor.name || vendor.displayName)) ||
      product?.storeName ||
      product?.vendorName ||
      storeId;
    productModalCtx = {
      storeId,
      storeName: String(storeName || "").trim(),
      isGrocery,
    };

    const existingOptions = parseProductSizeOptions(product?.sizeOptions);
    const optionsMode = existingOptions.length > 0;
    const priceKind = inferProductPriceKind(existingOptions, isGrocery);
    const aisles = groceryAisleLabelsForForm();
    const aisleVal = String(product?.productCategory || "").trim();
    const etaPresets = isGrocery ? PRODUCT_GROCERY_ETA_PRESETS : PRODUCT_FOOD_ETA_PRESETS;
    const etaInfo = etaSelectHtml(etaPresets, product?.eta || "");
    const imgVal = product ? productDisplayImageUrl(product) || String(product.imageUrl || "").trim() : "";
    const manageStock = product?.manageStock === true;
    const stockQty =
      product && product.manageStock ? String(Number(product.stockQty) || 0) : "0";
    const title = product
      ? isGrocery
        ? "Edit grocery item"
        : "Edit product"
      : isGrocery
        ? "Add grocery item"
        : "Add product";
    const aisleOptions =
      aisles
        .map((a) => {
          const sel = a === aisleVal ? " selected" : "";
          return `<option value="${escapeHtml(a)}"${sel}>${escapeHtml(a)}</option>`;
        })
        .join("") +
      (aisleVal && !aisles.includes(aisleVal)
        ? `<option value="${escapeHtml(aisleVal)}" selected>${escapeHtml(aisleVal)}</option>`
        : "");

    const groceryBanner = isGrocery
      ? `<div class="product-form-banner">Grocery catalog — aisle, optional stock, pack sizes</div>`
      : "";
    const groceryFields = isGrocery
      ? `<div class="form-group">
          <label for="f-p-aisle">Aisle</label>
          <select id="f-p-aisle" required>
            <option value="">Select aisle…</option>
            ${aisleOptions}
          </select>
        </div>
        <div class="form-group">
          <label class="product-check-label">
            <input type="checkbox" id="f-p-manage-stock"${manageStock ? " checked" : ""}>
            Manage stock
          </label>
        </div>
        <div class="form-group" id="f-p-stock-wrap"${manageStock ? "" : " hidden"}>
          <label for="f-p-stock">Stock qty</label>
          <input type="number" id="f-p-stock" min="0" step="1" value="${escapeHtml(stockQty)}">
        </div>`
      : "";

    const priceKindSelect = isGrocery
      ? `<input type="hidden" id="f-p-price-kind" value="pack">
         <p class="form-hint">Price by pack / weight</p>`
      : `<div class="form-group">
          <label for="f-p-price-kind">Price by</label>
          <select id="f-p-price-kind">
            <option value="size"${priceKind === "size" ? " selected" : ""}>Size</option>
            <option value="portion"${priceKind === "portion" ? " selected" : ""}>Portion</option>
            <option value="half"${priceKind === "half" ? " selected" : ""}>Half or full</option>
          </select>
        </div>`;

    const backBtn = product
      ? ""
      : `<button type="button" class="btn btn-ghost btn-sm" id="btn-product-back" style="width:auto;margin-bottom:12px">← Change shop</button>`;

    modalSave.textContent = "Save";
    modalSave.style.display = "inline-flex";
    openModal(
      title,
      `${backBtn}
      <div class="product-form" data-product-step="form">
        ${groceryBanner}
        <div class="form-group">
          <label>Shop</label>
          <input type="text" value="${escapeHtml(productModalCtx.storeName)}" disabled>
          <input type="hidden" id="f-p-sid" value="${escapeHtml(storeId)}">
          <input type="hidden" id="f-p-sn" value="${escapeHtml(productModalCtx.storeName)}">
        </div>
        <div class="form-group">
          <label>Catalog</label>
          <div class="product-kind-badge ${isGrocery ? "product-kind-badge--grocery" : "product-kind-badge--food"}">${isGrocery ? "Grocery" : "Food"}</div>
        </div>
        <div class="form-group">
          <label>Image</label>
          <img id="f-p-img-preview" class="product-form-preview" src="${escapeHtml(safeUrl(imgVal))}" alt="" ${imgVal ? "" : "hidden"}>
          <input type="file" id="f-p-file" accept="image/jpeg,image/png,image/webp">
          <input type="text" id="f-p-img" value="${escapeHtml(imgVal)}" placeholder="Or paste image URL" style="margin-top:8px">
        </div>
        <div class="form-group">
          <label for="f-p-name">Name</label>
          <input type="text" id="f-p-name" value="${escapeHtml(product?.name || "")}" required placeholder="${isGrocery ? "Brand / pack name" : "Dish name"}">
        </div>
        <div class="form-group">
          <label for="f-p-desc">Description</label>
          <textarea id="f-p-desc" rows="2" placeholder="${isGrocery ? "Pack size, storage notes…" : "Ingredients, spice level…"}">${escapeHtml(product?.description || "")}</textarea>
        </div>
        ${groceryFields}
        <div class="form-group">
          <label for="f-p-price-mode">Pricing</label>
          <select id="f-p-price-mode">
            <option value="single"${optionsMode ? "" : " selected"}>Single price</option>
            <option value="options"${optionsMode ? " selected" : ""}>${isGrocery ? "Pack / weight options" : "Size / portion options"}</option>
          </select>
        </div>
        <div id="f-p-single-price-wrap" class="form-group"${optionsMode ? " hidden" : ""}>
          <label for="f-p-price">Price (LKR)</label>
          <input type="number" id="f-p-price" min="0" step="1" value="${Number.isFinite(Number(product?.price)) ? Number(product.price) : 0}">
        </div>
        <div id="f-p-options-wrap"${optionsMode ? "" : " hidden"}>
          ${priceKindSelect}
          <div id="f-p-options-panel">${buildProductOptionsPanelHtml(isGrocery, existingOptions, priceKind)}</div>
        </div>
        <div class="form-group">
          <label for="f-p-eta-sel">${isGrocery ? "Ready time" : "ETA"}</label>
          <select id="f-p-eta-sel">${etaInfo.selectHtml}</select>
          <input type="text" id="f-p-eta-custom" maxlength="40" value="${escapeHtml(etaInfo.customValue)}" placeholder="Custom time" ${etaInfo.showCustom ? "" : "hidden"} style="margin-top:8px">
        </div>
        <div class="form-group">
          <label for="f-p-lk">Lookup key</label>
          <input type="text" id="f-p-lk" value="${escapeHtml(product?.lookupKey || "")}" placeholder="auto: doc id if empty">
        </div>
        <div class="form-group">
          <label for="f-p-act">Active</label>
          <select id="f-p-act">
            <option value="true">Yes</option>
            <option value="false"${product && product.active === false ? " selected" : ""}>No</option>
          </select>
        </div>
      </div>`,
      "product",
      product?.id || null
    );
    wireProductFormInteractions();
  }

  function advanceProductShopStep() {
    const sel = document.getElementById("f-p-shop");
    const storeId = sel?.value?.trim() || "";
    if (!storeId) throw new Error("Select a shop.");
    const vendor = vendorById(storeId);
    if (!vendor) throw new Error("Shop not found. Refresh and try again.");
    openProductFormStep(storeId, null);
  }

  function openProductModal(id) {
    const p = id ? cache.products.find((x) => x.id === id) : null;
    if (p) {
      const storeId = String(p.storeId || "").trim();
      if (!storeId) {
        toast("This product has no storeId.", "error");
        return;
      }
      openProductFormStep(storeId, p);
      return;
    }
    openProductShopStep(null);
  }

  /** Banner button sizes; keep in sync with kBannerButtonSizes in
   *  mnd_customer/lib/features/customer/domain/banner_button.dart. */
  const BANNER_BTN_SIZES = { s: { h: 32, px: 12, fs: 12 }, m: { h: 40, px: 16, fs: 14 }, l: { h: 48, px: 20, fs: 16 } };
  const BANNER_BTN_INSET = 12;
  const BANNER_BTN_BORDER = 1.5;
  /** App banners are ~360 logical px wide at 4:3; preview offsets in the same px. */
  const BANNER_STAGE_W = 360;
  const BANNER_STAGE_H = 270;
  const BANNER_BTN_POS = ["topLeft", "topCenter", "topRight", "centerLeft", "center", "centerRight", "bottomLeft", "bottomCenter", "bottomRight"];

  /** Reads the Button section; returns { button, error }. button null = omit. */
  function readBannerButtonForm() {
    const v = (id) => document.getElementById(id);
    if (!v("f-bb-on")) return { button: null };
    const enabled = v("f-bb-on").checked;
    const text = v("f-bb-text").value.trim();
    const type = v("f-bb-type").value === "url" ? "url" : "route";
    const value = v("f-bb-value").value.trim();
    const clampN = (x, lo, hi) => Math.min(hi, Math.max(lo, Math.round(Number(x) || 0)));
    const hex = (id, fb) => (/^#[0-9a-fA-F]{6}$/.test(v(id).value) ? v(id).value.toUpperCase() : fb);
    if (!enabled && !text && !value) return { button: null };
    const button = {
      enabled,
      text: text.slice(0, 40),
      action: { type, value },
      position: BANNER_BTN_POS.includes(v("f-bb-pos").value) ? v("f-bb-pos").value : "bottomLeft",
      offset: { x: clampN(v("f-bb-x").value, -200, 200), y: clampN(v("f-bb-y").value, -200, 200) },
      style: {
        bg: hex("f-bb-bg", "#FF8A00"),
        fg: hex("f-bb-fg", "#FFFFFF"),
        radius: clampN(v("f-bb-r").value, 0, 32),
        size: ["s", "m", "l"].includes(v("f-bb-size").value) ? v("f-bb-size").value : "m",
        variant: v("f-bb-variant").value === "outline" ? "outline" : "filled",
      },
    };
    let error = "";
    if (enabled) {
      if (!text) error = "Button text is required (1–40 characters).";
      else if (type === "url" && !/^https:\/\/[^\s/]+\S*$/i.test(value)) error = "Button link must start with https://";
      else if (type === "route" && !value.startsWith("/")) error = "Button app path must start with “/”.";
    }
    return { button, error };
  }

  /** Button layer for the preview, same maths as BannerOverlayButton (Flutter). */
  function bannerButtonPreviewHtml() {
    const { button: b } = readBannerButtonForm();
    if (!b || !b.enabled || !b.text) return "";
    const sz = BANNER_BTN_SIZES[b.style.size];
    const p = b.position;
    const ai = p.startsWith("top") ? "flex-start" : p.startsWith("bottom") ? "flex-end" : "center";
    const jc = /Left$/.test(p) ? "flex-start" : /Right$/.test(p) ? "flex-end" : "center";
    const outline = b.style.variant === "outline";
    const btn = `<span style="box-sizing:border-box;display:inline-flex;align-items:center;justify-content:center;white-space:nowrap;max-width:100%;overflow:hidden;text-overflow:ellipsis;height:${sz.h}px;padding:0 ${sz.px}px;font-size:${sz.fs}px;font-weight:700;line-height:1;border-radius:${b.style.radius}px;color:${b.style.fg};background:${outline ? "transparent" : b.style.bg};${outline ? `box-shadow:inset 0 0 0 ${BANNER_BTN_BORDER}px ${b.style.bg};` : ""}transform:translate(${b.offset.x}px,${b.offset.y}px)">${escapeHtml(b.text)}</span>`;
    return `<div class="bn-btn-stage" style="width:${BANNER_STAGE_W}px;height:${BANNER_STAGE_H}px"><div style="position:absolute;inset:${BANNER_BTN_INSET}px;display:flex;align-items:${ai};justify-content:${jc}">${btn}</div></div>`;
  }

  /** Live preview of the customer-app hero slide, mirroring _AdminBannerHeroCard. */
  function updateBannerPreview() {
    const box = document.getElementById("bn-preview");
    if (!box || modalMode !== "banner") return;
    const v = (id) => document.getElementById(id);
    const hex = (id, fb) => {
      const h = String(v(id)?.value || "").replace(/#/g, "").trim();
      return /^[0-9a-fA-F]{6}$/.test(h) ? `#${h}` : fb;
    };
    const start = hex("f-b-sc", "#2563eb");
    const end = hex("f-b-ec", "#1d4ed8");
    const fg = hex("f-b-tc", "#ffffff");
    const ctaDefault = v("f-b-ctadef")?.checked !== false;
    const ctaBg = ctaDefault ? "#ff8a00" : hex("f-b-cc", "#ff8a00");
    const overlay = Math.min(80, Math.max(0, Number(v("f-b-ov")?.value) || 0)) / 100;
    const align = v("f-b-al")?.value || "left";
    const hideText = v("f-b-hide")?.checked === true;
    const title = v("f-b-t")?.value.trim() || "Special Offer";
    const subtitle = v("f-b-s")?.value.trim() || "";
    const badge = v("f-b-badge")?.value.trim() || "";
    const cta = v("f-b-cta")?.value.trim() || "";
    const file = v("f-b-img")?.files?.[0];
    if (bannerPreviewUrl && (!file || bannerPreviewUrlFile !== file)) {
      URL.revokeObjectURL(bannerPreviewUrl);
      bannerPreviewUrl = "";
    }
    if (file && bannerPreviewUrlFile !== file) {
      bannerPreviewUrl = URL.createObjectURL(file);
      bannerPreviewUrlFile = file;
    }
    const removeImg = v("f-b-rmimg")?.checked === true;
    const img = file ? bannerPreviewUrl : removeImg ? "" : bannerPreviewExistingImg;
    const items = align === "center" ? "center" : align === "right" ? "flex-end" : "flex-start";
    const ctaFg = (() => {
      const n = parseInt(ctaBg.slice(1), 16);
      const lum = (0.299 * (n >> 16) + 0.587 * ((n >> 8) & 255) + 0.114 * (n & 255)) / 255;
      return lum < 0.5 ? "#fff" : "#111";
    })();
    const btnLayer = bannerButtonPreviewHtml();
    const btnOn = !!btnLayer;
    box.style.background = `linear-gradient(135deg, ${start}, ${end})`;
    box.innerHTML = `
      ${img ? `<img src="${escapeHtml(safeUrl(img))}" alt="" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover">` : ""}
      ${img && overlay > 0 ? `<div style="position:absolute;inset:0;background:linear-gradient(to top,rgba(7,30,92,${overlay}),rgba(7,30,92,${overlay * 0.6}) 45%,rgba(7,30,92,${overlay * 0.3}))"></div>` : ""}
      ${
        hideText
          ? ""
          : `<div style="position:absolute;inset:0;padding:14px 16px 14px 18px;display:flex;flex-direction:column;align-items:${items};text-align:${align};color:${fg}">
        ${badge ? `<span style="background:rgba(255,255,255,.14);border-radius:999px;padding:5px 10px;font-size:11px;font-weight:700;margin-bottom:10px">${escapeHtml(badge)}</span>` : ""}
        <div style="font-size:22px;font-weight:800;line-height:1.16;max-width:100%">${escapeHtml(title)}</div>
        ${subtitle ? `<div style="font-size:13px;opacity:.85;margin-top:4px;line-height:1.3">${escapeHtml(subtitle)}</div>` : ""}
        <div style="flex:1"></div>
        ${cta && !btnOn ? `<span style="background:${ctaBg};color:${ctaFg};border-radius:999px;padding:11px 18px;font-size:13px;font-weight:700">${escapeHtml(cta)} →</span>` : ""}
      </div>`
      }${btnLayer}`;
    const stage = box.querySelector(".bn-btn-stage");
    if (stage) stage.style.transform = `scale(${box.clientWidth / BANNER_STAGE_W})`;
  }
  let bannerPreviewUrl = "";
  let bannerPreviewUrlFile = null;
  let bannerPreviewExistingImg = "";

  function openBannerModal(id) {
    const b = id ? cache.banners.find((x) => x.id === id) : null;
    const sc = colorToHexInput(b?.startColor) || "2563EB";
    const ec = colorToHexInput(b?.endColor) || "1D4ED8";
    const tc = colorToHexInput(b?.textColor) || "FFFFFF";
    const cc = colorToHexInput(b?.ctaColor) || "FF8A00";
    const knownTargets = ["food", "grocery", "rides", "jobs", "shops", "rider_register", "rider_app"];
    const existingRoute = String(b?.targetRoute || b?.link || "").trim();
    const bannerTargetKind = !existingRoute
      ? ""
      : /^https?:\/\//i.test(existingRoute)
        ? "url"
        : knownTargets.includes(existingRoute.toLowerCase())
          ? existingRoute.toLowerCase()
          : "custom";
    const bannerEndsVal =
      b?.endsAt && typeof b.endsAt.toDate === "function" ? b.endsAt.toDate().toISOString().slice(0, 10) : "";
    const overlayPct = Math.round((b?.overlay != null ? Number(b.overlay) : 0.45) * 100);
    const align = ["left", "center", "right"].includes(b?.align) ? b.align : "left";
    const bb = b?.button && typeof b.button === "object" ? b.button : null;
    const bbType = bb?.action?.type === "url" ? "url" : "route";
    const bbPos = BANNER_BTN_POS.includes(bb?.position) ? bb.position : "bottomLeft";
    const bbHex = (h, fb) => (/^#[0-9a-fA-F]{6}$/.test(String(h || "")) ? String(h) : fb);
    const bbBg = bbHex(bb?.style?.bg, "#FF8A00");
    const bbFg = bbHex(bb?.style?.fg, "#FFFFFF");
    const bbR = bb?.style?.radius != null && Number.isFinite(Number(bb.style.radius)) ? Math.min(32, Math.max(0, Number(bb.style.radius))) : 20;
    const bbSize = ["s", "m", "l"].includes(bb?.style?.size) ? bb.style.size : "m";
    const bbVariant = bb?.style?.variant === "outline" ? "outline" : "filled";
    bannerPreviewExistingImg = b?.imageUrl || "";
    bannerPreviewUrl = "";
    bannerPreviewUrlFile = null;
    const targetOpts = [
      ["", "Search (default)"],
      ["food", "Food"],
      ["grocery", "Grocery"],
      ["rides", "Rides"],
      ["jobs", "Jobs"],
      ["shops", "Shops"],
      ["rider_register", "Rider registration form"],
      ["rider_app", "Rider app store page"],
      ["url", "Website link"],
      ["custom", "Custom app path"],
    ];
    const shopOpts = (cache.vendors || [])
      .map((v) => `<option value="${escapeHtml(v.id)}">${escapeHtml(v.name || v.storeName || v.shopName || v.id)}</option>`)
      .join("");
    const curShop = String(b?.targetStoreId || b?.storeId || "");
    const counter = (fid, max, val) =>
      `<span class="bn-count" data-count-for="${fid}">${String(val || "").length}/${max}</span>`;
    openModal(
      id ? "Edit banner" : "New banner",
      `<div class="bn">
        <div class="bn-side">
          <div class="bn-side__sticky">
            <div class="bn-side__label">Live preview · customer app home</div>
            <div id="bn-preview" class="bn-preview"></div>
            <p class="bn-side__hint">A banner can be any promotion, announcement or link. It shows as a slide at the top of the customer app home screen.</p>
            <div class="bn-status">
              <label class="bn-switch"><input type="checkbox" id="f-b-a-toggle" ${b && b.active === false ? "" : "checked"}><span></span>Show in app</label>
              <select id="f-b-a" hidden><option value="true">Yes</option><option value="false" ${b && b.active === false ? "selected" : ""}>No</option></select>
            </div>
          </div>
        </div>

        <div class="bn-form">
          <fieldset class="bn-sec">
            <legend>Content</legend>
            <div class="form-group"><label for="f-b-t">Title ${counter("f-b-t", 80, b?.title)}</label><input type="text" id="f-b-t" maxlength="80" value="${escapeHtml(b?.title || "")}" placeholder="e.g. 20% off your first order"></div>
            <div class="form-group"><label for="f-b-s">Subtitle <em>optional</em> ${counter("f-b-s", 160, b?.subtitle)}</label><input type="text" id="f-b-s" maxlength="160" value="${escapeHtml(b?.subtitle || "")}" placeholder="One short line under the title"></div>
            <div class="bn-row">
              <div class="form-group"><label for="f-b-badge">Badge <em>optional</em></label><input type="text" id="f-b-badge" maxlength="30" value="${escapeHtml(b?.badge || "")}" placeholder="e.g. New"></div>
              <div class="form-group"><label for="f-b-cta">Button text <em>optional</em></label><input type="text" id="f-b-cta" maxlength="30" value="${escapeHtml(b?.ctaLabel || "")}" placeholder="e.g. Order now"></div>
            </div>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>When tapped</legend>
            <div class="form-group"><label for="f-b-target">Open</label><select id="f-b-target">
              ${targetOpts.map(([v, l]) => `<option value="${v}" ${bannerTargetKind === v ? "selected" : ""}>${l}</option>`).join("")}
            </select></div>
            <div class="form-group" data-bn-show="url"><label for="f-b-url">Website link</label><input type="url" id="f-b-url" value="${escapeHtml(bannerTargetKind === "url" ? existingRoute : "")}" placeholder="https://example.com/promo"></div>
            <div class="form-group" data-bn-show="custom"><label for="f-b-route">App path</label><input type="text" id="f-b-route" value="${escapeHtml(bannerTargetKind === "custom" ? existingRoute : "")}" placeholder="/customer/food"></div>
            <div class="form-group"><label for="f-b-store-pick">Or open a specific shop <em>overrides the above</em></label>
              <select id="f-b-store-pick"><option value="">— No shop —</option>${shopOpts}</select>
              <input type="hidden" id="f-b-store" value="${escapeHtml(curShop)}">
            </div>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>Image</legend>
            <label class="bn-drop" for="f-b-img">
              <input type="file" id="f-b-img" accept="image/png,image/jpeg,image/webp">
              <strong id="bn-file-name">${b?.imageUrl ? "Replace image" : "Choose an image"}</strong>
              <small>Wide landscape · JPG, PNG or WebP · under 10 MB</small>
            </label>
            ${b?.imageUrl ? `<div class="bn-inline"><a href="${escapeHtml(safeUrl(b.imageUrl))}" target="_blank" rel="noopener">View current image</a><label><input type="checkbox" id="f-b-rmimg"> Remove it</label></div>` : ""}
            <label class="bn-check"><input type="checkbox" id="f-b-hide" ${b?.hideText === true ? "checked" : ""}> Image only <small>Hide the text and button; the whole banner stays tappable</small></label>
            <div class="form-group"><label for="f-b-ov">Image darkening <output id="bn-ov-val">${overlayPct}%</output></label><input type="range" id="f-b-ov" min="0" max="80" step="5" value="${overlayPct}"></div>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>Style</legend>
            <div class="bn-colors">
              <label class="bn-color"><input type="color" id="f-b-sc" value="#${escapeHtml(sc)}"><span>Gradient start</span></label>
              <label class="bn-color"><input type="color" id="f-b-ec" value="#${escapeHtml(ec)}"><span>Gradient end</span></label>
              <label class="bn-color"><input type="color" id="f-b-tc" value="#${escapeHtml(tc)}"><span>Text</span></label>
              <label class="bn-color"><input type="color" id="f-b-cc" value="#${escapeHtml(cc)}"><span>Button</span></label>
            </div>
            <label class="bn-check"><input type="checkbox" id="f-b-ctadef" ${b?.ctaColor == null ? "checked" : ""}> Use the app's default button colour</label>
            <div class="form-group"><label>Text alignment</label>
              <div class="bn-seg" role="radiogroup">
                ${["left", "center", "right"].map((a) => `<button type="button" data-bn-align="${a}" class="${align === a ? "is-on" : ""}">${a[0].toUpperCase() + a.slice(1)}</button>`).join("")}
              </div>
              <select id="f-b-al" hidden>${["left", "center", "right"].map((a) => `<option value="${a}" ${align === a ? "selected" : ""}>${a}</option>`).join("")}</select>
            </div>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>Button on banner</legend>
            <label class="bn-check"><input type="checkbox" id="f-bb-on" ${bb?.enabled === true ? "checked" : ""}> Show a button <small>Replaces the button text above; place and style it freely</small></label>
            <div class="bn-bb" ${bb?.enabled === true ? "" : "hidden"}>
              <div class="form-group"><label for="f-bb-text">Text ${counter("f-bb-text", 40, bb?.text)}</label><input type="text" id="f-bb-text" maxlength="40" value="${escapeHtml(bb?.text || "")}" placeholder="e.g. Order now"></div>
              <div class="bn-row">
                <div class="form-group"><label for="f-bb-type">Opens</label><select id="f-bb-type">
                  <option value="route" ${bbType === "route" ? "selected" : ""}>App page</option>
                  <option value="url" ${bbType === "url" ? "selected" : ""}>Website (https)</option>
                </select></div>
                <div class="form-group"><label for="f-bb-value">Path or link</label><input type="text" id="f-bb-value" value="${escapeHtml(bb?.action?.value || "")}" placeholder="/customer/food or https://…"></div>
              </div>
              <div class="form-group"><label>Position</label>
                <div class="bn-grid9" role="radiogroup" aria-label="Button position">
                  ${BANNER_BTN_POS.map((p) => `<button type="button" data-bb-pos="${p}" aria-label="${p}" class="${bbPos === p ? "is-on" : ""}"><i></i></button>`).join("")}
                </div>
                <input type="hidden" id="f-bb-pos" value="${bbPos}">
              </div>
              <div class="bn-row">
                <div class="form-group"><label for="f-bb-x">Move X <em>px, −200…200</em></label><input type="number" id="f-bb-x" min="-200" max="200" step="1" value="${Number(bb?.offset?.x) || 0}"></div>
                <div class="form-group"><label for="f-bb-y">Move Y <em>px, −200…200</em></label><input type="number" id="f-bb-y" min="-200" max="200" step="1" value="${Number(bb?.offset?.y) || 0}"></div>
              </div>
              <div class="bn-colors">
                <label class="bn-color"><input type="color" id="f-bb-bg" value="${escapeHtml(bbBg)}"><span>Button colour</span></label>
                <label class="bn-color"><input type="color" id="f-bb-fg" value="${escapeHtml(bbFg)}"><span>Button text</span></label>
              </div>
              <div class="form-group"><label for="f-bb-r">Corner radius <output id="bn-bb-r-val">${bbR}px</output></label><input type="range" id="f-bb-r" min="0" max="32" step="1" value="${bbR}"></div>
              <div class="bn-row">
                <div class="form-group"><label for="f-bb-size">Size</label><select id="f-bb-size">
                  ${[["s", "Small"], ["m", "Medium"], ["l", "Large"]].map(([k, l]) => `<option value="${k}" ${bbSize === k ? "selected" : ""}>${l}</option>`).join("")}
                </select></div>
                <div class="form-group"><label for="f-bb-variant">Look</label><select id="f-bb-variant">
                  <option value="filled" ${bbVariant === "filled" ? "selected" : ""}>Filled</option>
                  <option value="outline" ${bbVariant === "outline" ? "selected" : ""}>Outline</option>
                </select></div>
              </div>
            </div>
          </fieldset>

          <fieldset class="bn-sec">
            <legend>Schedule & order</legend>
            <div class="bn-row">
              <div class="form-group"><label for="f-b-end">Hide after <em>optional</em></label><input type="date" id="f-b-end" value="${bannerEndsVal}"></div>
              <div class="form-group"><label for="f-b-o">Position <em>lower shows first</em></label><input type="number" id="f-b-o" value="${Number(b?.order) || 0}"></div>
            </div>
          </fieldset>
          <input type="hidden" id="f-b-ik" value="${escapeHtml(b?.iconKey || "delivery")}">
        </div>
      </div>`,
      "banner",
      id || null
    );
    {
      const $ = (x) => document.getElementById(x);
      const storePick = $("f-b-store-pick");
      if (storePick) {
        if (curShop && ![...storePick.options].some((o) => o.value === curShop)) {
          storePick.insertAdjacentHTML("beforeend", `<option value="${escapeHtml(curShop)}">${escapeHtml(curShop)}</option>`);
        }
        storePick.value = curShop;
        storePick.addEventListener("change", () => ($("f-b-store").value = storePick.value));
      }
      const syncTarget = () => {
        const t = $("f-b-target").value;
        modalBody.querySelectorAll("[data-bn-show]").forEach((el) => (el.hidden = el.getAttribute("data-bn-show") !== t));
      };
      $("f-b-target").addEventListener("change", syncTarget);
      syncTarget();
      const syncCta = () => ($("f-b-cc").disabled = $("f-b-ctadef").checked);
      $("f-b-ctadef").addEventListener("change", syncCta);
      syncCta();
      $("f-b-a-toggle").addEventListener("change", (e) => ($("f-b-a").value = e.target.checked ? "true" : "false"));
      modalBody.querySelectorAll("[data-bn-align]").forEach((btn) =>
        btn.addEventListener("click", () => {
          $("f-b-al").value = btn.getAttribute("data-bn-align");
          modalBody.querySelectorAll("[data-bn-align]").forEach((x) => x.classList.toggle("is-on", x === btn));
          updateBannerPreview();
        })
      );
      $("f-b-ov").addEventListener("input", (e) => ($("bn-ov-val").textContent = `${e.target.value}%`));
      $("f-bb-on").addEventListener("change", (e) => (modalBody.querySelector(".bn-bb").hidden = !e.target.checked));
      $("f-bb-r").addEventListener("input", (e) => ($("bn-bb-r-val").textContent = `${e.target.value}px`));
      modalBody.querySelectorAll("[data-bb-pos]").forEach((btn) =>
        btn.addEventListener("click", () => {
          $("f-bb-pos").value = btn.getAttribute("data-bb-pos");
          modalBody.querySelectorAll("[data-bb-pos]").forEach((x) => x.classList.toggle("is-on", x === btn));
          updateBannerPreview();
        })
      );
      $("f-b-img").addEventListener("change", (e) => {
        const f = e.target.files?.[0];
        $("bn-file-name").textContent = f ? f.name : b?.imageUrl ? "Replace image" : "Choose an image";
      });
      modalBody.querySelectorAll("[data-count-for]").forEach((c) => {
        const inp = $(c.getAttribute("data-count-for"));
        inp.addEventListener("input", () => (c.textContent = `${inp.value.length}/${inp.maxLength}`));
      });
    }
    modalBody.oninput = updateBannerPreview;
    modalBody.onchange = updateBannerPreview;
    updateBannerPreview();
    modalSave.style.display = "inline-flex";
  }

  /** Admin-created home banner = an already-approved `offers` doc (what the customer carousel reads). */
  function openOfferModal() {
    const shops = [...cache.vendors]
      .filter((v) => v.id)
      .sort((a, b) => String(a.name || a.id).localeCompare(String(b.name || b.id)));
    if (shops.length === 0) {
      alert("No shops loaded yet. Open the Shops page once, then try again.");
      return;
    }
    const shopOpts = shops
      .map((v) => `<option value="${escapeHtml(v.id)}">${escapeHtml(v.name || v.shopName || v.id)}</option>`)
      .join("");
    const defaultEnd = new Date(Date.now() + 7 * 86400000).toISOString().slice(0, 10);
    openModal(
      "New home banner",
      `<p style="color:var(--muted);margin-top:0">Shows in the customer app home carousel right away. Customers tap “Order now” to open this shop.</p>
      <div class="form-group"><label>Shop</label><select id="f-o-shop">${shopOpts}</select></div>
      <div class="form-group"><label>Title</label><input type="text" id="f-o-t" maxlength="120" placeholder="e.g. Family Pizza Deal"></div>
      <div class="form-group"><label>Description (optional)</label><input type="text" id="f-o-d" maxlength="200"></div>
      <div class="form-group"><label>Price (LKR)</label><input type="number" id="f-o-p" min="0" step="1" value="0"></div>
      <div class="form-group"><label>Banner image (wide landscape, JPG/PNG/WebP, under 10MB)</label><input type="file" id="f-o-img" accept="image/png,image/jpeg,image/webp"></div>
      <div class="form-group"><label>Ends on</label><input type="date" id="f-o-end" value="${defaultEnd}"></div>
      <div class="form-group"><label>Sort order (lower = first)</label><input type="number" id="f-o-o" value="0"></div>`,
      "offer-new",
      null
    );
    modalSave.style.display = "inline-flex";
  }

  async function saveNewOfferFromModal() {
    const storeId = document.getElementById("f-o-shop").value;
    const vendor = cache.vendors.find((v) => v.id === storeId);
    const title = document.getElementById("f-o-t").value.trim();
    const description = document.getElementById("f-o-d").value.trim();
    const priceLkr = Math.max(0, Math.round(Number(document.getElementById("f-o-p").value) || 0));
    const file = document.getElementById("f-o-img").files[0];
    const endStr = document.getElementById("f-o-end").value;
    const order = Number(document.getElementById("f-o-o").value) || 0;
    if (!storeId || !vendor) throw new Error("Pick a shop.");
    if (!title) throw new Error("Title is required.");
    if (!file) throw new Error("Choose a banner image.");
    if (!endStr) throw new Error("Choose an end date.");
    const endsAt = new Date(`${endStr}T23:59:59`);
    if (endsAt.getTime() <= Date.now()) throw new Error("End date must be in the future.");
    const ref = db.collection(COL.offers).doc();
    const ext = storageExtFromFile(file);
    const contentType = ext === "png" ? "image/png" : ext === "webp" ? "image/webp" : "image/jpeg";
    const imgRef = firebaseStorage().ref(`vendor_offers/${storeId}/${ref.id}.${ext}`);
    await imgRef.put(file, { contentType });
    const imageUrl = await imgRef.getDownloadURL();
    const ts = firebase.firestore.FieldValue.serverTimestamp();
    await ref.set({
      storeId,
      storeName: vendor.name || vendor.shopName || storeId,
      title,
      description,
      imageUrl,
      priceLkr,
      endsAt: firebase.firestore.Timestamp.fromDate(endsAt),
      status: "approved",
      order,
      createdBy: auth.currentUser.uid,
      approvedBy: auth.currentUser.uid,
      approvedAt: ts,
      createdAt: ts,
      updatedAt: ts,
    });
    toast("Home banner published", "success");
  }

  function openCouponModal(id) {
    const c = id ? cache.coupons.find((x) => x.id === id) : null;
    const expiresVal =
      c?.expiresAt && typeof c.expiresAt.toDate === "function"
        ? c.expiresAt.toDate().toISOString().slice(0, 10)
        : "";
    openModal(
      id ? `Edit coupon — ${escapeHtml(id)}` : "New coupon",
      `<div class="form-group"><label>Code</label><input type="text" id="f-c-code" value="${escapeHtml(id || "")}" ${id ? "disabled" : ""} placeholder="e.g. WELCOME15" style="text-transform:uppercase"></div>
      <div class="form-group"><label>Discount type</label><select id="f-c-type">
        <option value="flat" ${c?.discountType !== "percent" ? "selected" : ""}>Flat amount (LKR)</option>
        <option value="percent" ${c?.discountType === "percent" ? "selected" : ""}>Percentage (%)</option>
      </select></div>
      <div class="form-group"><label>Value</label><input type="number" id="f-c-value" min="0" step="1" value="${Number(c?.value) || 0}"></div>
      <div class="form-group"><label>Minimum order (LKR, optional)</label><input type="number" id="f-c-min" min="0" step="1" value="${c?.minSubtotalLkr != null ? Number(c.minSubtotalLkr) : ""}"></div>
      <div class="form-group"><label>Max discount cap (LKR, optional — percent coupons)</label><input type="number" id="f-c-maxdisc" min="0" step="1" value="${c?.maxDiscountLkr != null ? Number(c.maxDiscountLkr) : ""}"></div>
      <div class="form-group"><label>Expires on (optional)</label><input type="date" id="f-c-expires" value="${expiresVal}"></div>
      <div class="form-group"><label>Max total uses (optional, blank = unlimited)</label><input type="number" id="f-c-maxuses" min="1" step="1" value="${c?.maxUses != null ? Number(c.maxUses) : ""}"></div>
      <div class="form-group"><label>Max uses per customer (optional, blank = unlimited)</label><input type="number" id="f-c-percustomer" min="1" step="1" value="${c?.perCustomerLimit != null ? Number(c.perCustomerLimit) : ""}"></div>
      <div class="form-group"><label>Active</label><select id="f-c-active"><option value="true" ${c?.active !== false ? "selected" : ""}>Yes</option><option value="false" ${c && c.active === false ? "selected" : ""}>No</option></select></div>`,
      "coupon",
      id || null
    );
    modalSave.style.display = "inline-flex";
  }

  function colorToHexInput(val) {
    if (val == null) return "";
    if (typeof val === "number") {
      const hex = (val & 0xffffff).toString(16).padStart(6, "0");
      return hex.toUpperCase();
    }
    const s = String(val).replace(/^#/, "").trim();
    return s.length === 6 ? s.toUpperCase() : "";
  }

  function rpRow(label, value, cls = "") {
    const v = value == null || value === "" ? "—" : String(value);
    return `<div class="${cls}"><dt>${escapeHtml(label)}</dt><dd>${escapeHtml(v)}</dd></div>`;
  }

  function rpExpiryState(val) {
    let d = null;
    try {
      if (val && typeof val.toDate === "function") d = val.toDate();
      else if (val && val.seconds != null) d = new Date(val.seconds * 1000);
      else if (typeof val === "string" && val.trim()) d = new Date(val);
    } catch (_) {}
    if (!d || Number.isNaN(d.getTime())) return { key: "none", label: "No date" };
    const days = (d.getTime() - Date.now()) / 86400000;
    if (days < 0) return { key: "expired", label: "Expired" };
    if (days <= 30) return { key: "soon", label: `${Math.ceil(days)}d left` };
    return { key: "ok", label: "Valid" };
  }

  function openRiderDetailView(id) {
    const r = cache.riders.find((x) => x.id === id);
    if (!r) return;

    const name = riderDisplayName(r);
    const phone = compactText(r.phone, r.phoneNumber);
    const extraPhone = compactText(r.extraPhone);
    const email = compactText(r.email);
    const address = compactText(r.address, r.city);
    const approval = riderRegistrationStatus(r);
    const isApproved = approval === "approved" || approval === "active";
    const isRejected = approval === "rejected";
    const license = riderLicense(r);
    const insurance = riderInsurance(r);
    const revenue = riderRevenueLicence(r);
    const ownership = riderOwnership(r);
    const vehicle = riderVehicleInfo(r);
    const location = readLatLng(r);
    const locationLabel = location
      ? `${location.lat.toFixed(5)}, ${location.lng.toFixed(5)}`
      : "—";
    const regComplete = r.registrationComplete === true ? "Yes" : "No";
    const ownerBlock = ownership.isOwner === false
      ? `${orderDetailLine("Owner name", ownership.ownerName || "—")}
              ${orderDetailLine("Owner contact", ownership.ownerContact || "—")}`
      : orderDetailLine("Vehicle owner", "Registered rider");
    const rejectionNote = compactText(r.rejectionNote);
    const json = JSON.stringify(r, null, 2);
    const cashInHand = riderCashInHand(r);
    const owed = Number(r.cashOwedToAdminLkr) || 0;
    const pending = Number(r.cashPendingSettlementLkr) || 0;
    const advance = Number(r.cashAdvanceCreditLkr) || 0;
    const onHold = r.cashHoldActive === true;
    const vehicleTitle = [vehicle.brand, vehicle.model].filter(Boolean).join(" ") || riderVehicleTypeLabel(r.vehicleType);
    const docs = [
      { label: "Driving licence", sub: license.number || "", expiry: license.expiry, links: [[license.frontUrl, "Front"], [license.backUrl, "Back"]] },
      { label: "Insurance", sub: "", expiry: insurance.expiry, links: [[insurance.photoUrl, "View"]] },
      { label: "Revenue licence", sub: "", expiry: revenue.expiry, links: [[revenue.photoUrl, "View"]] },
    ].map((d) => ({ ...d, state: rpExpiryState(d.expiry) }));
    const alerts = [];
    if (rejectionNote) alerts.push(["danger", `Rejected: ${rejectionNote}`]);
    if (onHold) alerts.push(["danger", `Not accepting jobs — over an owed limit since ${fmtTs(r.cashHoldSince)}`]);
    if (r.registrationComplete !== true) alerts.push(["warn", "Registration not finished in the rider app"]);
    docs.forEach((d) => {
      if (d.state.key === "expired") alerts.push(["danger", `${d.label} expired on ${fmtDate(d.expiry)}`]);
      else if (d.state.key === "soon") alerts.push(["warn", `${d.label} expires on ${fmtDate(d.expiry)}`]);
    });
    const telHref = phone ? `tel:${String(phone).replace(/[^+\d]/g, "")}` : "";

    openModal(
      "Rider profile",
      `<div class="rp">
        <header class="rp-hero">
          <div class="rp-hero__id">
            ${riderAvatarHtml(r, "rider-avatar--xl")}
            <div class="rp-hero__text">
              <div class="rp-hero__badges">${riderStatusBadge(r.status)}<span class="rp-dot ${r.online === true ? "is-on" : ""}">${r.online === true ? "Online" : "Offline"}</span></div>
              <h4>${escapeHtml(name)}</h4>
              <p>${telHref ? `<a href="${escapeHtml(telHref)}">${escapeHtml(phone)}</a>` : "No phone"}${extraPhone ? ` · ${escapeHtml(extraPhone)}` : ""}${email ? ` · ${escapeHtml(email)}` : ""}</p>
            </div>
          </div>
          <div class="rp-hero__actions">
            <button type="button" class="btn btn-primary btn-sm" data-detail-approve-rider="${escapeHtml(r.id)}" ${isApproved ? "disabled" : ""}>${isApproved ? "Approved" : "Approve"}</button>
            <button type="button" class="btn btn-ghost btn-sm" data-detail-reject-rider="${escapeHtml(r.id)}" ${isRejected ? "disabled" : ""}>Reject</button>
            <button type="button" class="btn btn-ghost btn-sm" data-detail-edit-rider="${escapeHtml(r.id)}">Edit</button>
          </div>
          <dl class="rp-hero__facts">
            <div><dt>Vehicle</dt><dd>${escapeHtml(riderVehicleTypeLabel(r.vehicleType))}${r.vehicleNumber ? ` · <span class="rp-plate">${escapeHtml(r.vehicleNumber)}</span>` : ""}</dd></div>
            <div><dt>Services</dt><dd class="rider-service-tags">${riderServicesHtml(r)}</dd></div>
            <div><dt>Joined</dt><dd>${escapeHtml(fmtDate(r.createdAt))}</dd></div>
            <div><dt>Registration</dt><dd>${r.registrationComplete === true ? "Complete" : "Incomplete"}</dd></div>
          </dl>
        </header>

        ${alerts.length ? `<ul class="rp-alerts">${alerts.map(([t, m]) => `<li class="rp-alert rp-alert--${t}">${escapeHtml(m)}</li>`).join("")}</ul>` : ""}

        <div class="rp-kpis">
          <div class="rp-kpi"><span>Cash in hand</span><strong>${escapeHtml(fmtMoney(cashInHand))}</strong><small>Collected, unsettled</small></div>
          <div class="rp-kpi ${owed > 0 ? "rp-kpi--warn" : ""}"><span>Owed to admin</span><strong>${escapeHtml(fmtMoney(owed))}</strong><small>${advance > 0 ? `Advance credit ${escapeHtml(fmtMoney(advance))}` : escapeHtml(riderOwedSplitText(r) || "To be handed over")}</small></div>
          <div class="rp-kpi"><span>Awaiting confirm</span><strong>${escapeHtml(fmtMoney(pending))}</strong><small>Handover pending</small></div>
          <div class="rp-kpi ${onHold ? "rp-kpi--danger" : "rp-kpi--ok"}"><span>Accepting jobs</span><strong>${onHold ? "No" : "Yes"}</strong><small>${onHold ? "Over an owed limit" : "Within both limits"}</small></div>
        </div>

        <div class="rp-grid">
          <div class="rp-col">
            <section class="rp-card">
              <h5>Personal</h5>
              <dl class="rp-list">
                ${rpRow("Full name", name)}
                ${rpRow("NIC", r.nicNumber)}
                ${rpRow("Address", address)}
                ${rpRow("Language", riderLanguageLabel(r.preferredLanguage))}
              </dl>
            </section>

            <section class="rp-card">
              <h5>Vehicle <span class="rp-card__sub">${escapeHtml(vehicleTitle)}</span></h5>
              <dl class="rp-list rp-list--2">
                ${rpRow("Type", riderVehicleTypeLabel(r.vehicleType))}
                ${rpRow("Number plate", r.vehicleNumber)}
                ${rpRow("Brand", vehicle.brand)}
                ${rpRow("Model", vehicle.model)}
                ${rpRow("Colour", vehicle.color)}
                ${rpRow("Year", vehicle.yearMade != null ? String(vehicle.yearMade) : "")}
                ${rpRow("Owner", ownership.isOwner === false ? ownership.ownerName || "Someone else" : "Rider")}
                ${ownership.isOwner === false ? rpRow("Owner contact", ownership.ownerContact) : ""}
              </dl>
              ${riderVehiclePhotosHtml(r)}
            </section>

            <section class="rp-card">
              <h5>Identity documents</h5>
              ${riderIdentityDocsHtml(r)}
            </section>
          </div>

          <aside class="rp-col">
            <section class="rp-card">
              <h5>Licences & compliance</h5>
              <ul class="rp-docs">
                ${docs.map((d) => `<li>
                  <div><strong>${escapeHtml(d.label)}</strong><small>${d.sub ? `${escapeHtml(d.sub)} · ` : ""}Expires ${escapeHtml(fmtDate(d.expiry))}</small></div>
                  <span class="rp-pill rp-pill--${d.state.key}">${escapeHtml(d.state.label)}</span>
                  <div class="rp-docs__links">${d.links.filter(([u]) => u).map(([u, l]) => riderDocLink(u, l)).join("") || '<span class="rider-profile-empty">No photo</span>'}</div>
                </li>`).join("")}
              </ul>
            </section>

            <section class="rp-card">
              <h5>Account</h5>
              <dl class="rp-list">
                ${rpRow("Rider ID", r.id, "rp-mono")}
                ${(r.uid && r.uid !== r.id) ? rpRow("UID", r.uid, "rp-mono") : ""}
                ${rpRow("Phone verified", r.phoneVerified === true ? "Yes" : "No")}
                ${rpRow("Approved", fmtTs(r.approvedAt))}
                ${rpRow("Last updated", fmtTs(r.updatedAt))}
                ${rpRow("Last location", locationLabel)}
              </dl>
            </section>

            <p class="rp-footnote">Riders edit their own profile in the BRUM Rider app. Approving lets them take jobs.</p>
          </aside>
        </div>

        <details class="customer-profile-raw">
          <summary>Technical profile data</summary>
          <pre>${escapeHtml(json)}</pre>
        </details>
      </div>`,
      "rider-profile",
      id
    );
    modalSave.style.display = "none";
  }

  function openRiderModal(id) {
    const r = id ? cache.riders.find((x) => x.id === id) : null;
    const name = r?.fullName || r?.displayName || r?.name || "";
    const phone = r?.phoneNumber || r?.phone || "";
    openModal(
      id ? "Edit rider" : "New rider",
      `<div class="form-group"><label>Name</label><input type="text" id="f-r-name" value="${escapeHtml(name)}"></div>
      <div class="form-group"><label>Phone</label><input type="text" id="f-r-phone" value="${escapeHtml(phone)}"></div>
      <div class="form-group"><label>Vehicle</label><input type="text" id="f-r-veh" value="${escapeHtml(r?.vehicle || r?.vehicleType || "Bike")}"></div>
      <div class="form-group"><label>Latitude (optional)</label><input type="text" id="f-r-lat" value="${r?.latitude != null ? r.latitude : ""}"></div>
      <div class="form-group"><label>Longitude (optional)</label><input type="text" id="f-r-lng" value="${r?.longitude != null ? r.longitude : ""}"></div>`,
      "rider",
      id || null
    );
    modalSave.style.display = "inline-flex";
  }

  modalSave.addEventListener("click", async () => {
    if (modalMode === "readonly") {
      closeModal();
      modalSave.style.display = "inline-flex";
      return;
    }
    if (modalMode === "product-pick-shop") {
      modalSave.disabled = true;
      try {
        advanceProductShopStep();
      } catch (e) {
        alert(e.message || String(e));
      } finally {
        modalSave.disabled = false;
      }
      return;
    }
    modalSave.disabled = true;
    try {
      await handleModalSave();
      closeModal();
      modalSave.style.display = "inline-flex";
      await loadViewData(currentView);
      if (currentView !== "dashboard") await loadOrders();
      if (currentView !== "dashboard") renderDashboard();
    } catch (e) {
      toast(e.message || "Could not save.", "error");
    } finally {
      modalSave.disabled = false;
    }
  });

  async function handleModalSave() {
    if (modalMode === "assign-rider") return;
    if (modalMode === "order-edit" && modalEditId) {
      const o = (typeof window.findOrder === "function" && window.findOrder(modalEditId)) || {};
      const status = document.getElementById("f-ord-status").value;
      const riderEl = document.getElementById("f-ord-rider");
      const riderRaw = riderEl ? riderEl.value.trim() : "";
      const reason = (document.getElementById("f-ord-reason")?.value || "").trim();
      const overrideTotal = !!document.getElementById("f-ord-override-total")?.checked;
      const moneyInputs = {
        subtotal: "f-ord-sub",
        discount: "f-ord-disc",
        orderCommissionLkr: "f-ord-commission",
        baseDeliveryFeeLkr: "f-ord-base-fee",
        riderCommissionLkr: "f-ord-rider-fee",
        deliveryFee: "f-ord-fee",
        total: "f-ord-total",
      };
      const money = {};
      for (const [field, elId] of Object.entries(moneyInputs)) {
        const el = document.getElementById(elId);
        if (!el) continue;
        const raw = String(el.value).trim();
        const n = Number(raw);
        if (raw === "" || !Number.isFinite(n) || n < 0 || !Number.isInteger(n)) {
          throw new Error(`${field}: enter a whole number (0 or more).`);
        }
        if (n !== (Number(o[field]) || 0)) money[field] = n;
      }
      if (money.total !== undefined && !overrideTotal) {
        throw new Error('Total is calculated by the server. Tick "Override total" (and give a reason) to set it by hand.');
      }
      const curRider = String(o.riderId || o.assignedRiderId || "");
      const curStatus = String(o.status || "").toLowerCase();
      const patch = { ...money };
      if (riderEl && riderRaw !== curRider) patch.riderId = riderRaw || null;
      const statusChanged = status !== curStatus;
      const hasOther = Object.keys(patch).length > 0;
      if (!statusChanged && !hasOther) {
        toast("No changes to save.", "info");
        return;
      }
      if (Object.keys(money).length > 0 && reason.length < 3) {
        throw new Error("Enter a reason (min 3 characters) when changing money fields.");
      }
      // status=delivered must be sent alone, so apply other edits first.
      if (hasOther) {
        await callAdmin("adminUpdateOrder", { orderId: modalEditId, patch, overrideTotal, reason });
      }
      if (statusChanged) {
        await callAdmin("adminUpdateOrder", { orderId: modalEditId, patch: { status }, reason });
      }
      toast("Order updated.", "success");
    }
    if (modalMode === "order-create") {
      const customerId = document.getElementById("f-no-cust").value.trim();
      const vendorId = document.getElementById("f-no-vend").value.trim();
      const storeName = document.getElementById("f-no-store").value.trim();
      const status = document.getElementById("f-no-status").value;
      const total = Number(document.getElementById("f-no-total").value) || 0;
      const line1 = document.getElementById("f-no-l1").value.trim();
      const city = document.getElementById("f-no-city").value.trim();
      const phone = document.getElementById("f-no-phone").value.trim();
      if (!customerId || !vendorId || !storeName || total < 1 || !line1 || !city || phone.length < 8) {
        throw new Error("Fill all required fields (phone min 8 chars).");
      }
      const payload = {
        customerId,
        vendorId,
        vendorStoreId: vendorId,
        storeName,
        status,
        paymentMethod: "cashOnDelivery",
        fulfillmentMode: "delivery",
        items: [
          {
            productKey: "manual",
            productName: "Manual order",
            storeId: vendorId,
            storeName,
            imageUrl: "",
            selectedSize: "",
            quantity: 1,
            basePrice: total,
            sizePriceDelta: 0,
            extras: [],
            unitPrice: total,
            lineTotal: total,
          },
        ],
        subtotal: total,
        discount: 0,
        orderCommissionLkr: 0,
        baseDeliveryFeeLkr: 0,
        riderCommissionLkr: 0,
        deliveryFee: 0,
        total,
        deliveryAddress: { line1, line2: "", city, phone },
        deliveryNote: "",
        specialInstructions: "",
        createdAt: firebase.firestore.FieldValue.serverTimestamp(),
      };
      await db.collection(COL.orders).add(payload);
    }
    if (modalMode === "vendor") {
      const name = document.getElementById("f-v-name").value.trim();
      const tag = document.getElementById("f-v-tag").value.trim();
      const eta = document.getElementById("f-v-eta").value.trim();
      const rating = Number(document.getElementById("f-v-rat").value) || 0;
      const imageUrl = document.getElementById("f-v-img").value.trim();
      const fee = Number(document.getElementById("f-v-fee").value) || 0;
      const latStr = document.getElementById("f-v-lat").value.trim();
      const lngStr = document.getElementById("f-v-lng").value.trim();
      const active = document.getElementById("f-v-act").value === "true";
      if (!name) throw new Error("Vendor name required.");
      const data = {
        name,
        tag: tag || "General",
        category: tag || "General",
        eta: eta || "N/A",
        rating,
        imageUrl,
        deliveryFee: fee,
        active,
      };
      const lat = parseFloat(latStr);
      const lng = parseFloat(lngStr);
      if (!Number.isNaN(lat) && !Number.isNaN(lng)) {
        data.location = new firebase.firestore.GeoPoint(lat, lng);
      }
      if (modalEditId) await db.collection(COL.vendors).doc(modalEditId).set(data, { merge: true });
      else await db.collection(COL.vendors).doc().set(data);
    }
    if (modalMode === "product") {
      await saveProductFromModal();
    }
    if (modalMode === "offer-new") {
      await saveNewOfferFromModal();
    }
    if (modalMode === "banner") {
      const title = document.getElementById("f-b-t").value.trim() || "Banner";
      const subtitle = document.getElementById("f-b-s").value.trim() || "";
      const sc = document.getElementById("f-b-sc").value.replace(/#/g, "").trim();
      const ec = document.getElementById("f-b-ec").value.replace(/#/g, "").trim();
      const iconKey = document.getElementById("f-b-ik").value.trim() || "delivery";
      const order = Number(document.getElementById("f-b-o").value) || 0;
      const active = document.getElementById("f-b-a").value === "true";
      const parseHex = (h) => {
        const n = parseInt(h.length === 6 ? h : "000000", 16);
        return Number.isNaN(n) ? 0xff2563eb : 0xff000000 | n;
      };
      const badge = document.getElementById("f-b-badge").value.trim();
      const ctaLabel = document.getElementById("f-b-cta").value.trim();
      const targetKind = document.getElementById("f-b-target").value;
      const customRoute = document.getElementById("f-b-route").value.trim();
      const urlRoute = document.getElementById("f-b-url").value.trim();
      const storeId = document.getElementById("f-b-store").value.trim();
      const endStr = document.getElementById("f-b-end").value;
      const file = document.getElementById("f-b-img").files[0];
      const removeImg = document.getElementById("f-b-rmimg")?.checked === true;
      if (targetKind === "custom" && !customRoute.startsWith("/")) {
        throw new Error("Custom app path must start with “/”.");
      }
      if (targetKind === "url" && !/^https?:\/\/\S+$/i.test(urlRoute)) {
        throw new Error("Website link must start with http:// or https://");
      }
      const tc = document.getElementById("f-b-tc").value.replace(/#/g, "").trim();
      const cc = document.getElementById("f-b-cc").value.replace(/#/g, "").trim();
      const ctaDefault = document.getElementById("f-b-ctadef").checked;
      const bbRead = readBannerButtonForm();
      if (bbRead.error) throw new Error(bbRead.error);
      const del = firebase.firestore.FieldValue.delete();
      const ref = modalEditId ? db.collection(COL.banners).doc(modalEditId) : db.collection(COL.banners).doc();
      const data = {
        button: bbRead.button || del,
        title,
        subtitle,
        badge: badge || del,
        ctaLabel: ctaLabel || del,
        targetRoute: targetKind === "custom" ? customRoute : targetKind === "url" ? urlRoute : targetKind || del,
        targetStoreId: storeId || del,
        endsAt: endStr ? firebase.firestore.Timestamp.fromDate(new Date(`${endStr}T23:59:59`)) : del,
        startColor: parseHex(sc || "2563eb"),
        endColor: parseHex(ec || "1d4ed8"),
        textColor: parseHex(tc || "ffffff"),
        ctaColor: ctaDefault ? del : parseHex(cc || "ff8a00"),
        overlay: Math.min(80, Math.max(0, Number(document.getElementById("f-b-ov").value) || 0)) / 100,
        align: document.getElementById("f-b-al").value,
        hideText: document.getElementById("f-b-hide").checked,
        iconKey,
        order,
        active,
      };
      if (file) {
        if (file.size > 10 * 1024 * 1024) throw new Error("Banner image must be under 10MB.");
        const ext = storageExtFromFile(file);
        const contentType = ext === "png" ? "image/png" : ext === "webp" ? "image/webp" : "image/jpeg";
        const imgRef = firebaseStorage().ref(`banners/${ref.id}.${ext}`);
        await imgRef.put(file, { contentType });
        data.imageUrl = await imgRef.getDownloadURL();
      } else if (removeImg) {
        data.imageUrl = del;
      }
      await ref.set(data, { merge: true });
    }
    if (modalMode === "coupon") {
      const del = firebase.firestore.FieldValue.delete();
      const optionalPositiveInt = (elId) => {
        const raw = document.getElementById(elId).value.trim();
        if (raw === "") return del;
        const n = Math.floor(Number(raw));
        if (!Number.isFinite(n) || n < 0) throw new Error("Enter a valid non-negative number.");
        return n;
      };
      const codeInput = document.getElementById("f-c-code").value.trim().toUpperCase();
      const code = modalEditId || codeInput;
      if (!code || !/^[A-Z0-9_-]{2,32}$/.test(code)) {
        throw new Error("Code must be 2-32 characters: letters, numbers, - or _ only.");
      }
      if (!modalEditId && cache.coupons.some((x) => x.id === code)) {
        throw new Error(`Coupon "${code}" already exists.`);
      }
      const discountType = document.getElementById("f-c-type").value === "percent" ? "percent" : "flat";
      const value = Math.floor(Number(document.getElementById("f-c-value").value));
      if (!Number.isFinite(value) || value <= 0) {
        throw new Error("Value must be a positive number.");
      }
      const active = document.getElementById("f-c-active").value === "true";
      const expiresRaw = document.getElementById("f-c-expires").value;
      const expiresAt = expiresRaw
        ? firebase.firestore.Timestamp.fromDate(new Date(`${expiresRaw}T23:59:59`))
        : del;
      const data = {
        code,
        discountType,
        value,
        active,
        minSubtotalLkr: optionalPositiveInt("f-c-min"),
        maxDiscountLkr: optionalPositiveInt("f-c-maxdisc"),
        maxUses: optionalPositiveInt("f-c-maxuses"),
        perCustomerLimit: optionalPositiveInt("f-c-percustomer"),
        expiresAt,
      };
      await db.collection(COL.coupons).doc(code).set(data, { merge: true });
    }
    if (modalMode === "job") {
      const existing = modalEditId ? cache.jobs.find((x) => x.id === modalEditId) : null;
      const title = document.getElementById("f-j-title").value.trim();
      const companyName = document.getElementById("f-j-company").value.trim();
      const salary = document.getElementById("f-j-salary").value.trim();
      const category = document.getElementById("f-j-cat").value;
      const type = document.getElementById("f-j-type").value;
      const location = document.getElementById("f-j-loc").value.trim();
      const description = document.getElementById("f-j-desc").value.trim();
      const contactPhone = document.getElementById("f-j-phone").value.trim();
      const whatsapp = document.getElementById("f-j-wa").value.trim();
      const remote = document.getElementById("f-j-remote").checked;
      const urgent = document.getElementById("f-j-urgent").checked;
      const verified = document.getElementById("f-j-verified").checked;
      const status = document.getElementById("f-j-status").value;
      const availableLaborCount = jobLaborLimit({
        availableLaborCount: parseInt(document.getElementById("f-j-labor").value, 10),
      });
      if (!title || title.length < 3) throw new Error("Job title required (min 3 characters).");
      if (!companyName) throw new Error("Company name required.");
      if (!salary) throw new Error("Salary required.");
      if (!location) throw new Error("Location required.");
      if (description.length < 10) throw new Error("Description min 10 characters.");
      if (contactPhone.length < 8) throw new Error("Valid contact phone required.");
      const uid = auth.currentUser.uid;
      const now = firebase.firestore.Timestamp.now();
      const expiresAt = firebase.firestore.Timestamp.fromMillis(
        now.toMillis() + 30 * 24 * 60 * 60 * 1000
      );
      const data = {
        title,
        companyName,
        salary,
        category,
        type,
        location,
        description,
        contactPhone,
        userId: existing?.userId || uid,
        status,
        remote,
        urgent,
        verified,
        availableLaborCount,
        responsibilities: existing?.responsibilities || "",
        schedule: existing?.schedule || "",
        skills: existing?.skills || [],
        city: existing?.city || "",
        viewCount: existing?.viewCount || 0,
        reportedCount: existing?.reportedCount || 0,
        expiresAt: existing?.expiresAt || expiresAt,
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      };
      if (whatsapp) data.whatsapp = whatsapp;
      if (modalEditId) {
        await db.collection(COL.jobs).doc(modalEditId).set(data, { merge: true });
      } else {
        data.createdAt = now;
        data.expiresAt = expiresAt;
        if (status === "active") {
          data.approvedAt = now;
        }
        await db.collection(COL.jobs).add(data);
      }
    }
    if (modalMode === "rider") {
      const name = document.getElementById("f-r-name").value.trim();
      const phone = document.getElementById("f-r-phone").value.trim();
      const vehicle = document.getElementById("f-r-veh").value.trim() || "Bike";
      const latStr = document.getElementById("f-r-lat").value.trim();
      const lngStr = document.getElementById("f-r-lng").value.trim();
      const data = { fullName: name, displayName: name, phoneNumber: phone, phone, vehicle, vehicleType: vehicle };
      const lat = parseFloat(latStr);
      const lng = parseFloat(lngStr);
      if (!Number.isNaN(lat) && !Number.isNaN(lng)) {
        data.latitude = lat;
        data.longitude = lng;
        data.currentLocation = new firebase.firestore.GeoPoint(lat, lng);
      }
      if (modalEditId) await db.collection(COL.riders).doc(modalEditId).set(data, { merge: true });
      else await db.collection(COL.riders).add(data);
    }
  }

  // deleteOrder moved to js/views/orders.js (Phase 2 file-split) —
  // exposed as window.deleteOrder there.

  async function deleteVendor(id) {
    if (!confirm(`Delete vendor ${id}?`)) return;
    await db.collection(COL.vendors).doc(id).delete();
    await loadViewData("vendors");
  }

  async function refreshAfterVendorChange() {
    await loadVendors();
    if (currentView === "approvals") renderShopApprovals();
    if (currentView === "vendors") renderVendors();
    if (currentView === "dashboard") renderDashboard();
    updateAllApprovalBadges();
    updateDashboardQuickActions();
  }

  async function refreshAfterJobChange() {
    await loadJobs();
    if (currentView === "approvals") renderJobApprovals();
    if (currentView === "jobs") {
      await loadJobApplications();
      renderPublishedJobs();
    }
    if (currentView === "dashboard") renderDashboard();
    updateAllApprovalBadges();
    updateDashboardQuickActions();
  }

  async function approveVendor(id) {
    if (!id) return;
    await db.collection(COL.vendors).doc(id).set(
      {
        approvalStatus: "approved",
        active: true,
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
    await refreshAfterVendorChange();
    toast("Shop approved.", "success");
  }

  async function rejectVendor(id) {
    if (!id) return;
    const reason = prompt("Optional rejection note (or leave blank):", "");
    await db.collection(COL.vendors).doc(id).set(
      {
        approvalStatus: "rejected",
        active: false,
        rejectionNote: reason ? String(reason).trim() : "",
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
    await refreshAfterVendorChange();
  }

  // Routed through Cloud Function callables (not a raw Firestore write) so
  // there's a server-side audit trail (approvedBy/rejectedBy) and the same
  // action also fires the job-poster notification (onJobStatusUpdatedNotify).
  async function approveJob(id) {
    if (!id) return;
    try {
      await functionsClient.httpsCallable("approveJobPost")({ jobId: id });
      await refreshAfterJobChange();
      toast("Job published.", "success");
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  async function rejectJob(id) {
    if (!id) return;
    const reason = prompt("Optional rejection note (or leave blank):", "");
    try {
      await functionsClient.httpsCallable("rejectJobPost")({
        jobId: id,
        note: reason ? String(reason).trim() : "",
      });
      await refreshAfterJobChange();
      toast("Job rejected.", "success");
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  async function deleteJob(id) {
    if (!id || !confirm(`Delete job ${id}?`)) return;
    await db.collection(COL.jobs).doc(id).delete();
    await refreshAfterJobChange();
  }

  async function approveRider(id) {
    if (!id) return;
    await callAdmin("adminApproveRider", { riderId: id });
    await loadRiders();
    if (currentView === "approvals") renderRiderApprovals();
    if (currentView === "riders") renderRiders();
    if (currentView === "dashboard") renderDashboard();
    updatePendingRiderNavBadge();
    toast("Rider approved. The free trial is granted automatically.", "success");
  }

  async function rejectRider(id) {
    if (!id) return;
    const reason = prompt("Optional rejection note (or leave blank):", "");
    await db.collection(COL.riders).doc(id).set(
      {
        status: "rejected",
        online: false,
        rejectionNote: reason ? String(reason).trim() : "",
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
    await loadRiders();
    if (currentView === "approvals") renderRiderApprovals();
    if (currentView === "riders") renderRiders();
    updatePendingRiderNavBadge();
  }

  async function deleteProduct(id) {
    if (!confirm(`Delete product ${id}?`)) return;
    await db.collection(COL.products).doc(id).delete();
    await loadViewData("products");
  }

  async function deleteBanner(id) {
    if (!confirm(`Delete banner ${id}?`)) return;
    await db.collection(COL.banners).doc(id).delete();
    await loadViewData("banners");
  }

  async function deleteCoupon(id) {
    if (!confirm(`Delete coupon ${id}? This cannot be undone.`)) return;
    await db.collection(COL.coupons).doc(id).delete();
    await loadViewData("coupons");
  }

  async function deleteShopCategory(id) {
    const q = await db.collection(COL.shopTypes).where("categoryId", "==", id).limit(1).get(FS_GET_SERVER);
    if (!q.empty) {
      alert("This category still has shop types. Delete or reassign those first.");
      return;
    }
    if (!confirm(`Delete shop category? (${id})`)) return;
    await db.collection(COL.shopCategories).doc(id).delete();
    await loadViewData("shop-types");
  }

  async function deleteShopType(id) {
    if (!confirm(`Delete this shop type? (${id})`)) return;
    await db.collection(COL.shopTypes).doc(id).delete();
    await loadViewData("shop-types");
  }

  async function deleteGroceryAisle(id) {
    if (!id) return;
    const row = cache.groceryAisles.find((x) => x.id === id);
    const label = row?.label || id;
    if (!confirm(`Delete grocery aisle "${label}"?`)) return;
    await db.collection(COL.groceryAisles).doc(id).delete();
    await loadGroceryAisles();
    renderGroceryAisles();
    toast("Aisle deleted", "success");
  }

  async function editGroceryAisle(id) {
    if (!id) return;
    const row = cache.groceryAisles.find((x) => x.id === id);
    if (!row) return;
    const nextLabel = window.prompt("Aisle label (1–80 characters)", String(row.label || ""));
    if (nextLabel === null) return;
    const label = String(nextLabel).trim();
    if (!label || label.length > 80) {
      toast("Enter a label (1–80 characters).", "warning");
      return;
    }
    const orderRaw = window.prompt("Order (number)", String(Number(row.order) || 0));
    if (orderRaw === null) return;
    const order = Number(orderRaw);
    if (!Number.isFinite(order)) {
      toast("Order must be a number.", "warning");
      return;
    }
    try {
      await db.collection(COL.groceryAisles).doc(id).update({
        label,
        order,
        active: row.active !== false,
      });
      await loadGroceryAisles();
      renderGroceryAisles();
      toast("Aisle updated", "success");
    } catch (err) {
      alert(err.message || String(err));
    }
  }

  async function addGroceryAisleFromWebForm() {
    const input = document.getElementById("grocery-aisle-new-label");
    const btn = document.getElementById("btn-add-grocery-aisle");
    const status = document.getElementById("grocery-aisle-save-status");
    if (!input || !btn) return;
    const label = String(input.value || "").trim();
    if (!label || label.length > 80) {
      toast("Enter an aisle label (1–80 characters).", "warning");
      return;
    }
    btn.disabled = true;
    if (status) status.textContent = "Saving…";
    try {
      let nextOrder = 0;
      try {
        const top = await db
          .collection(COL.groceryAisles)
          .orderBy("order", "desc")
          .limit(1)
          .get(FS_GET_SERVER);
        if (!top.empty) {
          const o = top.docs[0].data().order;
          if (typeof o === "number") nextOrder = o + 1;
        }
      } catch (_) {
        const snap = await db.collection(COL.groceryAisles).limit(200).get(FS_GET_SERVER);
        snap.docs.forEach((d) => {
          const o = Number(d.data().order) || 0;
          if (o >= nextOrder) nextOrder = o + 1;
        });
      }
      await db.collection(COL.groceryAisles).add({
        label,
        order: nextOrder,
        active: true,
      });
      input.value = "";
      if (status) {
        status.textContent = "Saved.";
        setTimeout(() => {
          if (status) status.textContent = "";
        }, 2500);
      }
      await loadGroceryAisles();
      renderGroceryAisles();
    } catch (err) {
      alert(err && err.message ? err.message : String(err));
      if (status) status.textContent = "";
    } finally {
      btn.disabled = false;
    }
  }

  async function seedGroceryAislesDefaults() {
    const btn = document.getElementById("btn-seed-grocery-aisles");
    const status = document.getElementById("grocery-aisle-save-status");
    await loadGroceryAisles();
    if (cache.groceryAisles.length > 0) {
      toast("Aisles already exist. Seed is only for an empty collection.", "warning");
      renderGroceryAisles();
      return;
    }
    if (!confirm("Add default grocery aisles (Fresh Produce, Dairy, …)?")) return;
    if (btn) btn.disabled = true;
    if (status) status.textContent = "Seeding…";
    try {
      const batch = db.batch();
      DEFAULT_GROCERY_AISLES.forEach((label, i) => {
        const ref = db.collection(COL.groceryAisles).doc();
        batch.set(ref, { label, order: i, active: true });
      });
      await batch.commit();
      if (status) {
        status.textContent = "Defaults saved.";
        setTimeout(() => {
          if (status) status.textContent = "";
        }, 2500);
      }
      await loadGroceryAisles();
      renderGroceryAisles();
      toast("Default aisles added", "success");
    } catch (err) {
      alert(err && err.message ? err.message : String(err));
      if (status) status.textContent = "";
    } finally {
      if (btn) btn.disabled = false;
    }
  }

  async function addShopCategoryFromWebForm() {
    const input = document.getElementById("shop-category-new-label");
    const groceryInput = document.getElementById("shop-category-new-is-grocery");
    const btn = document.getElementById("btn-add-shop-category");
    const status = document.getElementById("shop-category-save-status");
    if (!input || !btn) return;
    const label = String(input.value || "").trim();
    const isGrocery = !!groceryInput?.checked;
    if (!label || label.length > 80) {
      toast("Enter a category label (1–80 characters).", "warning");
      return;
    }
    btn.disabled = true;
    if (status) status.textContent = "Saving…";
    try {
      let nextOrder = 0;
      try {
        const top = await db
          .collection(COL.shopCategories)
          .orderBy("order", "desc")
          .limit(1)
          .get(FS_GET_SERVER);
        if (!top.empty) {
          const o = top.docs[0].data().order;
          if (typeof o === "number") nextOrder = o + 1;
        }
      } catch (_) {
        const snap = await db.collection(COL.shopCategories).limit(200).get(FS_GET_SERVER);
        snap.docs.forEach((d) => {
          const o = Number(d.data().order) || 0;
          if (o >= nextOrder) nextOrder = o + 1;
        });
      }
      await db.collection(COL.shopCategories).add({
        label,
        order: nextOrder,
        active: true,
        isGrocery,
      });
      input.value = "";
      if (groceryInput) groceryInput.checked = false;
      if (status) {
        status.textContent = "Saved.";
        setTimeout(() => {
          if (status) status.textContent = "";
        }, 2500);
      }
      await loadViewData("shop-types");
    } catch (err) {
      let msg = err && err.message ? err.message : String(err);
      alert(msg);
      if (status) status.textContent = "";
    } finally {
      btn.disabled = false;
    }
  }

  async function addShopTypeFromWebForm() {
    const sel = document.getElementById("shop-type-category");
    const input = document.getElementById("shop-type-new-label");
    const btn = document.getElementById("btn-add-shop-type");
    const status = document.getElementById("shop-type-save-status");
    if (!input || !btn) return;
    const categoryId = sel ? String(sel.value || "").trim() : "";
    if (!categoryId) {
      alert("Select a shop category first (create one above if needed).");
      return;
    }
    const label = String(input.value || "").trim();
    if (!label || label.length > 80) {
      toast("Enter a label (1–80 characters).", "warning");
      return;
    }
    btn.disabled = true;
    if (status) status.textContent = "Saving…";
    try {
      let nextOrder = 0;
      try {
        const top = await db
          .collection(COL.shopTypes)
          .where("categoryId", "==", categoryId)
          .orderBy("order", "desc")
          .limit(1)
          .get(FS_GET_SERVER);
        if (!top.empty) {
          const o = top.docs[0].data().order;
          if (typeof o === "number") nextOrder = o + 1;
        }
      } catch (_) {
        for (const t of cache.shopTypes) {
          if (t.categoryId !== categoryId) continue;
          const o = Number(t.order) || 0;
          if (o >= nextOrder) nextOrder = o + 1;
        }
      }
      await db.collection(COL.shopTypes).add({
        label,
        categoryId,
        order: nextOrder,
        active: true,
      });
      input.value = "";
      if (status) {
        status.textContent = "Saved.";
        setTimeout(() => {
          if (status) status.textContent = "";
        }, 2500);
      }
      await loadViewData("shop-types");
    } catch (err) {
      const code = err && err.code ? String(err.code) : "";
      let msg = err && err.message ? err.message : String(err);
      if (code === "permission-denied" || /permission/i.test(msg)) {
        msg +=
          "\n\n• Deploy latest rules: from repo folder run  firebase deploy --only firestore  " +
          "(needs shop_types rules + indexes).\n" +
          "• Your account must have the admin role.";
      }
      alert(msg);
      if (status) status.textContent = "";
    } finally {
      btn.disabled = false;
    }
  }

  async function deleteRider(id) {
    if (!confirm(`Delete rider ${id}?`)) return;
    await db.collection(COL.riders).doc(id).delete();
    await loadViewData("riders");
  }

  async function deleteCustomer(id) {
    const u = cache.customers.find((x) => x.id === id);
    const label = u ? customerDisplayName(u) : "this customer";
    if (!confirm(`Delete ${label}? This removes the profile only, not the sign-in account.`)) return;
    await db.collection(COL.customers).doc(id).delete();
    await loadViewData("customers");
  }

  async function loadRatings() {
    try {
      const q = db.collection(COL.storeRatings).orderBy("createdAt", "desc").limit(300);
      const snap = await q.get(FS_GET_SERVER);
      cache.ratings = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.storeRatings).limit(300).get(FS_GET_SERVER);
      cache.ratings = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    }
  }

  function renderRatings() {
    const tbody = document.querySelector("#table-ratings tbody");
    if (!tbody) return;
    const q = (document.getElementById("filter-ratings")?.value || "").toLowerCase().trim();
    const starsFilter = document.getElementById("filter-rating-stars")?.value || "";
    const statusFilter = document.getElementById("filter-rating-status")?.value || "";
    let list = cache.ratings.slice();
    if (starsFilter) {
      const n = Number(starsFilter);
      list = list.filter((r) => Number(r.stars) === n);
    }
    if (statusFilter) {
      list = list.filter((r) => String(r.status || "").toLowerCase() === statusFilter);
    }
    if (q) {
      list = list.filter((r) => {
        const hay = [r.storeName, r.customerId, r.vendorId, r.comment, r.orderId, r.id]
          .map((x) => String(x || "").toLowerCase())
          .join(" ");
        return hay.includes(q);
      });
    }
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="7"><div class="empty-state">No ratings found.</div></td></tr>`
        : list
            .map((r) => {
              const status = String(r.status || "visible").toLowerCase();
              const stars = Number(r.stars) || 0;
              const clamped = Math.max(0, Math.min(5, stars));
              const starLabel = "★".repeat(clamped) + "☆".repeat(5 - clamped);
              const hideLabel = status === "hidden" ? "Unhide" : "Hide";
              const nextStatus = status === "hidden" ? "visible" : "hidden";
              return `<tr>
        <td data-label="Shop">
          <strong>${escapeHtml(r.storeName || "—")}</strong><br>
          <code style="font-size:11px">${escapeHtml(r.vendorId || "")}</code>
        </td>
        <td data-label="Customer"><code>${escapeHtml(r.customerId || "—")}</code></td>
        <td data-label="Stars" title="${stars}/5">${escapeHtml(starLabel)} <span style="color:var(--muted)">${stars}</span></td>
        <td data-label="Comment" style="max-width:220px;white-space:normal">${escapeHtml(r.comment || "—")}</td>
        <td data-label="Status"><span class="badge">${escapeHtml(status)}</span></td>
        <td data-label="Date">${escapeHtml(fmtTs(r.createdAt))}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-rating-status="${escapeHtml(nextStatus)}" data-rating-id="${escapeHtml(r.id)}">${hideLabel}</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-rating="${escapeHtml(r.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-rating-status]").forEach((btn) => {
      btn.addEventListener("click", () =>
        setRatingStatus(btn.getAttribute("data-rating-id"), btn.getAttribute("data-rating-status"))
      );
    });
    tbody.querySelectorAll("[data-del-rating]").forEach((btn) => {
      btn.addEventListener("click", () => deleteRating(btn.getAttribute("data-del-rating")));
    });
  }

  async function setRatingStatus(id, status) {
    if (!id || !db) return;
    const next = status === "hidden" ? "hidden" : "visible";
    try {
      await db.collection(COL.storeRatings).doc(id).update({
        status: next,
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      });
      await loadRatings();
      renderRatings();
      toast(next === "hidden" ? "Rating hidden." : "Rating visible again.", "success");
    } catch (e) {
      toast(e.message || String(e), "error");
    }
  }

  async function deleteRating(id) {
    if (!id || !db) return;
    if (!confirm("Delete this rating permanently? Shop average will be recalculated.")) return;
    try {
      await db.collection(COL.storeRatings).doc(id).delete();
      await loadRatings();
      renderRatings();
      toast("Rating deleted.", "success");
    } catch (e) {
      toast(e.message || String(e), "error");
    }
  }

  function normalizeRideFareVehicle(raw, fallback) {
    const m = raw && typeof raw === "object" ? raw : {};
    const base = Math.floor(Number(m.baseLkr));
    const min = Math.floor(Number(m.minLkr));
    const perStop =
      m.perStopLkr === undefined ? NaN : Math.floor(Number(m.perStopLkr));
    const baseKm = m.baseKm === undefined ? NaN : Number(m.baseKm);

    const perKmRaw =
      m.perKmLkr === undefined ? NaN : Math.floor(Number(m.perKmLkr));
    let per500m =
      m.per500mLkr === undefined ? NaN : Math.floor(Number(m.per500mLkr));
    if (!Number.isFinite(per500m) && Number.isFinite(perKmRaw)) {
      per500m = Math.ceil(perKmRaw / 2);
    }
    const perKm =
      Number.isFinite(perKmRaw) ?
        perKmRaw :
        Number.isFinite(per500m) ?
          per500m * 2 :
          fallback.perKmLkr;

    const waitingPerMin =
      m.waitingPerMinLkr === undefined ?
        NaN :
        Math.floor(Number(m.waitingPerMinLkr));
    const freeWaiting =
      m.freeWaitingMins === undefined ?
        NaN :
        Math.floor(Number(m.freeWaitingMins));
    const resolvedWaitingPerMin =
      Number.isFinite(waitingPerMin) && waitingPerMin >= 0 ?
        waitingPerMin :
        (fallback.waitingPerMinLkr ?? 0);
    const midRideWaitingPerMin =
      m.midRideWaitingPerMinLkr === undefined ?
        resolvedWaitingPerMin :
        Math.floor(Number(m.midRideWaitingPerMinLkr));
    const midRideFreeWaiting =
      m.midRideFreeWaitingMins === undefined ?
        0 :
        Math.floor(Number(m.midRideFreeWaitingMins));
    const taxType =
      String(m.taxType ?? fallback.taxType ?? "fixed").toLowerCase() ===
      "percentage" ?
        "percentage" :
        "fixed";
    const taxValue = m.taxValue === undefined ? NaN : Number(m.taxValue);

    return {
      baseLkr: Number.isFinite(base) && base >= 0 ? base : fallback.baseLkr,
      baseKm:
        Number.isFinite(baseKm) && baseKm >= 0 ?
          baseKm :
          (fallback.baseKm ?? 1.0),
      per500mLkr:
        Number.isFinite(per500m) && per500m >= 0 ?
          per500m :
          (fallback.per500mLkr ?? 20),
      perKmLkr:
        Number.isFinite(perKm) && perKm >= 0 ? perKm : fallback.perKmLkr,
      minLkr: Number.isFinite(min) && min >= 0 ? min : fallback.minLkr,
      perStopLkr:
        Number.isFinite(perStop) && perStop >= 0 ?
          perStop :
          (fallback.perStopLkr ?? 0),
      waitingPerMinLkr: resolvedWaitingPerMin,
      freeWaitingMins:
        Number.isFinite(freeWaiting) && freeWaiting >= 0 ?
          freeWaiting :
          (fallback.freeWaitingMins ?? 3),
      midRideWaitingPerMinLkr:
        Number.isFinite(midRideWaitingPerMin) && midRideWaitingPerMin >= 0 ?
          midRideWaitingPerMin :
          resolvedWaitingPerMin,
      midRideFreeWaitingMins:
        Number.isFinite(midRideFreeWaiting) && midRideFreeWaiting >= 0 ?
          midRideFreeWaiting :
          (fallback.midRideFreeWaitingMins ?? 0),
      taxType,
      taxValue:
        Number.isFinite(taxValue) && taxValue >= 0 ?
          taxValue :
          (fallback.taxValue ?? 0),
    };
  }

  function cloneDefaultRideFares() {
    return {
      bike: { ...DEFAULT_RIDE_FARES.bike },
      wheel: { ...DEFAULT_RIDE_FARES.wheel },
      car: { ...DEFAULT_RIDE_FARES.car },
    };
  }

  async function loadRideFares() {
    const snap = await db.collection(COL.rideFareConfig).doc("rates").get(FS_GET_SERVER);
    if (!snap.exists) {
      cache.rideFares = cloneDefaultRideFares();
      return;
    }
    const data = snap.data() || {};
    cache.rideFares = {
      bike: normalizeRideFareVehicle(data.bike, DEFAULT_RIDE_FARES.bike),
      wheel: normalizeRideFareVehicle(data.wheel, DEFAULT_RIDE_FARES.wheel),
      car: normalizeRideFareVehicle(data.car, DEFAULT_RIDE_FARES.car),
    };
  }

  function estimateRideFareLkr(
    rates,
    distanceKm,
    stopCount = 0,
    waitingMins = 0,
    midRideWaitingMins = 0,
  ) {
    const km = Math.max(0, Number(distanceKm) || 0);
    const stops = Math.max(0, Number(stopCount) || 0);
    const wait = Math.max(0, Number(waitingMins) || 0);
    const midWait = Math.max(0, Number(midRideWaitingMins) || 0);

    const baseKm = rates.baseKm > 0 ? rates.baseKm : 1.0;
    const extraKm = Math.max(0, Math.round((km - baseKm) * 10) / 10);
    const steps500m = extraKm > 0 ? Math.ceil(extraKm / 0.5) : 0;
    const per500mLkr =
      rates.per500mLkr > 0 ? rates.per500mLkr : Math.ceil((rates.perKmLkr || 40) / 2);
    const distFare = steps500m * per500mLkr;

    const stopsFare = stops * (rates.perStopLkr || 0);
    const freeMins = Math.max(0, Number(rates.freeWaitingMins) || 0);
    const billableMins = Math.max(0, wait - freeMins);
    const pickupWaitFare = Math.ceil(billableMins * (rates.waitingPerMinLkr || 0));

    const midFreeMins = Math.max(0, Number(rates.midRideFreeWaitingMins) || 0);
    const billableMidMins = Math.max(0, midWait - midFreeMins);
    const midRate = rates.midRideWaitingPerMinLkr ?? rates.waitingPerMinLkr ?? 0;
    const midWaitFare = Math.ceil(billableMidMins * midRate);
    const waitFare = pickupWaitFare + midWaitFare;

    const subtotalBeforeMin = rates.baseLkr + distFare + stopsFare + waitFare;
    const subtotal = Math.max(rates.minLkr || 0, subtotalBeforeMin);

    let tax = 0;
    if (rates.taxType === "percentage") {
      tax = Math.round((subtotal * (rates.taxValue || 0)) / 100);
    } else {
      tax = Math.floor(rates.taxValue || 0);
    }
    return {
      baseFare: rates.baseLkr,
      baseKm,
      extraKm,
      distFare,
      stopsFare,
      waitFare,
      pickupWaitFare,
      midWaitFare,
      minApplied: subtotal > subtotalBeforeMin,
      subtotal,
      tax,
      total: subtotal + tax,
    };
  }

  function getRideFareSampleKm() {
    const el = document.getElementById("ride-fare-sample-km");
    const km = Number(el?.value);
    if (!Number.isFinite(km) || km <= 0) return 5;
    return km;
  }

  function getRideFareSampleStops() {
    const el = document.getElementById("ride-fare-sample-stops");
    const n = Number(el?.value);
    if (!Number.isFinite(n) || n < 0) return 0;
    return Math.min(2, Math.floor(n));
  }

  function getRideFareSampleWaiting() {
    const el = document.getElementById("ride-fare-sample-waiting");
    const n = Number(el?.value);
    if (!Number.isFinite(n) || n < 0) return 0;
    return Math.floor(n);
  }

  function getRideFareSampleMidRideWaiting() {
    const el = document.getElementById("ride-fare-sample-midride-waiting");
    const n = Number(el?.value);
    if (!Number.isFinite(n) || n < 0) return 0;
    return Math.floor(n);
  }

  function updateRideFarePreviews() {
    const km = getRideFareSampleKm();
    const stops = getRideFareSampleStops();
    const wait = getRideFareSampleWaiting();
    const midWait = getRideFareSampleMidRideWaiting();
    for (const v of RIDE_FARE_VEHICLES) {
      const baseEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="baseLkr"]`);
      const baseKmEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="baseKm"]`);
      const per500mEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="per500mLkr"]`);
      const minEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="minLkr"]`);
      const perStopEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="perStopLkr"]`);
      const waitingEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="waitingPerMinLkr"]`);
      const freeWaitEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="freeWaitingMins"]`);
      const midWaitingEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="midRideWaitingPerMinLkr"]`);
      const midFreeWaitEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="midRideFreeWaitingMins"]`);
      const taxTypeEl = document.querySelector(`select[data-ride-fare="${v.id}"][data-field="taxType"]`);
      const taxValEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="taxValue"]`);
      const preview = document.querySelector(`[data-ride-preview="${v.id}"]`);
      const breakdownEl = document.querySelector(`[data-ride-breakdown="${v.id}"]`);
      const taxLabel = document.querySelector(`[data-taxval-label="${v.id}"]`);

      if (taxLabel && taxTypeEl) {
        taxLabel.textContent = `Tax ${taxTypeEl.value === "percentage" ? "(%)" : "(LKR)"}`;
      }
      if (!preview) continue;

      const rates = {
        baseLkr: Math.floor(Number(baseEl?.value)),
        baseKm: Number(baseKmEl?.value ?? 1.0),
        per500mLkr: Math.floor(Number(per500mEl?.value)),
        perKmLkr: Math.floor(Number(per500mEl?.value) * 2),
        minLkr: Math.floor(Number(minEl?.value)),
        perStopLkr: Math.floor(Number(perStopEl?.value)),
        waitingPerMinLkr: Math.floor(Number(waitingEl?.value ?? 0)),
        freeWaitingMins: Math.floor(Number(freeWaitEl?.value ?? 3)),
        midRideWaitingPerMinLkr: Math.floor(Number(midWaitingEl?.value ?? 0)),
        midRideFreeWaitingMins: Math.floor(Number(midFreeWaitEl?.value ?? 0)),
        taxType: taxTypeEl?.value === "percentage" ? "percentage" : "fixed",
        taxValue: Number(taxValEl?.value ?? 0),
      };

      if (
        !Number.isFinite(rates.baseLkr) ||
        !Number.isFinite(rates.baseKm) ||
        !Number.isFinite(rates.per500mLkr) ||
        !Number.isFinite(rates.minLkr) ||
        !Number.isFinite(rates.perStopLkr) ||
        !Number.isFinite(rates.waitingPerMinLkr) ||
        !Number.isFinite(rates.freeWaitingMins) ||
        !Number.isFinite(rates.midRideWaitingPerMinLkr) ||
        !Number.isFinite(rates.midRideFreeWaitingMins) ||
        !Number.isFinite(rates.taxValue)
      ) {
        preview.textContent = "—";
        if (breakdownEl) breakdownEl.textContent = "";
        continue;
      }
      const sample = estimateRideFareLkr(rates, km, stops, wait, midWait);
      preview.textContent = fmtMoney(sample.total);
      if (breakdownEl) breakdownEl.innerHTML = rideFareBreakdownHtml(sample);
    }
  }

  function rideFareBreakdownHtml(s) {
    const row = (k, v, muted = false) =>
      `<div class="rf-row${muted ? " rf-row--muted" : ""}"><dt>${k}</dt><dd>${escapeHtml(fmtMoney(v))}</dd></div>`;
    return [
      row(`Base (first ${s.baseKm} km)`, s.baseFare),
      row(`Distance (+${s.extraKm} km)`, s.distFare, !s.distFare),
      row("Stops", s.stopsFare, !s.stopsFare),
      row("Pickup waiting", s.pickupWaitFare, !s.pickupWaitFare),
      row("Mid-ride waiting", s.midWaitFare, !s.midWaitFare),
      s.minApplied ? `<div class="rf-row rf-row--note"><dt>Minimum fare applied</dt><dd>${escapeHtml(fmtMoney(s.subtotal))}</dd></div>` : "",
      row("Tax", s.tax, !s.tax),
    ].join("");
  }

  function renderRideFares() {
    const grid = document.getElementById("ride-fare-cards");
    const status = document.getElementById("ride-fare-save-status");
    if (!grid) return;
    const rates = cache.rideFares || DEFAULT_RIDE_FARES;
    const km = getRideFareSampleKm();
    const stops = getRideFareSampleStops();
    const wait = getRideFareSampleWaiting();
    const midWait = getRideFareSampleMidRideWaiting();
    grid.innerHTML = RIDE_FARE_VEHICLES.map((v) => {
      const r = rates[v.id] || DEFAULT_RIDE_FARES[v.id];
      const sample = estimateRideFareLkr(r, km, stops, wait, midWait);
      const id = escapeHtml(v.id);
      const field = (key, label, unit, value, step = "1", hint = "") => `
          <div class="ride-fare-field">
            <label for="ride-fare-${id}-${key}">${label}</label>
            <div class="rf-input">
              <input id="ride-fare-${id}-${key}" type="number" min="0" step="${step}" inputmode="decimal" data-ride-fare="${id}" data-field="${key}" value="${Number(value)}" />
              <span class="rf-unit">${unit}</span>
            </div>
            ${hint ? `<small class="rf-hint">${hint}</small>` : ""}
          </div>`;
      return `<article class="ride-fare-card" data-vehicle="${id}">
        <div class="ride-fare-card-head">
          <div class="ride-fare-icon">${v.icon}</div>
          <div>
            <h4 class="ride-fare-card-title">${escapeHtml(v.label)}</h4>
            <p class="ride-fare-card-meta">${escapeHtml(v.blurb)} · ${v.capacity} seat${v.capacity === 1 ? "" : "s"}</p>
          </div>
        </div>

        <div class="rf-total">
          <span class="ride-fare-preview-label">Sample fare</span>
          <span class="ride-fare-preview-value" data-ride-preview="${id}">${escapeHtml(fmtMoney(sample.total))}</span>
          <dl class="rf-breakdown" data-ride-breakdown="${id}">${rideFareBreakdownHtml(sample)}</dl>
        </div>

        <fieldset class="rf-group">
          <legend>Distance</legend>
          <div class="ride-fare-fields">
            ${field("baseLkr", "Base fare", "LKR", r.baseLkr)}
            ${field("baseKm", "Included distance", "km", r.baseKm ?? 1.0, "0.1")}
            ${field("per500mLkr", "Per extra 500 m", "LKR", r.per500mLkr ?? 20)}
            ${field("minLkr", "Minimum fare", "LKR", r.minLkr)}
          </div>
        </fieldset>

        <fieldset class="rf-group rf-group--wait">
          <legend>Waiting</legend>
          <div class="ride-fare-fields">
            ${field("waitingPerMinLkr", "Pickup / min", "LKR", r.waitingPerMinLkr || 0)}
            ${field("freeWaitingMins", "Pickup free", "min", r.freeWaitingMins ?? 3)}
            ${field("midRideWaitingPerMinLkr", "Mid-ride / min", "LKR", r.midRideWaitingPerMinLkr ?? r.waitingPerMinLkr ?? 0)}
            ${field("midRideFreeWaitingMins", "Mid-ride free", "min", r.midRideFreeWaitingMins ?? 0)}
          </div>
        </fieldset>

        <fieldset class="rf-group">
          <legend>Stops &amp; tax</legend>
          <div class="ride-fare-fields">
            ${field("perStopLkr", "Per stop", "LKR", r.perStopLkr || 0)}
            <div class="ride-fare-field">
              <label for="ride-fare-${id}-taxType">Tax type</label>
              <select id="ride-fare-${id}-taxType" data-ride-fare="${id}" data-field="taxType">
                <option value="fixed" ${r.taxType === "percentage" ? "" : "selected"}>Fixed (LKR)</option>
                <option value="percentage" ${r.taxType === "percentage" ? "selected" : ""}>Percentage (%)</option>
              </select>
            </div>
            <div class="ride-fare-field">
              <label for="ride-fare-${id}-taxValue" data-taxval-label="${id}">Tax ${r.taxType === "percentage" ? "(%)" : "(LKR)"}</label>
              <div class="rf-input">
                <input id="ride-fare-${id}-taxValue" type="number" min="0" step="0.5" inputmode="decimal" data-ride-fare="${id}" data-field="taxValue" value="${Number(r.taxValue || 0)}" />
              </div>
            </div>
          </div>
        </fieldset>
      </article>`;
    }).join("");
    grid.querySelectorAll("input[data-ride-fare], select[data-ride-fare]").forEach((input) => {
      input.addEventListener("input", () => {
        updateRideFarePreviews();
        if (status) {
          status.textContent = "Unsaved changes";
          status.classList.add("is-dirty");
        }
      });
      input.addEventListener("change", updateRideFarePreviews);
    });
    if (status) {
      status.textContent = "Edit rates — the sample fare updates as you type.";
      status.classList.remove("is-dirty");
    }
  }

  function readRideFaresFromForm() {
    const out = {};
    for (const v of RIDE_FARE_VEHICLES) {
      const baseEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="baseLkr"]`);
      const baseKmEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="baseKm"]`);
      const per500mEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="per500mLkr"]`);
      const minEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="minLkr"]`);
      const perStopEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="perStopLkr"]`);
      const waitingEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="waitingPerMinLkr"]`);
      const freeWaitEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="freeWaitingMins"]`);
      const midWaitingEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="midRideWaitingPerMinLkr"]`);
      const midFreeWaitEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="midRideFreeWaitingMins"]`);
      const taxTypeEl = document.querySelector(`select[data-ride-fare="${v.id}"][data-field="taxType"]`);
      const taxValEl = document.querySelector(`input[data-ride-fare="${v.id}"][data-field="taxValue"]`);

      const baseLkr = Math.floor(Number(baseEl?.value));
      const baseKm = Number(baseKmEl?.value ?? 1.0);
      const per500mLkr = Math.floor(Number(per500mEl?.value));
      const perKmLkr = per500mLkr * 2;
      const minLkr = Math.floor(Number(minEl?.value));
      const perStopLkr = Math.floor(Number(perStopEl?.value));
      const waitingPerMinLkr = Math.floor(Number(waitingEl?.value ?? 0));
      const freeWaitingMins = Math.floor(Number(freeWaitEl?.value ?? 3));
      const midRideWaitingPerMinLkr = Math.floor(Number(midWaitingEl?.value ?? waitingPerMinLkr));
      const midRideFreeWaitingMins = Math.floor(Number(midFreeWaitEl?.value ?? 0));
      const taxType = taxTypeEl?.value === "percentage" ? "percentage" : "fixed";
      const taxValue = Number(taxValEl?.value ?? 0);

      if (
        !Number.isFinite(baseLkr) ||
        !Number.isFinite(baseKm) ||
        !Number.isFinite(per500mLkr) ||
        !Number.isFinite(minLkr) ||
        !Number.isFinite(perStopLkr) ||
        !Number.isFinite(waitingPerMinLkr) ||
        !Number.isFinite(freeWaitingMins) ||
        !Number.isFinite(midRideWaitingPerMinLkr) ||
        !Number.isFinite(midRideFreeWaitingMins) ||
        !Number.isFinite(taxValue) ||
        baseLkr < 0 ||
        baseKm < 0 ||
        per500mLkr < 0 ||
        minLkr < 0 ||
        perStopLkr < 0 ||
        waitingPerMinLkr < 0 ||
        freeWaitingMins < 0 ||
        midRideWaitingPerMinLkr < 0 ||
        midRideFreeWaitingMins < 0 ||
        taxValue < 0
      ) {
        throw new Error(`Invalid rates for ${v.label}. Use valid numbers ≥ 0.`);
      }
      out[v.id] = {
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
    return out;
  }

  async function saveRideFares() {
    const status = document.getElementById("ride-fare-save-status");
    const btn = document.getElementById("btn-save-ride-fares");
    try {
      const rates = readRideFaresFromForm();
      if (btn) btn.disabled = true;
      if (status) status.textContent = "Saving…";
      await db
        .collection(COL.rideFareConfig)
        .doc("rates")
        .set(
          {
            ...rates,
            updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
            updatedBy: auth.currentUser?.uid || "",
          },
          { merge: true }
        );
      cache.rideFares = rates;
      if (status) {
        status.textContent = "Saved. New ride quotes will use these rates.";
        status.classList.remove("is-dirty");
      }
      toast("Ride fares saved.", "success");
    } catch (err) {
      if (status) status.textContent = err.message || String(err);
      toast(err.message || String(err), "error");
    } finally {
      if (btn) btn.disabled = false;
    }
  }

  function resetRideFaresToDefaults() {
    cache.rideFares = cloneDefaultRideFares();
    renderRideFares();
    const status = document.getElementById("ride-fare-save-status");
    if (status) status.textContent = "Defaults loaded in the form. Click Save rates to apply.";
  }

  /** Collected cash a rider still holds, per riders/{id} (server-written). */
  function riderCashInHand(r) {
    return Number(r && r.cashInHandLkr) || 0;
  }

  /** Riders-table cell: amount plus an On-hold badge when jobs are blocked. */
  function riderCashCell(r) {
    const cash = riderCashInHand(r);
    if (cash <= 0 && r.cashHoldActive !== true) {
      return '<span style="color:var(--muted)">—</span>';
    }
    const amount = escapeHtml(fmtMoney(cash));
    if (r.cashHoldActive !== true) {
      return amount;
    }
    return `${amount} <span class="badge badge-out">On hold</span>`;
  }

  function setRiderCashNavBadge(n) {
    const navBadge = document.getElementById("nav-rider-cash");
    if (!navBadge) return;
    if (n > 0) {
      navBadge.textContent = String(n);
      navBadge.hidden = false;
    } else {
      navBadge.hidden = true;
    }
  }

  /**
   * Pending handovers (collection group, admin-only per firestore.rules) plus
   * the riders currently carrying cash. Riders come from the same cache the
   * Riders page uses, so names/phones resolve without a second fan-out.
   */
  function setWithdrawalsNavBadge(n) {
    const navBadge = document.getElementById("nav-withdrawals");
    if (!navBadge) return;
    if (n > 0) {
      navBadge.textContent = String(n);
      navBadge.hidden = false;
    } else {
      navBadge.hidden = true;
    }
  }

  function setPendingCouponsNavBadge(n) {
    const navBadge = document.getElementById("nav-pending-coupons");
    if (!navBadge) return;
    if (n > 0) {
      navBadge.textContent = String(n);
      navBadge.hidden = false;
    } else {
      navBadge.hidden = true;
    }
  }

  function setVendorPayoutsNavBadge(n) {
    const navBadge = document.getElementById("nav-vendor-payouts");
    if (!navBadge) return;
    if (n > 0) {
      navBadge.textContent = String(n);
      navBadge.hidden = false;
    } else {
      navBadge.hidden = true;
    }
  }

  /**
   * Vendor wallet payouts — the online-order counterpart to Rider
   * withdrawals above: the platform owes the shop money for PayHere-paid
   * sales, and the shop has asked to cash out via bank/mobile transfer.
   * Backed by requestVendorPayout / adminSettleVendorPayout
   * (functions/src/vendorEarnings.ts). Named `payouts` (not `withdrawals`)
   * so the collectionGroup query here never mixes with rider withdrawals.
   */
  function stopVendorPayoutsListeners() {
    vendorPayoutsUnsubs.forEach((unsub) => {
      try {
        unsub();
      } catch (_) {}
    });
    vendorPayoutsUnsubs = [];
  }

  /**
   * Real-time, mirroring startRiderCashListeners() — live onSnapshot
   * listeners instead of one-shot get()s, stopped in __legacyShowView the
   * moment the admin navigates away.
   */
  async function startVendorPayoutsListeners() {
    stopVendorPayoutsListeners();
    if (cache.vendors.length === 0) {
      await loadVendors();
    }
    await new Promise((resolve) => {
      let settled = false;
      const unsub = db
        .collectionGroup(COL.vendorPayouts)
        .where("status", "==", "pending")
        .orderBy("createdAt", "desc")
        .limit(100)
        .onSnapshot(
          (snap) => {
            cache.vendorPayouts = snap.docs.map((d) => ({
              id: d.id,
              vendorDocId: d.ref.parent.parent ? d.ref.parent.parent.id : "",
              ...d.data(),
            }));
            setVendorPayoutsNavBadge(cache.vendorPayouts.length);
            renderVendorPayouts();
            if (!settled) {
              settled = true;
              resolve();
            }
          },
          (e) => {
            // No toast here — this collectionGroup query needs a composite
            // Firestore index (see mnd_customer/firestore.indexes.json), and
            // this loader now also runs on every Dashboard visit; a missing
            // or still-building index would otherwise show a red error
            // banner on the default landing page every time. The panel just
            // renders empty instead — check the console for the real error.
            cache.vendorPayouts = [];
            console.error(e);
            if (!settled) {
              settled = true;
              resolve();
            }
          }
        );
      vendorPayoutsUnsubs.push(unsub);
    });
  }

  function renderVendorPayouts() {
    const tbody = document.querySelector("#table-vendor-payouts tbody");
    if (!tbody) return;
    const list = cache.vendorPayouts || [];
    tbody.innerHTML = list.length === 0
      ? '<tr><td colspan="7"><div class="empty-state">No payout requests waiting.</div></td></tr>'
      : list
          .map((p) => {
            const vendor = cache.vendors.find((v) => v.id === p.vendorDocId);
            const name = vendor
              ? vendor.name || vendor.shopName || p.vendorDocId
              : p.vendorId || p.vendorDocId || "Unknown shop";
            return `<tr>
        <td data-label="Shop">${escapeHtml(name)}</td>
        <td data-label="Amount"><strong>${escapeHtml(fmtMoney(p.amountLkr))}</strong></td>
        <td data-label="Method">${escapeHtml(p.payoutMethod || "—")}</td>
        <td data-label="Account">${escapeHtml(p.payoutAccount || "—")}</td>
        <td data-label="Note">${escapeHtml(p.note || "—")}</td>
        <td data-label="Requested">${escapeHtml(fmtTs(p.createdAt))}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-primary btn-sm" data-pay-vendor-payout="${escapeHtml(p.id)}" data-vendor="${escapeHtml(p.vendorDocId)}">Mark paid</button>
          <button type="button" class="btn btn-ghost btn-sm" data-reject-vendor-payout="${escapeHtml(p.id)}" data-vendor="${escapeHtml(p.vendorDocId)}">Reject</button>
        </td>
      </tr>`;
          })
          .join("");
  }

  /**
   * Marks a vendor payout as physically sent (bank/mobile transfer done) or
   * rejected. The callable moves pending → lifetimeWithdrawn on pay, or
   * restores the wallet balance on reject — never done client-side, since
   * that would let a client fabricate a balance.
   */
  async function settleVendorPayout(vendorId, payoutId, action) {
    if (!vendorId || !payoutId) return;
    const paying = action === "paid";
    if (paying) {
      if (!confirm("Confirm you have sent this payout to the shop?")) return;
    } else if (!confirm("Reject this payout and return the amount to the shop's balance?")) {
      return;
    }
    try {
      await functionsClient.httpsCallable("adminSettleVendorPayout")({
        vendorId,
        payoutId,
        action,
      });
      // Vendor payouts is real-time (startVendorPayoutsListeners) — the
      // live onSnapshot listener picks up this write on its own.
      toast(paying ? "Payout marked paid." : "Payout rejected.", "success");
    } catch (e) {
      toast(e.message || String(e), "error");
    }
  }

  /**
   * Rider wallet payouts — the opposite direction from Rider cash: here the
   * platform owes the rider money (PayHere-paid jobs), and the rider has
   * asked to cash out via bank/mobile transfer. Backed by
   * requestRiderWithdrawal / adminSettleRiderWithdrawal (functions/src/riderEarnings.ts),
   * same collectionGroup pattern as the AdminWithdrawalsPage in the Flutter
   * admin — this is the same data, just surfaced in the web dashboard too.
   */
  function stopWithdrawalsListeners() {
    withdrawalsUnsubs.forEach((unsub) => {
      try {
        unsub();
      } catch (_) {}
    });
    withdrawalsUnsubs = [];
  }

  /**
   * Real-time, mirroring startRiderCashListeners() — live onSnapshot
   * listeners instead of one-shot get()s, stopped in __legacyShowView the
   * moment the admin navigates away.
   */
  async function startWithdrawalsListeners() {
    stopWithdrawalsListeners();
    if (cache.riders.length === 0) {
      await loadRiders();
    }
    await new Promise((resolve) => {
      let settled = false;
      const unsub = db
        .collectionGroup(COL.riderWithdrawals)
        .where("status", "in", ["pending", "approved"])
        .orderBy("createdAt", "desc")
        .limit(100)
        .onSnapshot(
          (snap) => {
            cache.withdrawals = snap.docs.map((d) => ({
              id: d.id,
              riderDocId: d.ref.parent.parent ? d.ref.parent.parent.id : "",
              ...d.data(),
            }));
            setWithdrawalsNavBadge(cache.withdrawals.length);
            renderWithdrawals();
            if (!settled) {
              settled = true;
              resolve();
            }
          },
          (e) => {
            // See the matching comment in startVendorPayoutsListeners() —
            // no toast, this also runs on every Dashboard visit.
            cache.withdrawals = [];
            console.error(e);
            if (!settled) {
              settled = true;
              resolve();
            }
          }
        );
      withdrawalsUnsubs.push(unsub);
    });
  }

  function renderWithdrawals() {
    const tbody = document.querySelector("#table-withdrawals tbody");
    if (!tbody) return;
    const list = cache.withdrawals || [];
    tbody.innerHTML = list.length === 0
      ? '<tr><td colspan="7"><div class="empty-state">No withdrawal requests waiting.</div></td></tr>'
      : list
          .map((w) => {
            const rider = cache.riders.find((r) => r.id === w.riderDocId);
            const name = rider ? riderDisplayName(rider) : w.riderId || w.riderDocId || "Unknown rider";
            return `<tr>
        <td data-label="Rider">${escapeHtml(name)}</td>
        <td data-label="Amount"><strong>${escapeHtml(fmtMoney(w.amountLkr))}</strong></td>
        <td data-label="Method">${escapeHtml(w.payoutMethod || "—")}</td>
        <td data-label="Account">${escapeHtml(w.payoutAccount || "—")}</td>
        <td data-label="Note">${escapeHtml(w.note || "—")}</td>
        <td data-label="Requested">${escapeHtml(fmtTs(w.createdAt))}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-primary btn-sm" data-pay-withdrawal="${escapeHtml(w.id)}" data-rider="${escapeHtml(w.riderDocId)}">Mark paid</button>
          <button type="button" class="btn btn-ghost btn-sm" data-reject-withdrawal="${escapeHtml(w.id)}" data-rider="${escapeHtml(w.riderDocId)}">Reject</button>
        </td>
      </tr>`;
          })
          .join("");
  }

  /**
   * Marks a payout as physically sent (bank/mobile transfer done) or
   * rejected. The callable moves pending → lifetimeWithdrawn on pay, or
   * restores the wallet balance on reject — never done client-side, since
   * that would let a client fabricate a balance.
   */
  async function settleWithdrawal(riderId, withdrawalId, action) {
    if (!riderId || !withdrawalId) return;
    const paying = action === "paid";
    if (paying) {
      if (!confirm("Confirm you have sent this payout to the rider?")) return;
    } else if (!confirm("Reject this withdrawal and return the amount to the rider's balance?")) {
      return;
    }
    try {
      await functionsClient.httpsCallable("adminSettleRiderWithdrawal")({
        riderId,
        withdrawalId,
        action,
      });
      // Withdrawals is real-time (startWithdrawalsListeners) — the live
      // onSnapshot listener picks up this write on its own.
      toast(paying ? "Withdrawal marked paid." : "Withdrawal rejected.", "success");
    } catch (e) {
      toast(e.message || String(e), "error");
    }
  }

  /**
   * Refund requests — orders a customer asked to be refunded that couldn't
   * auto-refund (requestOrderRefund / cancelOrderByCustomer, both in
   * functions/src/orderRefunds.ts, queue these as
   * refundRequestStatus: 'pending_review' when the order isn't eligible for
   * an automatic PayHere refund, or the gateway call itself failed). Real-
   * time, mirroring startWithdrawalsListeners() — stopped in
   * __legacyShowView the moment the admin navigates away.
   */
  function stopRefundRequestsListeners() {
    refundRequestsUnsubs.forEach((unsub) => {
      try {
        unsub();
      } catch (_) {}
    });
    refundRequestsUnsubs = [];
  }

  function setRefundRequestsNavBadge(n) {
    const navBadge = document.getElementById("nav-refund-requests");
    if (!navBadge) return;
    if (n > 0) {
      navBadge.textContent = String(n);
      navBadge.hidden = false;
    } else {
      navBadge.hidden = true;
    }
  }

  async function startRefundRequestsListeners() {
    stopRefundRequestsListeners();
    if (cache.customers.length === 0) {
      await loadCustomers();
    }
    await new Promise((resolve) => {
      let settled = false;
      const unsub = db
        .collection(COL.orders)
        .where("refundRequestStatus", "==", "pending_review")
        .orderBy("refundRequestedAt", "desc")
        .limit(100)
        .onSnapshot(
          (snap) => {
            cache.refundRequests = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
            setRefundRequestsNavBadge(cache.refundRequests.length);
            renderRefundRequests();
            if (!settled) {
              settled = true;
              resolve();
            }
          },
          (e) => {
            // No toast — this also runs on every Dashboard visit (nav badge).
            cache.refundRequests = [];
            console.error(e);
            if (!settled) {
              settled = true;
              resolve();
            }
          }
        );
      refundRequestsUnsubs.push(unsub);
    });
  }

  /** Mirrors eligibleForOnlineRefund() in functions/src/orderRefunds.ts. */
  function refundRequestEligibleForGateway(o) {
    const paymentStatus = String(o.paymentStatus || "").trim().toLowerCase();
    const paymentProvider = String(o.paymentProvider || "").trim().toLowerCase();
    return (
      paymentStatus === "paid" &&
      paymentProvider === "payhere" &&
      String(o.paymentTransactionId || "").trim().length > 0 &&
      Number(o.total) > 0
    );
  }

  function renderRefundRequests() {
    const tbody = document.querySelector("#table-refund-requests tbody");
    if (!tbody) return;
    const list = cache.refundRequests || [];
    tbody.innerHTML =
      list.length === 0
        ? '<tr><td colspan="7"><div class="empty-state">No refund requests waiting for review.</div></td></tr>'
        : list
            .map((o) => {
              const orderLabel = orderDisplayNumber(o);
              const customerName = customerDisplayName(o);
              const customer = customerById(o.customerId);
              const customerMeta = compactText(customer?.phoneNumber, customer?.phone, o.deliveryAddress?.phone);
              const reason = compactText(o.refundRequestReason) || "—";
              const gatewayBtn = refundRequestEligibleForGateway(o)
                ? `<button type="button" class="btn btn-primary btn-sm" data-approve-refund="${escapeHtml(o.id)}">Refund via gateway</button>`
                : "";
              const failedNote = o.refundFailed
                ? `<br/><small style="color:var(--danger, #c0392b)">Auto-refund failed</small>`
                : "";
              return `<tr>
        <td data-label="Order"><strong>${escapeHtml(orderLabel)}</strong><br/><small>${escapeHtml(fmtTs(o.createdAt))}</small></td>
        <td data-label="Customer"><strong>${escapeHtml(customerName)}</strong>${customerMeta ? `<br/><small>${escapeHtml(customerMeta)}</small>` : ""}</td>
        <td data-label="Amount"><strong>${escapeHtml(fmtMoney(o.total))}</strong></td>
        <td data-label="Reason">${escapeHtml(reason)}</td>
        <td data-label="Payment">${escapeHtml(paymentMethodLabel(o.paymentMethod))}${failedNote}</td>
        <td data-label="Requested">${escapeHtml(fmtTs(o.refundRequestedAt))}</td>
        <td class="row-actions" data-label="Actions">
          ${gatewayBtn}
          <button type="button" class="btn btn-ghost btn-sm" data-mark-refund-manual="${escapeHtml(o.id)}">Mark refunded</button>
          <button type="button" class="btn btn-ghost btn-sm" data-dismiss-refund="${escapeHtml(o.id)}">Dismiss</button>
        </td>
      </tr>`;
            })
            .join("");
  }

  /**
   * Admin-triggered PayHere refund for a pending_review request — only
   * enabled in the UI when refundRequestEligibleForGateway() is true;
   * adminApproveOrderRefund throws failed-precondition otherwise.
   */
  async function approveRefundRequest(orderId) {
    if (!orderId) return;
    if (!confirm("Refund this order through PayHere now?")) return;
    try {
      const res = await functionsClient.httpsCallable("adminApproveOrderRefund")({ orderId });
      // Refund requests is real-time (startRefundRequestsListeners) — the
      // live onSnapshot listener picks up this write on its own.
      if (res?.data?.outcome === "refunded") {
        toast("Refund processed.", "success");
      } else {
        toast("PayHere declined the refund — see order for details, or use \"Mark refunded\".", "error");
      }
    } catch (e) {
      toast(e.message || String(e), "error");
    }
  }

  /**
   * Admin already refunded the customer outside PayHere (COD, or a gateway
   * refund that kept failing) — records it without calling the gateway.
   */
  async function markRefundRequestManual(orderId) {
    if (!orderId) return;
    const note = prompt("Optional note (how/when the refund was sent):", "");
    if (note === null) return;
    if (!confirm("Mark this order as refunded outside the app?")) return;
    try {
      await functionsClient.httpsCallable("adminMarkOrderRefundedManually")({
        orderId,
        ...(note.trim() ? { note: note.trim() } : {}),
      });
      toast("Order marked refunded.", "success");
    } catch (e) {
      toast(e.message || String(e), "error");
    }
  }

  /** Admin decides no refund is owed — takes the order off the queue. */
  async function dismissRefundRequest(orderId) {
    if (!orderId) return;
    const reason = prompt("Why is this refund request being dismissed?", "");
    if (reason === null) return;
    if (!reason.trim()) {
      toast("A reason is required.", "error");
      return;
    }
    try {
      await functionsClient.httpsCallable("adminDismissOrderRefundRequest")({
        orderId,
        reason: reason.trim(),
      });
      toast("Refund request dismissed.", "success");
    } catch (e) {
      toast(e.message || String(e), "error");
    }
  }

  function stopRiderCashListeners() {
    riderCashUnsubs.forEach((unsub) => {
      try {
        unsub();
      } catch (_) {}
    });
    riderCashUnsubs = [];
  }

  /**
   * Rider cash real-time — mirrors startDashboardListeners() /
   * startOngoingJobsListeners(): live onSnapshot listeners instead of
   * one-shot get()s, so handovers, settlement history, and riders' cash-in-
   * hand all update the instant Firestore changes — no manual Reload.
   * Stopped in __legacyShowView the moment the admin navigates away.
   */
  async function startRiderCashListeners() {
    stopRiderCashListeners();
    await loadPlatformFees();

    let ridersById = new Map();
    const recomputeCashRiders = () => {
      cache.riders = Array.from(ridersById.values());
      cache.cashRiders = cache.riders
        .filter((r) => riderCashInHand(r) > 0 || r.cashHoldActive === true)
        .sort((a, b) => riderCashInHand(b) - riderCashInHand(a));
      renderRiderCash();
    };

    const waits = [];

    waits.push(
      new Promise((resolve) => {
        let settled = false;
        const unsub = db.collection(COL.riders).limit(200).onSnapshot(
          (snap) => {
            ridersById = new Map(snap.docs.map((d) => [d.id, { id: d.id, ...d.data() }]));
            recomputeCashRiders();
            if (!settled) {
              settled = true;
              resolve();
            }
          },
          (e) => {
            console.error(e);
            if (!settled) {
              settled = true;
              resolve();
            }
          }
        );
        riderCashUnsubs.push(unsub);
      })
    );

    waits.push(
      new Promise((resolve) => {
        let settled = false;
        const unsub = db
          .collectionGroup(COL.riderCashSettlements)
          .where("status", "==", "requested")
          .orderBy("requestedAt", "desc")
          .limit(100)
          .onSnapshot(
            (snap) => {
              cache.cashSettlements = snap.docs.map((d) => ({
                id: d.id,
                // riders/{riderId}/cash_settlements/{id} — parent of the parent.
                riderDocId: d.ref.parent.parent ? d.ref.parent.parent.id : "",
                ...d.data(),
              }));
              setRiderCashNavBadge(cache.cashSettlements.length);
              renderRiderCash();
              if (!settled) {
                settled = true;
                resolve();
              }
            },
            (e) => {
              // See the matching comment in startVendorPayoutsListeners() —
              // no toast, this also runs on every Dashboard visit.
              cache.cashSettlements = [];
              console.error(e);
              if (!settled) {
                settled = true;
                resolve();
              }
            }
          );
        riderCashUnsubs.push(unsub);
      })
    );

    waits.push(
      new Promise((resolve) => {
        let settled = false;
        const unsub = db
          .collectionGroup(COL.riderCashSettlements)
          .where("status", "in", ["confirmed", "rejected"])
          .orderBy("requestedAt", "desc")
          .limit(100)
          .onSnapshot(
            (snap) => {
              cache.cashSettlementsHistory = snap.docs.map((d) => ({
                id: d.id,
                riderDocId: d.ref.parent.parent ? d.ref.parent.parent.id : "",
                ...d.data(),
              }));
              renderRiderCash();
              if (!settled) {
                settled = true;
                resolve();
              }
            },
            (e) => {
              cache.cashSettlementsHistory = [];
              console.error(e);
              if (!settled) {
                settled = true;
                resolve();
              }
            }
          );
        riderCashUnsubs.push(unsub);
      })
    );

    await Promise.all(waits);
  }

  function renderRiderCash() {
    const fees = cache.platformFees || PLATFORM_FEES_DEFAULTS;
    const limits = [
      [Number(fees.maxRiderBrumOwedLkr), "in BRUM fees"],
      [Number(fees.maxRiderShopOwedLkr), "of shop money"],
    ].filter(([n]) => n > 0);
    const limitEl = document.getElementById("rider-cash-limit");
    if (limitEl) {
      limitEl.textContent = limits.length
        ? `Riders stop getting jobs above ${limits.map(([n, what]) => `${fmtMoney(n)} ${what}`).join(" or ")}`
        : "No limit set — riders are never blocked.";
    }

    const settleBody = document.querySelector("#table-cash-settlements tbody");
    if (settleBody) {
      const list = cache.cashSettlements || [];
      settleBody.innerHTML = list.length === 0
        ? '<tr><td colspan="7"><div class="empty-state">No handovers waiting for confirmation.</div></td></tr>'
        : list
            .map((s) => {
              const rider = cache.riders.find((r) => r.id === s.riderDocId);
              const name = rider ? riderDisplayName(rider) : s.riderDocId || "Unknown rider";
              const b = s.breakdown || {};
              const declaredDiffers =
                s.declaredAmountLkr != null && Number(s.declaredAmountLkr) !== Number(s.amountLkr);
              return `<tr>
        <td data-label="Rider">
          ${escapeHtml(name)}
          <div style="color:var(--muted);font-size:12px">
            Shops ${escapeHtml(fmtMoney(b.productCashLkr))} · Service ${escapeHtml(fmtMoney(b.serviceChargeLkr))} · Commission ${escapeHtml(fmtMoney(b.rideCommissionLkr))}
          </div>
        </td>
        <td data-label="Settling now">
          <strong>${escapeHtml(fmtMoney(s.amountLkr))}</strong>
          ${declaredDiffers ? `<div style="color:var(--muted);font-size:12px">Rider declared ${escapeHtml(fmtMoney(s.declaredAmountLkr))}</div>` : ""}
        </td>
        <td data-label="Cash covered">${escapeHtml(fmtMoney(s.cashCoveredLkr))}</td>
        <td data-label="Jobs">${escapeHtml(String(s.entryCount ?? (s.entryIds || []).length))}</td>
        <td data-label="Method / Reference">
          ${escapeHtml(s.method || "bank")}${s.reference ? ` · ${escapeHtml(s.reference)}` : ""}
          ${s.referenceImageUrl ? `<div><a href="${escapeHtml(safeUrl(s.referenceImageUrl))}" target="_blank" rel="noopener noreferrer">View photo</a></div>` : ""}
        </td>
        <td data-label="Requested">${escapeHtml(fmtTs(s.requestedAt))}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-primary btn-sm" data-confirm-cash="${escapeHtml(s.id)}" data-rider="${escapeHtml(s.riderDocId)}">Confirm received</button>
          <button type="button" class="btn btn-ghost btn-sm" data-reject-cash="${escapeHtml(s.id)}" data-rider="${escapeHtml(s.riderDocId)}">Reject</button>
        </td>
      </tr>`;
            })
            .join("");
    }

    const cashBody = document.querySelector("#table-rider-cash tbody");
    if (cashBody) {
      const list = cache.cashRiders || [];
      cashBody.innerHTML = list.length === 0
        ? '<tr><td colspan="7"><div class="empty-state">No rider is carrying collected cash.</div></td></tr>'
        : list
            .map((r) => {
              const held = r.cashHoldActive === true;
              return `<tr>
        <td data-label="Rider">${escapeHtml(riderDisplayName(r))}</td>
        <td data-label="Phone">${escapeHtml(r.phoneNumber || r.phone || "—")}</td>
        <td data-label="Cash in hand"><strong>${escapeHtml(fmtMoney(riderCashInHand(r)))}</strong></td>
        <td data-label="Owed to admin">${escapeHtml(fmtMoney(r.cashOwedToAdminLkr))}<div style="color:var(--muted);font-size:12px">${escapeHtml(riderOwedSplitText(r))}</div></td>
        <td data-label="Awaiting confirm">${escapeHtml(fmtMoney(r.cashPendingSettlementLkr))}</td>
        <td data-label="State">${held ? '<span class="badge badge-out">On hold</span>' : '<span class="badge">Accepting jobs</span>'}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-view-cash-ledger="${escapeHtml(r.id)}">View ledger</button>
        </td>
      </tr>`;
            })
            .join("");
      cashBody.querySelectorAll("[data-view-cash-ledger]").forEach((btn) => {
        btn.addEventListener("click", () =>
          openRiderCashLedgerModal(btn.getAttribute("data-view-cash-ledger"))
        );
      });
    }

    const historyBody = document.querySelector("#table-cash-settlements-history tbody");
    if (historyBody) {
      const list = cache.cashSettlementsHistory || [];
      historyBody.innerHTML = list.length === 0
        ? '<tr><td colspan="7"><div class="empty-state">No past handovers yet.</div></td></tr>'
        : list
            .map((s) => {
              const rider = cache.riders.find((r) => r.id === s.riderDocId);
              const name = rider ? riderDisplayName(rider) : s.riderDocId || "Unknown rider";
              const confirmed = s.status === "confirmed";
              const decidedAt = confirmed ? s.confirmedAt : s.rejectedAt;
              const depositedLkr = s.declaredAmountLkr != null ? s.declaredAmountLkr : s.amountLkr;
              return `<tr>
        <td data-label="Rider">${escapeHtml(name)}</td>
        <td data-label="Amount"><strong>${escapeHtml(fmtMoney(s.amountLkr))}</strong></td>
        <td data-label="Deposited">${escapeHtml(fmtMoney(depositedLkr))}</td>
        <td data-label="Jobs">${escapeHtml(String(s.entryCount ?? (s.entryIds || []).length))}</td>
        <td data-label="Method / Reference">
          ${escapeHtml(s.method || "bank")}${s.reference ? ` · ${escapeHtml(s.reference)}` : ""}
          ${s.referenceImageUrl ? `<div><a href="${escapeHtml(safeUrl(s.referenceImageUrl))}" target="_blank" rel="noopener noreferrer">View photo</a></div>` : ""}
        </td>
        <td data-label="Requested">${escapeHtml(fmtTs(s.requestedAt))}</td>
        <td data-label="Outcome">
          ${confirmed ? '<span class="badge">Settled</span>' : '<span class="badge badge-out">Rejected</span>'}
          ${!confirmed && s.rejectReason ? `<div style="color:var(--muted);font-size:12px">${escapeHtml(s.rejectReason)}</div>` : ""}
        </td>
        <td data-label="Decided">${escapeHtml(fmtTs(decidedAt))}</td>
      </tr>`;
            })
            .join("");
    }
  }

  /**
   * Itemized cash_ledger for one rider — what specifically makes up the
   * totals shown in the "Riders holding cash" table (which ride, which
   * order, still open or already locked into a settlement request).
   */
  async function openRiderCashLedgerModal(riderId) {
    const r = riderById(riderId);
    if (!r) return;
    const name = riderDisplayName(r);
    let rows = [];
    try {
      const snap = await db
        .collection(COL.riders)
        .doc(riderId)
        .collection(COL.riderCashLedger)
        .orderBy("createdAt", "desc")
        .limit(100)
        .get(FS_GET_SERVER);
      rows = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (e) {
      toast(e.message || String(e), "error");
    }

    const statusBadge = (status) => {
      if (status === "settled") return '<span class="badge">Settled</span>';
      if (status === "pending_settlement")
        return '<span class="badge badge-preparing">Awaiting confirm</span>';
      return '<span class="badge badge-out">Open</span>';
    };

    const tableHtml = rows.length === 0
      ? '<div class="empty-state">No cash ledger entries.</div>'
      : `<div class="table-wrap"><table>
          <thead><tr><th>Job</th><th>Collected</th><th>Owed</th><th>Status</th><th>Date</th></tr></thead>
          <tbody>
            ${rows
              .map(
                (e) => `<tr>
                <td>${escapeHtml(e.title || (e.type === "ride_cash" ? "Ride" : "Order"))}
                  <div style="color:var(--muted);font-size:12px">${escapeHtml(e.subtitle || "")}</div>
                </td>
                <td>${escapeHtml(fmtMoney(e.cashLkr))}</td>
                <td>${escapeHtml(fmtMoney(e.owedLkr))}</td>
                <td>${statusBadge(e.status)}</td>
                <td>${escapeHtml(fmtTs(e.createdAt))}</td>
              </tr>`
              )
              .join("")}
          </tbody>
        </table></div>`;

    openModal(
      `Cash ledger — ${name}`,
      `<div class="customer-profile-metrics">
          <div><span>Cash in hand</span><strong>${escapeHtml(fmtMoney(riderCashInHand(r)))}</strong></div>
          <div><span>Owed to admin</span><strong>${escapeHtml(fmtMoney(r.cashOwedToAdminLkr))}</strong></div>
          <div><span>Awaiting confirm</span><strong>${escapeHtml(fmtMoney(r.cashPendingSettlementLkr))}</strong></div>
          ${Number(r.cashAdvanceCreditLkr) > 0 ? `<div><span>Advance credit</span><strong>${escapeHtml(fmtMoney(r.cashAdvanceCreditLkr))}</strong></div>` : ""}
        </div>
        ${tableHtml}`,
      "rider-cash-ledger",
      riderId
    );
    modalSave.style.display = "none";
  }

  /**
   * Records that the rider's cash physically arrived. The callable clears the
   * covered ledger entries, stamps the covered orders' product cash as
   * remitted, and lifts the hold — none of which a client may write directly.
   */
  async function settleRiderCash(riderId, settlementId, action) {
    if (!riderId || !settlementId) return;
    const confirming = action === "confirm";
    let reason = "";
    if (confirming) {
      if (!confirm("Confirm you physically received this cash from the rider?")) return;
    } else {
      const entered = prompt("Why is this handover being rejected?", "");
      if (entered === null) return;
      reason = entered.trim();
    }
    try {
      const name = confirming
        ? "adminConfirmCashSettlement"
        : "adminRejectCashSettlement";
      await functionsClient.httpsCallable(name)({
        riderId,
        settlementId,
        ...(confirming ? {} : { reason }),
      });
      // Rider cash is real-time (startRiderCashListeners) — the live
      // onSnapshot listeners pick up this write on their own.
      toast(confirming ? "Cash settled. Rider can accept jobs again." : "Handover rejected.", "success");
    } catch (e) {
      toast(e.message || String(e), "error");
    }
  }

  /**
   * Shop cash — the shop's counterpart to Rider cash above, for cash-on-
   * delivery sales. An order paid COD tracks `productCashStatus` end to
   * end: owed (rider holds the cash) -> remittance_requested (rider asked
   * for a handover, or the Rider cash page's bulk cash_settlements flow
   * requested one) -> remitted_to_admin (admin confirmed receiving it,
   * either here — from "Owed" directly when the rider handed it over in
   * person without going through the app, or from "Requested" once they
   * did, or via adminConfirmCashSettlement on the Rider cash page) ->
   * settled_to_shop (admin paid the shop). This view is the only place
   * that surfaces the last step — before it, orders sat at
   * remitted_to_admin with no visibility into what the platform still owed
   * each shop. Same collection/fields the mnd_customer admin's "Product
   * cash" page already uses; backed by adminMarkProductCashRemitted /
   * adminMarkProductCashSettledToShop (functions/src/productCash.ts).
   */
  const PRODUCT_CASH_STATUSES = ["owed", "remittance_requested", "remitted_to_admin", "settled_to_shop"];
  let shopCashActiveTab = "remitted_to_admin";

  function stopProductCashListeners() {
    productCashUnsubs.forEach((unsub) => {
      try {
        unsub();
      } catch (_) {}
    });
    productCashUnsubs = [];
  }

  /**
   * Real-time, mirroring startRiderCashListeners() — one live onSnapshot
   * listener per status instead of one-shot get()s, stopped in
   * __legacyShowView the moment the admin navigates away. Still no
   * orderBy/limit per status — renderProductCash() groups by day and sorts
   * client-side, and the old admin-wide (not per-shop) 100-doc cap could
   * silently drop a shop's older rows once total pending COD orders across
   * the platform passed 100. Matches the shop app's own equivalent query
   * (vendor_product_cash_repository.dart), which was never capped.
   */
  async function startProductCashListeners() {
    stopProductCashListeners();
    if (cache.vendors.length === 0) await loadVendors();
    if (cache.riders.length === 0) await loadRiders();
    const waits = PRODUCT_CASH_STATUSES.map(
      (status) =>
        new Promise((resolve) => {
          let settled = false;
          const unsub = db
            .collection(COL.orders)
            .where("productCashStatus", "==", status)
            .onSnapshot(
              (snap) => {
                cache.productCash[status] = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
                setShopCashNavBadge();
                renderProductCash();
                if (!settled) {
                  settled = true;
                  resolve();
                }
              },
              (e) => {
                toast(e.message || String(e), "error");
                if (!settled) {
                  settled = true;
                  resolve();
                }
              }
            );
          productCashUnsubs.push(unsub);
        })
    );
    await Promise.all(waits);
  }

  function setShopCashNavBadge() {
    const n =
      (cache.productCash.remittance_requested || []).length +
      (cache.productCash.remitted_to_admin || []).length;
    const navBadge = document.getElementById("nav-shop-cash");
    if (navBadge) {
      if (n > 0) {
        navBadge.textContent = String(n);
        navBadge.hidden = false;
      } else {
        navBadge.hidden = true;
      }
    }
  }

  function productCashActionFor(status) {
    if (status === "owed" || status === "remittance_requested") {
      return { label: "Mark remitted", fn: "adminMarkProductCashRemitted", doneLabel: "remitted" };
    }
    if (status === "remitted_to_admin") {
      return { label: "Mark settled", fn: "adminMarkProductCashSettledToShop", doneLabel: "settled" };
    }
    return null;
  }

  function shopCashVendorKey(o) {
    return compactText(o.vendorId, o.vendorStoreId);
  }

  /** Shop options are derived from whatever's loaded across all 4 tabs, not
   * the full vendor list, so the dropdown only ever offers shops that
   * actually have a cash entry. */
  function populateShopCashFilter() {
    const sel = document.getElementById("filter-shop-cash-shop");
    if (!sel) return;
    const byId = new Map();
    PRODUCT_CASH_STATUSES.forEach((status) => {
      (cache.productCash[status] || []).forEach((o) => {
        const key = shopCashVendorKey(o);
        if (key && !byId.has(key)) byId.set(key, o.storeName || shopDisplayName(o));
      });
    });
    const options = [...byId.entries()].sort((a, b) =>
      String(a[1]).localeCompare(String(b[1]), undefined, { sensitivity: "base" })
    );
    const optionsKey = options.map(([id]) => id).join("|");
    if (sel.dataset.optionsKey === optionsKey) return;
    sel.dataset.optionsKey = optionsKey;
    const prev = sel.value;
    sel.innerHTML =
      `<option value="">All shops</option>` +
      options.map(([id, label]) => `<option value="${escapeHtml(id)}">${escapeHtml(label)}</option>`).join("");
    if (options.some(([id]) => id === prev)) sel.value = prev;
  }

  function productCashDayKey(o) {
    const ts = o.deliveredAt;
    let d = null;
    if (ts && typeof ts.toDate === "function") d = ts.toDate();
    else if (ts && ts.seconds != null) d = new Date(ts.seconds * 1000);
    return d ? d.toISOString().slice(0, 10) : "—";
  }

  function productCashDayLabel(dayKey) {
    if (dayKey === "—") return "—";
    return new Date(`${dayKey}T00:00:00`).toLocaleDateString(undefined, {
      year: "numeric",
      month: "short",
      day: "numeric",
    });
  }

  /**
   * Rows are grouped by day (+ shop, so an "All shops" view never blends
   * two different shops' cash under one date) rather than listed per
   * order — an ops admin needs "how much do we owe/hold today", not a
   * per-order ledger (that detail is still in Firestore if ever needed).
   * The action button settles every order in that day+shop group in one
   * click instead of one-by-one.
   */
  function renderProductCash() {
    const tbody = document.querySelector("#table-shop-cash tbody");
    if (!tbody) return;
    document.querySelectorAll("#shop-cash-tabs button").forEach((btn) => {
      btn.classList.toggle("active", btn.getAttribute("data-shop-cash-tab") === shopCashActiveTab);
    });
    populateShopCashFilter();
    const shopFilter = document.getElementById("filter-shop-cash-shop")?.value || "";
    const fullList = cache.productCash[shopCashActiveTab] || [];
    const list = shopFilter ? fullList.filter((o) => shopCashVendorKey(o) === shopFilter) : fullList;
    const action = productCashActionFor(shopCashActiveTab);
    const totalEl = document.getElementById("shop-cash-total");
    if (totalEl) {
      const total = list.reduce((s, o) => s + (Number(o.productCashLkr) || 0), 0);
      totalEl.textContent = `${list.length} order${list.length === 1 ? "" : "s"} · ${fmtMoney(total)}`;
    }

    const groups = new Map();
    list.forEach((o) => {
      const dayKey = productCashDayKey(o);
      const shopKey = shopCashVendorKey(o) || "—";
      const key = `${dayKey}|${shopKey}`;
      const g = groups.get(key) || {
        dayKey,
        shopLabel: o.storeName || shopDisplayName(o),
        total: 0,
        orderIds: [],
      };
      g.total += Number(o.productCashLkr) || 0;
      g.orderIds.push(o.id);
      groups.set(key, g);
    });
    const rows = Array.from(groups.values()).sort((a, b) => (a.dayKey < b.dayKey ? 1 : a.dayKey > b.dayKey ? -1 : 0));

    tbody.innerHTML =
      rows.length === 0
        ? `<tr><td colspan="5"><div class="empty-state">Nothing in this status.</div></td></tr>`
        : rows
            .map((g) => {
              const actionCell = action
                ? `<button type="button" class="btn btn-primary btn-sm" data-product-cash-day-action="${escapeHtml(g.orderIds.join(","))}">${escapeHtml(action.label)} (${g.orderIds.length})</button>`
                : "—";
              return `<tr>
          <td data-label="Date"><strong>${escapeHtml(productCashDayLabel(g.dayKey))}</strong></td>
          <td data-label="Shop">${escapeHtml(g.shopLabel)}</td>
          <td data-label="Orders">${g.orderIds.length}</td>
          <td data-label="Total">${fmtMoney(g.total)}</td>
          <td class="row-actions" data-label="Action">${actionCell}</td>
        </tr>`;
            })
            .join("");
  }

  async function settleProductCash(orderIdsCsv) {
    const action = productCashActionFor(shopCashActiveTab);
    const orderIds = String(orderIdsCsv || "")
      .split(",")
      .map((s) => s.trim())
      .filter(Boolean);
    if (!action || orderIds.length === 0) return;
    const n = orderIds.length;
    const orderWord = n === 1 ? "order" : "orders";
    const confirmMsg =
      shopCashActiveTab === "owed" || shopCashActiveTab === "remittance_requested"
        ? `Confirm you have physically received this cash from the rider for ${n} ${orderWord}?`
        : `Confirm you have paid this amount to the shop for ${n} ${orderWord}?`;
    if (!confirm(confirmMsg)) return;
    let failed = 0;
    for (const orderId of orderIds) {
      try {
        await functionsClient.httpsCallable(action.fn)({ orderId });
      } catch (e) {
        failed++;
        console.error(e);
      }
    }
    // Shop cash is real-time (startProductCashListeners) — the live
    // onSnapshot listeners pick up these writes on their own.
    if (failed > 0) {
      toast(`${n - failed} of ${n} ${orderWord} marked ${action.doneLabel}; ${failed} failed.`, "error");
    } else {
      toast(`${n} ${orderWord} marked ${action.doneLabel}.`, "success");
    }
  }

  
  async function loadRiderPlanPrices() {
    try {
      const snap = await db
        .collection(COL.platformConfig)
        .doc(COL.riderPlansDoc)
        .get(FS_GET_SERVER);
      if (!snap.exists) {
        cache.riderPlans = { ...DEFAULT_RIDER_PLAN_PRICES };
        return;
      }
      const d = snap.data() || {};
      const res = {};
      ["plan_1day", "plan_7day", "plan_14day", "plan_30day"].forEach((k) => {
        const def = DEFAULT_RIDER_PLAN_PRICES[k];
        const raw = d[k] || {};
        const origVal = Number(raw.originalPriceLkr);
        res[k] = {
          durationDays: Number(raw.durationDays) || def.durationDays,
          priceLkr: Number.isFinite(Number(raw.priceLkr)) && Number(raw.priceLkr) >= 0 ? Math.round(Number(raw.priceLkr)) : def.priceLkr,
          originalPriceLkr: Number.isFinite(origVal) && origVal > 0 ? Math.round(origVal) : null,
          title: String(raw.title || def.title),
        };
      });
      cache.riderPlans = res;
    } catch (e) {
      cache.riderPlans = { ...DEFAULT_RIDER_PLAN_PRICES };
      console.warn("loadRiderPlanPrices", e);
    }
  }

  function updateRiderPlanDiscountPreview(planKeyShort) {
    const origEl = document.getElementById(`plan-original-${planKeyShort}`);
    const priceEl = document.getElementById(`plan-price-${planKeyShort}`);
    const badgeEl = document.getElementById(`plan-badge-${planKeyShort}`);
    const prevEl = document.getElementById(`plan-preview-${planKeyShort}`);
    if (!priceEl || !prevEl) return;

    const orig = Math.max(0, Math.round(Number(origEl?.value) || 0));
    const price = Math.max(0, Math.round(Number(priceEl?.value) || 0));

    if (orig > price && price > 0) {
      const diff = orig - price;
      const pct = Math.round((diff / orig) * 100);
      if (badgeEl) {
        badgeEl.textContent = `${pct}% OFF`;
        badgeEl.style.display = "inline-block";
      }
      prevEl.innerHTML = `<span style="color: #16a34a; font-weight: 600;">Saves LKR ${diff.toLocaleString()} (${pct}% OFF)</span>`;
    } else {
      if (badgeEl) badgeEl.style.display = "none";
      prevEl.innerHTML = `<span style="color: var(--muted);">Standard pricing (no discount)</span>`;
    }
  }

  function renderRiderPlansForm() {
    const plans = cache.riderPlans || DEFAULT_RIDER_PLAN_PRICES;
    const setVal = (id, v) => {
      const el = document.getElementById(id);
      if (el) el.value = v != null && v !== "" ? v : "";
    };

    setVal("plan-price-1day", plans.plan_1day?.priceLkr ?? 200);
    setVal("plan-original-1day", plans.plan_1day?.originalPriceLkr ?? "");

    setVal("plan-price-7day", plans.plan_7day?.priceLkr ?? 800);
    setVal("plan-original-7day", plans.plan_7day?.originalPriceLkr ?? "");

    setVal("plan-price-14day", plans.plan_14day?.priceLkr ?? 1400);
    setVal("plan-original-14day", plans.plan_14day?.originalPriceLkr ?? "");

    setVal("plan-price-30day", plans.plan_30day?.priceLkr ?? 2500);
    setVal("plan-original-30day", plans.plan_30day?.originalPriceLkr ?? "");

    ["1day", "7day", "14day", "30day"].forEach((key) => {
      updateRiderPlanDiscountPreview(key);
      const origEl = document.getElementById(`plan-original-${key}`);
      const priceEl = document.getElementById(`plan-price-${key}`);
      if (origEl && !origEl.__boundDiscountListener) {
        origEl.__boundDiscountListener = true;
        origEl.addEventListener("input", () => updateRiderPlanDiscountPreview(key));
      }
      if (priceEl && !priceEl.__boundDiscountListener) {
        priceEl.__boundDiscountListener = true;
        priceEl.addEventListener("input", () => updateRiderPlanDiscountPreview(key));
      }
    });
  }

  async function saveRiderPlansFromForm() {
    const getPlan = (keyShort, durationDays, title) => {
      const p = Math.max(0, Math.round(Number(document.getElementById(`plan-price-${keyShort}`)?.value) || 0));
      const origRaw = document.getElementById(`plan-original-${keyShort}`)?.value;
      const origNum = Number(origRaw);
      const item = { durationDays, priceLkr: p, title };
      if (origRaw && Number.isFinite(origNum) && origNum > 0) {
        item.originalPriceLkr = Math.round(origNum);
      }
      return item;
    };

    const payload = {
      plan_1day: getPlan("1day", 1, "1-Day Plan"),
      plan_7day: getPlan("7day", 7, "7-Day Plan"),
      plan_14day: getPlan("14day", 14, "14-Day Plan"),
      plan_30day: getPlan("30day", 30, "30-Day Plan"),
      updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
    };

    await db
      .collection(COL.platformConfig)
      .doc(COL.riderPlansDoc)
      .set(payload, { merge: true });

    cache.riderPlans = payload;
    renderRiderPlansForm();
    toast("Rider subscription plan prices & discounts saved", "success");
  }

  function stopRiderSubscriptionsListeners() {
    riderSubscriptionsUnsubs.forEach((unsub) => {
      try {
        unsub();
      } catch (_) {}
    });
    riderSubscriptionsUnsubs = [];
    riderSubscriptionsErrors = {};
  }

  function setRiderSubscriptionsNavBadge(n) {
    const navBadge = document.getElementById("nav-rider-subscriptions");
    if (!navBadge) return;
    if (n > 0) {
      navBadge.textContent = String(n);
      navBadge.hidden = false;
    } else {
      navBadge.hidden = true;
    }
  }

  async function startRiderSubscriptionsListeners() {
    stopRiderSubscriptionsListeners();
    if (cache.riders.length === 0) {
      await loadRiders();
    }
    await new Promise((resolve) => {
      let pendingSettled = false;
      let historySettled = false;
      const checkDone = () => {
        if (pendingSettled && historySettled) resolve();
      };

      // 1. Pending approvals listener
      const unsubPending = db
        .collection(COL.riderPlanPurchases)
        .where("status", "==", "pending_approval")
        .orderBy("createdAt", "desc")
        .limit(100)
        .onSnapshot(
          (snap) => {
            cache.riderPlanPurchases = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
            setRiderSubscriptionsNavBadge(cache.riderPlanPurchases.length);
            renderRiderSubscriptions();
            if (!pendingSettled) {
              pendingSettled = true;
              checkDone();
            }
          },
          (err) => {
            console.error("riderPlanPurchases pending listener error:", err);
            riderSubscriptionsErrors.pending = err.message || String(err);
            renderRiderSubscriptions();
            if (!pendingSettled) {
              pendingSettled = true;
              checkDone();
            }
          }
        );
      riderSubscriptionsUnsubs.push(unsubPending);

      // 2. All purchases history listener
      const unsubHistory = db
        .collection(COL.riderPlanPurchases)
        .orderBy("createdAt", "desc")
        .limit(100)
        .onSnapshot(
          (snap) => {
            cache.riderPlanPurchasesHistory = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
            renderRiderSubscriptions();
            if (!historySettled) {
              historySettled = true;
              checkDone();
            }
          },
          (err) => {
            console.error("riderPlanPurchases history listener error:", err);
            riderSubscriptionsErrors.history = err.message || String(err);
            renderRiderSubscriptions();
            if (!historySettled) {
              historySettled = true;
              checkDone();
            }
          }
        );
      riderSubscriptionsUnsubs.push(unsubHistory);
    });
  }

  function renderRiderSubscriptions() {
    const ridersById = new Map((cache.riders || []).map((r) => [r.id, r]));

    // Render pending table
    const pendingTbody = document.querySelector("#table-rider-subscriptions tbody");
    if (pendingTbody) {
      const pendingList = cache.riderPlanPurchases || [];
      if (riderSubscriptionsErrors.pending) {
        pendingTbody.innerHTML = `<tr><td colspan="7" class="text-center text-muted" style="padding: 32px">Could not load pending approvals: ${escapeHtml(riderSubscriptionsErrors.pending)}</td></tr>`;
      } else if (pendingList.length === 0) {
        pendingTbody.innerHTML = `<tr><td colspan="7" class="text-center text-muted" style="padding: 32px">No pending subscription approvals.</td></tr>`;
      } else {
        pendingTbody.innerHTML = pendingList
          .map((p) => {
            const rider = ridersById.get(p.riderId) || {};
            const riderName = escapeHtml(rider.name || p.riderPhone || p.riderId || "Unknown Rider");
            const riderPhone = escapeHtml(rider.phone || p.riderPhone || "");
            const planTitle = escapeHtml(p.planTitle || `${p.durationDays || 1}-Day Plan`);
            const price = fmtMoney(p.priceLkr);
            const ref = escapeHtml(p.reference || "—");
            const slipCell = p.slipImageUrl
              ? `<a href="${escapeHtml(safeUrl(p.slipImageUrl))}" target="_blank" rel="noopener noreferrer" class="btn btn-sm btn-ghost" style="width:auto;display:inline-flex;align-items:center;gap:4px">
                  <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
                  View Slip
                </a>`
              : `<span class="text-muted">No Slip</span>`;
            const reqDate = fmtTs(p.createdAt);

            return `<tr>
              <td>
                <div style="font-weight: 600;">${riderName}</div>
                ${riderPhone ? `<div style="font-size: 12px; color: var(--muted);">${riderPhone}</div>` : ""}
              </td>
              <td><span class="badge badge-info">${planTitle}</span></td>
              <td><strong style="color: #16a34a;">${price}</strong></td>
              <td><code>${ref}</code></td>
              <td>${slipCell}</td>
              <td>${reqDate}</td>
              <td style="white-space: nowrap;">
                <button type="button" class="btn btn-sm btn-primary" data-approve-sub="${p.id}" style="width: auto; margin-right: 6px;">Approve</button>
                <button type="button" class="btn btn-sm btn-danger" data-reject-sub="${p.id}" style="width: auto;">Reject</button>
              </td>
            </tr>`;
          })
          .join("");
      }
    }

    // Render history table
    const historyTbody = document.querySelector("#table-rider-subscriptions-history tbody");
    if (historyTbody) {
      const historyList = cache.riderPlanPurchasesHistory || [];
      if (riderSubscriptionsErrors.history) {
        historyTbody.innerHTML = `<tr><td colspan="6" class="text-center text-muted" style="padding: 32px">Could not load subscription history: ${escapeHtml(riderSubscriptionsErrors.history)}</td></tr>`;
      } else if (historyList.length === 0) {
        historyTbody.innerHTML = `<tr><td colspan="6" class="text-center text-muted" style="padding: 32px">No subscription purchases yet.</td></tr>`;
      } else {
        historyTbody.innerHTML = historyList
          .map((p) => {
            const rider = ridersById.get(p.riderId) || {};
            const riderName = escapeHtml(rider.name || p.riderPhone || p.riderId || "Unknown Rider");
            const riderPhone = escapeHtml(rider.phone || p.riderPhone || "");
            const planTitle = escapeHtml(p.planTitle || `${p.durationDays || 1}-Day Plan`);
            const price = fmtMoney(p.priceLkr);
            const methodLabel = p.paymentProvider === "wallet"
              ? "Wallet Balance"
              : p.paymentProvider === "bank_transfer"
              ? "Bank Transfer"
              : p.paymentProvider === "payhere"
              ? "PayHere (Card)"
              : (p.paymentProvider || "—");

            let badgeType = "badge-pending";
            if (p.status === "paid") badgeType = "badge-delivered";
            else if (p.status === "rejected") badgeType = "badge-cancelled";
            else if (p.status === "pending_approval") badgeType = "badge-preparing";

            return `<tr>
              <td>
                <div style="font-weight: 500;">${riderName}</div>
                ${riderPhone ? `<div style="font-size: 12px; color: var(--muted);">${riderPhone}</div>` : ""}
              </td>
              <td>${planTitle}</td>
              <td><strong>${price}</strong></td>
              <td><span style="font-size: 13px;">${escapeHtml(methodLabel)}</span></td>
              <td><span class="badge ${badgeType}">${escapeHtml(p.status || "—")}</span></td>
              <td>${fmtTs(p.createdAt)}</td>
            </tr>`;
          })
          .join("");
      }
    }
  }

  async function settleRiderSubscription(purchaseId, action) {
    if (!purchaseId) return;
    if (action === "approve") {
      if (!confirm("Approve this rider subscription and activate the plan immediately?")) {
        return;
      }
      try {
        await functionsClient.httpsCallable("adminApproveRiderPlanPurchase")({ purchaseId });
        toast("Rider subscription approved and plan activated!", "success");
      } catch (e) {
        toast(e.message || String(e), "error");
      }
    } else if (action === "reject") {
      const reason = prompt("Enter reason for rejection (optional):", "Bank transfer slip could not be verified");
      if (reason === null) return;
      try {
        await functionsClient.httpsCallable("adminRejectRiderPlanPurchase")({
          purchaseId,
          reason: reason.trim(),
        });
        toast("Rider subscription rejected.", "success");
      } catch (e) {
        toast(e.message || String(e), "error");
      }
    }
  }

  async function loadPlatformFees() {
    try {
      const snap = await db
        .collection(COL.platformConfig)
        .doc(COL.platformFeesDoc)
        .get(FS_GET_SERVER);
      if (!snap.exists) {
        cache.platformFees = { ...PLATFORM_FEES_DEFAULTS };
        return;
      }
      cache.platformFees = parsePlatformFees(snap.data() || {});
    } catch (e) {
      cache.platformFees = { ...PLATFORM_FEES_DEFAULTS };
      console.warn("loadPlatformFees", e);
    }
  }

  const PF_FIELDS = {
    serviceChargePercent: ["fee-service-charge-pct", "Service charge"],
    rideCommissionLkr: ["fee-ride-commission", "Fee per ride"],
    rideCommissionPercent: ["fee-ride-commission-pct", "Ride fee percentage"],
    orderRiderCommissionLkr: ["fee-order-rider-commission", "Fee per delivery"],
    orderRiderCommissionPercent: ["fee-order-rider-commission-pct", "Delivery fee percentage"],
    maxRiderBrumOwedLkr: ["fee-max-brum-owed", "Max BRUM fees owed"],
    maxRiderShopOwedLkr: ["fee-max-shop-owed", "Max shop money owed"],
    minDeliveryFeeLkr: ["fee-min-delivery", "Minimum delivery fee"],
    pricePerKmLkr: ["fee-per-km", "Per km fee"],
    shopMonthlyCommissionPercent: ["fee-shop-monthly-pct", "Shop monthly commission"],
    ipgFeePercent: ["fee-ipg-pct", "Bank processing fee"],
    emergencyFeeLkr: ["fee-emergency-lkr", "Emergency fee"],
  };
  /** Fixed / percent switches: key -> [radio group name, label]. */
  const PF_TYPES = {
    rideCommissionType: ["fee-ride-type", "Ride fee type"],
    orderRiderCommissionType: ["fee-order-type", "Delivery fee type"],
  };
  const pfType = (name) =>
    document.querySelector(`input[name="${name}"]:checked`)?.value === "percent" ? "percent" : "fixed";
  /** Same maths as computeRiderFeeLkr in functions/src/riderFeeLogic.ts. */
  function pfRiderFee(amount, typeName, fixedId, pctId) {
    const raw = pfType(typeName) === "percent" ? Math.round((amount * pfNum(pctId)) / 100) : pfNum(fixedId);
    return Math.min(Math.max(0, raw), Math.max(0, amount));
  }
  const pfNum = (id) => Number(document.getElementById(id)?.value) || 0;
  const pfLkr = (n) => "LKR " + Math.round(n).toLocaleString("en-LK");

  function pfUpdate() {
    const f = cache.platformFees || PLATFORM_FEES_DEFAULTS;
    let dirty = false;
    document.querySelectorAll(".pf-field.is-changed").forEach((el) => el.classList.remove("is-changed"));
    for (const [key, [id]] of Object.entries(PF_FIELDS)) {
      const el = document.getElementById(id);
      if (!el || String(el.value).trim() === String(f[key] ?? "")) continue;
      el.closest(".pf-field")?.classList.add("is-changed");
      dirty = true;
    }
    for (const [key, [name]] of Object.entries(PF_TYPES)) {
      const type = pfType(name);
      const field = document.querySelector(`input[name="${name}"]`)?.closest(".pf-field");
      if (!field) continue;
      field.querySelectorAll("[data-pf-type]").forEach((el) => {
        el.hidden = el.getAttribute("data-pf-type") !== type;
      });
      if (type !== f[key]) {
        field.classList.add("is-changed");
        dirty = true;
      }
    }
    const d = document.getElementById("pf-dirty");
    if (d) d.hidden = !dirty;
    const r = document.getElementById("btn-pf-reset");
    if (r) r.hidden = !dirty;
    const out = document.getElementById("pf-sim-out");
    if (!out) return;
    const sub = pfNum("pf-s-sub");
    const km = pfNum("pf-s-km");
    const online = document.getElementById("pf-s-online")?.checked;
    const emg = document.getElementById("pf-s-emg")?.checked;
    const service = Math.floor((sub * pfNum("fee-service-charge-pct")) / 100);
    // Same curve as the server: min fee for the first 1.5 km, then ceil(extra km × rate), capped at LKR 850.
    const delivery = km <= 1.5 ? pfNum("fee-min-delivery") : Math.min(850, pfNum("fee-min-delivery") + Math.ceil((km - 1.5) * pfNum("fee-per-km")));
    const emergency = emg ? pfNum("fee-emergency-lkr") : 0;
    const pre = sub + service + delivery + emergency;
    const bank = online ? Math.floor((pre * pfNum("fee-ipg-pct")) / 100) : 0;
    const total = pre + bank;
    const riderFee = pfRiderFee(delivery, "fee-order-type", "fee-order-rider-commission", "fee-order-rider-commission-pct");
    const row = (l, v, cls = "") => `<div class="pf-row ${cls}"><span>${l}</span><b>${v}</b></div>`;
    out.innerHTML =
      row("Subtotal", pfLkr(sub)) +
      row("Service charge", pfLkr(service)) +
      row(`Delivery (${km} km)`, pfLkr(delivery)) +
      (emg ? row("Emergency", pfLkr(emergency)) : "") +
      (online ? row("Bank fee", pfLkr(bank)) : "") +
      row("Customer pays", pfLkr(total), "pf-row--total") +
      row("Platform keeps", pfLkr(service + riderFee), "pf-row--keep") +
      row("If the rider has a plan", pfLkr(service));

    const rideOut = document.getElementById("pf-ride-out");
    if (!rideOut) return;
    const fare = pfNum("pf-s-fare");
    const fee = pfRiderFee(fare, "fee-ride-type", "fee-ride-commission", "fee-ride-commission-pct");
    rideOut.innerHTML =
      row("Cash: rider collects", pfLkr(fare)) +
      row("Rider hands over to BRUM", pfLkr(fee), "pf-row--keep") +
      row("Rider keeps", pfLkr(fare - fee), "pf-row--total") +
      row("Paid online: added to rider wallet", pfLkr(fare - fee)) +
      row("Rider with an active plan hands over", pfLkr(0));
  }

  function renderPlatformFeesForm() {
    const f = cache.platformFees || PLATFORM_FEES_DEFAULTS;
    for (const [key, [id]] of Object.entries(PF_FIELDS)) {
      const el = document.getElementById(id);
      if (el) el.value = f[key];
    }
    for (const [key, [name]] of Object.entries(PF_TYPES)) {
      const el = document.querySelector(`input[name="${name}"][value="${f[key] === "percent" ? "percent" : "fixed"}"]`);
      if (el) el.checked = true;
    }
    const view = document.querySelector('[data-view="platform-fees"]');
    if (view && !view.dataset.pfBound) {
      view.dataset.pfBound = "1";
      view.querySelectorAll(".pf input").forEach((el) => {
        el.addEventListener("input", pfUpdate);
        el.addEventListener("change", pfUpdate);
      });
      document.getElementById("btn-pf-reset")?.addEventListener("click", renderPlatformFeesForm);
    }
    pfUpdate();
  }

  const PF_HISTORY_LABELS = {
    ...Object.fromEntries(Object.entries({ ...PF_FIELDS, ...PF_TYPES }).map(([k, v]) => [k, v[1]])),
    maxRiderCashOwedLkr: "Max owed (single limit)",
    maxRiderCashInHandLkr: "Max cash in hand",
  };

  function pfHistoryValue(key, v) {
    if (v == null || v === "") return "not set";
    if (key.endsWith("Type")) return v === "percent" ? "Percentage" : "Fixed amount";
    return key.endsWith("Percent") ? `${v}%` : pfLkr(Number(v));
  }

  async function loadPlatformFeesHistory() {
    const el = document.getElementById("pf-history");
    if (!el) return;
    try {
      // Equality only, sorted here, so no composite index is needed.
      const snap = await db.collection("admin_audit_log").where("targetId", "==", "fees").get(FS_GET_SERVER);
      const ms = (r) => r.createdAt?.toMillis?.() || 0;
      const rows = snap.docs
        .map((x) => x.data())
        .filter((r) => r.targetType === "platform_config")
        .sort((a, b) => ms(b) - ms(a))
        .slice(0, 20);
      if (!rows.length) {
        el.innerHTML = '<p class="pf-hist__empty">No rate changes recorded yet.</p>';
        return;
      }
      el.innerHTML = rows
        .map((r) => {
          const before = r.before || {};
          const after = r.after || {};
          const changes = Object.keys(after)
            .filter((k) => PF_HISTORY_LABELS[k] && before[k] !== after[k])
            .map(
              (k) =>
                `<li>${escapeHtml(PF_HISTORY_LABELS[k])}: ${escapeHtml(pfHistoryValue(k, before[k]))} → <b>${escapeHtml(pfHistoryValue(k, after[k]))}</b></li>`
            )
            .join("");
          return `<div class="pf-hist__row"><div class="pf-hist__when">${escapeHtml(fmtTs(r.createdAt))}<small>Admin ${escapeHtml(String(r.actorUid || "").slice(0, 8))}</small></div><div><ul>${changes}</ul><p>${escapeHtml(r.reason || "")}</p></div></div>`;
        })
        .join("");
    } catch (e) {
      console.warn("loadPlatformFeesHistory", e);
      el.innerHTML = '<p class="pf-hist__empty">Could not load the change history.</p>';
    }
  }

  async function savePlatformFeesFromForm() {
    const percent = Object.keys(PF_FIELDS).filter((k) => k.endsWith("Percent"));
    const positive = ["minDeliveryFeeLkr", "pricePerKmLkr"];
    const fees = {};
    for (const [key, [elId, label]] of Object.entries(PF_FIELDS)) {
      const el = document.getElementById(elId);
      const raw = String(el?.value ?? "").trim();
      const n = Number(raw);
      const fail = (msg) => {
        el?.focus();
        throw new Error(`${label}: ${msg}`);
      };
      if (raw === "" || !Number.isFinite(n)) fail("enter a number.");
      if (percent.includes(key)) {
        if (n < 0 || n > 100) fail("must be between 0 and 100.");
      } else {
        if (!Number.isInteger(n)) fail("must be a whole number.");
        if (n < (positive.includes(key) ? 1 : 0)) fail(positive.includes(key) ? "must be at least 1." : "must be 0 or more.");
      }
      fees[key] = n;
    }
    for (const [key, [name]] of Object.entries(PF_TYPES)) fees[key] = pfType(name);
    const reasonEl = document.getElementById("fee-reason");
    const reason = (reasonEl?.value || "").trim();
    if (reason.length < 3) {
      reasonEl?.focus();
      throw new Error("Enter a reason for this change (min 3 characters).");
    }
    const res = await callAdmin("adminUpdatePlatformFees", { fees, reason });
    if (!res || res.changed === false) {
      toast("No fee values changed.", "info");
      return;
    }
    if (reasonEl) reasonEl.value = "";
    cache.platformFees = { ...cache.platformFees, ...fees };
    pfUpdate();
    toast("Platform fees saved", "success");
    loadPlatformFeesHistory();
  }

  function seedInvoiceMonthInput() {
    const el = document.getElementById("invoice-month");
    if (!el || el.value) return;
    const now = new Date();
    el.value = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}`;
  }

  function selectedInvoiceMonthKey() {
    const el = document.getElementById("invoice-month");
    const v = (el && el.value) || "";
    if (/^\d{4}-\d{2}$/.test(v)) return v;
    const now = new Date();
    return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}`;
  }

  async function loadMonthlyInvoicesForSelectedMonth() {
    const monthKey = selectedInvoiceMonthKey();
    const invoices = [];
    const vendors = cache.vendors || [];
    await Promise.all(
      vendors.slice(0, 300).map(async (v) => {
        try {
          const snap = await db
            .collection(COL.vendors)
            .doc(v.id)
            .collection("monthly_invoices")
            .doc(monthKey)
            .get(FS_GET_SERVER);
          if (snap.exists) {
            invoices.push({ id: snap.id, vendorDocId: v.id, ...snap.data() });
          }
        } catch (_) {}
      })
    );
    invoices.sort((a, b) =>
      String(a.vendorName || a.vendorDocId || "").localeCompare(
        String(b.vendorName || b.vendorDocId || "")
      )
    );
    cache.monthlyInvoices = invoices;
  }

  function renderMonthlyInvoices() {
    const tbody = document.querySelector("#table-monthly-invoices tbody");
    if (!tbody) return;
    const list = cache.monthlyInvoices || [];
    if (!list.length) {
      tbody.innerHTML =
        '<tr><td colspan="7" style="color:var(--muted)">No invoices for this month yet. Generate from monthly stats.</td></tr>';
      return;
    }
    tbody.innerHTML = list
      .map((inv) => {
        const vendorId = inv.vendorDocId || inv.vendorId || "";
        const monthKey = inv.monthKey || inv.id || "";
        return `<tr>
          <td data-label="Shop">${escapeHtml(inv.vendorName || vendorId)}</td>
          <td data-label="Month">${escapeHtml(monthKey)}</td>
          <td data-label="Net sales">${fmtMoney(inv.netSalesLkr)}</td>
          <td data-label="Fee %">${escapeHtml(String(inv.feePercent ?? ""))}%</td>
          <td data-label="Fee">${fmtMoney(inv.feeLkr)}</td>
          <td data-label="Status"><span class="badge">${escapeHtml(inv.status || "pending")}</span></td>
          <td class="row-actions" data-label="Actions">
            <button type="button" class="btn btn-ghost btn-sm" data-inv-status="invoiced" data-vendor="${escapeHtml(vendorId)}" data-month="${escapeHtml(monthKey)}">Mark invoiced</button>
            <button type="button" class="btn btn-ghost btn-sm" data-inv-status="paid" data-vendor="${escapeHtml(vendorId)}" data-month="${escapeHtml(monthKey)}">Mark paid</button>
          </td>
        </tr>`;
      })
      .join("");
  }

  async function generateMonthlyInvoices() {
    const monthKey = selectedInvoiceMonthKey();
    await loadPlatformFees();
    const feePercent = Number(cache.platformFees.shopMonthlyCommissionPercent) || 0;
    const vendors = cache.vendors || [];
    let created = 0;
    for (const v of vendors) {
      let netSales = 0;
      try {
        const statsSnap = await db
          .collection(COL.vendors)
          .doc(v.id)
          .collection("monthly_stats")
          .doc(monthKey)
          .get(FS_GET_SERVER);
        if (statsSnap.exists) {
          netSales = Number(statsSnap.data().netSalesLkr) || 0;
        }
      } catch (_) {
        continue;
      }
      if (netSales <= 0) continue;
      const feeLkr = Math.round((netSales * feePercent) / 100);
      const ref = db
        .collection(COL.vendors)
        .doc(v.id)
        .collection("monthly_invoices")
        .doc(monthKey);
      const existing = await ref.get(FS_GET_SERVER);
      const prev = existing.exists ? existing.data() : null;
      const status = prev && prev.status ? prev.status : "pending";
      await ref.set(
        {
          vendorId: v.id,
          vendorName: v.name || v.shopName || v.id,
          monthKey,
          netSalesLkr: netSales,
          feePercent,
          feeLkr,
          status,
          notes: (prev && prev.notes) || "",
          createdAt: prev && prev.createdAt
            ? prev.createdAt
            : firebase.firestore.FieldValue.serverTimestamp(),
          updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
          ...(prev && prev.invoicedAt ? { invoicedAt: prev.invoicedAt } : {}),
          ...(prev && prev.paidAt ? { paidAt: prev.paidAt } : {}),
        },
        { merge: true }
      );
      created += 1;
    }
    await loadMonthlyInvoicesForSelectedMonth();
    renderMonthlyInvoices();
    toast(`Updated ${created} invoice(s) for ${monthKey}`, "success");
  }

  async function setMonthlyInvoiceStatus(vendorId, monthKey, status) {
    const ref = db
      .collection(COL.vendors)
      .doc(vendorId)
      .collection("monthly_invoices")
      .doc(monthKey);
    const patch = {
      status,
      updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
    };
    if (status === "invoiced") {
      patch.invoicedAt = firebase.firestore.FieldValue.serverTimestamp();
    }
    if (status === "paid") {
      patch.paidAt = firebase.firestore.FieldValue.serverTimestamp();
    }
    await ref.set(patch, { merge: true });
    await loadMonthlyInvoicesForSelectedMonth();
    renderMonthlyInvoices();
    toast(`Invoice marked ${status}`, "success");
  }

  elLogout?.addEventListener("click", async () => {
    try {
      if (window.MndFirebase.terminateFirestore) {
        await window.MndFirebase.terminateFirestore();
      }
      await auth.signOut();
    } catch (_) {}
    redirectToLogin();
  });

  elNav.forEach((btn) => {
    btn.addEventListener("click", () => window.MndRouter.navigate(btn.getAttribute("data-nav")));
  });

  document.getElementById("btn-new-order")?.addEventListener("click", () => openOrderCreate());
  document.getElementById("btn-orders-prev")?.addEventListener("click", async () => {
    await loadOrdersPage("prev");
    renderOrders();
  });
  document.getElementById("btn-orders-next")?.addEventListener("click", async () => {
    await loadOrdersPage("next");
    renderOrders();
  });
  
  document.getElementById("btn-save-rider-plans")?.addEventListener("click", () => {
    saveRiderPlansFromForm().catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("btn-reset-rider-plans")?.addEventListener("click", () => {
    cache.riderPlans = { ...DEFAULT_RIDER_PLAN_PRICES };
    renderRiderPlansForm();
    toast("Reset form to default plan prices (click Save to persist)", "info");
  });

  document.getElementById("btn-save-platform-fees")?.addEventListener("click", () => {
    savePlatformFeesFromForm().catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("btn-reload-withdrawals")?.addEventListener("click", () => {
    // Data is live (startWithdrawalsListeners) — this just restarts the
    // listener, useful if it dropped after an error.
    startWithdrawalsListeners().catch((e) => toast(e.message || String(e), "error"));
  });
  document.querySelector("#table-withdrawals")?.addEventListener("click", (e) => {
    const payBtn = e.target.closest("[data-pay-withdrawal]");
    if (payBtn) {
      settleWithdrawal(payBtn.getAttribute("data-rider"), payBtn.getAttribute("data-pay-withdrawal"), "paid");
      return;
    }
    const rejectBtn = e.target.closest("[data-reject-withdrawal]");
    if (rejectBtn) {
      settleWithdrawal(rejectBtn.getAttribute("data-rider"), rejectBtn.getAttribute("data-reject-withdrawal"), "rejected");
    }
  });
  document.getElementById("btn-reload-rider-subscriptions")?.addEventListener("click", () => {
    startRiderSubscriptionsListeners().catch((e) => toast(e.message || String(e), "error"));
  });
  document.querySelector("#table-rider-subscriptions")?.addEventListener("click", (e) => {
    const approveBtn = e.target.closest("[data-approve-sub]");
    if (approveBtn) {
      settleRiderSubscription(approveBtn.getAttribute("data-approve-sub"), "approve");
      return;
    }
    const rejectBtn = e.target.closest("[data-reject-sub]");
    if (rejectBtn) {
      settleRiderSubscription(rejectBtn.getAttribute("data-reject-sub"), "reject");
    }
  });
  document.getElementById("btn-reload-refund-requests")?.addEventListener("click", () => {
    // Data is live (startRefundRequestsListeners) — this just restarts the
    // listener, useful if it dropped after an error.
    startRefundRequestsListeners().catch((e) => toast(e.message || String(e), "error"));
  });
  document.querySelector("#table-refund-requests")?.addEventListener("click", (e) => {
    const approveBtn = e.target.closest("[data-approve-refund]");
    if (approveBtn) {
      approveRefundRequest(approveBtn.getAttribute("data-approve-refund"));
      return;
    }
    const manualBtn = e.target.closest("[data-mark-refund-manual]");
    if (manualBtn) {
      markRefundRequestManual(manualBtn.getAttribute("data-mark-refund-manual"));
      return;
    }
    const dismissBtn = e.target.closest("[data-dismiss-refund]");
    if (dismissBtn) {
      dismissRefundRequest(dismissBtn.getAttribute("data-dismiss-refund"));
    }
  });
  document.getElementById("btn-reload-vendor-payouts")?.addEventListener("click", () => {
    // Data is live (startVendorPayoutsListeners) — this just restarts the
    // listener, useful if it dropped after an error.
    startVendorPayoutsListeners().catch((e) => toast(e.message || String(e), "error"));
  });
  document.querySelector("#table-vendor-payouts")?.addEventListener("click", (e) => {
    const payBtn = e.target.closest("[data-pay-vendor-payout]");
    if (payBtn) {
      settleVendorPayout(payBtn.getAttribute("data-vendor"), payBtn.getAttribute("data-pay-vendor-payout"), "paid");
      return;
    }
    const rejectBtn = e.target.closest("[data-reject-vendor-payout]");
    if (rejectBtn) {
      settleVendorPayout(rejectBtn.getAttribute("data-vendor"), rejectBtn.getAttribute("data-reject-vendor-payout"), "rejected");
    }
  });
  document.getElementById("btn-reload-shop-cash")?.addEventListener("click", () => {
    // Data is live (startProductCashListeners) — this just restarts the
    // listeners, useful if one of them dropped after an error.
    startProductCashListeners().catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("shop-cash-tabs")?.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-shop-cash-tab]");
    if (!btn) return;
    shopCashActiveTab = btn.getAttribute("data-shop-cash-tab");
    renderProductCash();
  });
  document.querySelector("#table-shop-cash")?.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-product-cash-day-action]");
    if (btn) settleProductCash(btn.getAttribute("data-product-cash-day-action"));
  });
  document.getElementById("filter-shop-cash-shop")?.addEventListener("change", () => renderProductCash());
  document.getElementById("btn-reload-rider-cash")?.addEventListener("click", () => {
    // Data is live (startRiderCashListeners) — this just restarts the
    // listeners, useful if one of them dropped after an error.
    startRiderCashListeners().catch((e) => toast(e.message || String(e), "error"));
  });
  document.querySelector("#table-cash-settlements")?.addEventListener("click", (e) => {
    const confirmBtn = e.target.closest("[data-confirm-cash]");
    if (confirmBtn) {
      settleRiderCash(
        confirmBtn.getAttribute("data-rider"),
        confirmBtn.getAttribute("data-confirm-cash"),
        "confirm"
      );
      return;
    }
    const rejectBtn = e.target.closest("[data-reject-cash]");
    if (rejectBtn) {
      settleRiderCash(
        rejectBtn.getAttribute("data-rider"),
        rejectBtn.getAttribute("data-reject-cash"),
        "reject"
      );
    }
  });
  document.getElementById("btn-save-ride-fares")?.addEventListener("click", () => {
    saveRideFares().catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("btn-reset-ride-fares")?.addEventListener("click", () => resetRideFaresToDefaults());
  document.getElementById("ride-fare-sample-km")?.addEventListener("input", updateRideFarePreviews);
  document.getElementById("ride-fare-sample-stops")?.addEventListener("input", updateRideFarePreviews);
  document.getElementById("ride-fare-sample-waiting")?.addEventListener("input", updateRideFarePreviews);
  document.getElementById("ride-fare-sample-midride-waiting")?.addEventListener("input", updateRideFarePreviews);
  const debouncedRenderRatings = ui().debounce
    ? ui().debounce(() => renderRatings(), 220)
    : () => renderRatings();
  document.getElementById("filter-ratings")?.addEventListener("input", debouncedRenderRatings);
  document.getElementById("filter-rating-stars")?.addEventListener("change", () => renderRatings());
  document.getElementById("filter-rating-status")?.addEventListener("change", () => renderRatings());
  document.getElementById("btn-generate-monthly-invoices")?.addEventListener("click", () => {
    generateMonthlyInvoices().catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("btn-reload-monthly-invoices")?.addEventListener("click", () => {
    loadMonthlyInvoicesForSelectedMonth()
      .then(() => renderMonthlyInvoices())
      .catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("invoice-month")?.addEventListener("change", () => {
    loadMonthlyInvoicesForSelectedMonth()
      .then(() => renderMonthlyInvoices())
      .catch((e) => toast(e.message || String(e), "error"));
  });
  document.querySelector("#table-monthly-invoices")?.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-inv-status]");
    if (!btn) return;
    const vendorId = btn.getAttribute("data-vendor");
    const monthKey = btn.getAttribute("data-month");
    const status = btn.getAttribute("data-inv-status");
    if (!vendorId || !monthKey || !status) return;
    setMonthlyInvoiceStatus(vendorId, monthKey, status).catch((err) =>
      toast(err.message || String(err), "error")
    );
  });
  const debouncedRenderOrders = ui().debounce
    ? ui().debounce(() => renderOrders(), 280)
    : () => renderOrders();
  document.getElementById("filter-orders")?.addEventListener("input", debouncedRenderOrders);
  document.getElementById("filter-order-status")?.addEventListener("change", () => renderOrders());
  const debouncedRenderTrips = ui().debounce
    ? ui().debounce(() => renderTrips(), 280)
    : () => renderTrips();
  document.getElementById("filter-rides")?.addEventListener("input", debouncedRenderTrips);
  document.getElementById("filter-ride-status")?.addEventListener("change", () => renderTrips());
  const debouncedRenderProducts = ui().debounce
    ? ui().debounce(() => window.renderProducts(), 280)
    : () => window.renderProducts();
  ["filter-product-shop", "filter-product-status", "filter-product-image", "filter-product-price", "sort-products"].forEach((fid) =>
    document.getElementById(fid)?.addEventListener("change", () => window.renderProducts())
  );
  document.getElementById("btn-clear-product-filters")?.addEventListener("click", () => {
    ["filter-products", "filter-product-shop", "filter-product-status", "filter-product-image", "filter-product-price"].forEach((fid) => {
      const el = document.getElementById(fid);
      if (el) el.value = "";
    });
    window.renderProducts();
  });
  document.getElementById("filter-products")?.addEventListener("input", debouncedRenderProducts);
  const debouncedRenderCustomers = ui().debounce
    ? ui().debounce(() => renderCustomers(), 220)
    : () => renderCustomers();
  document.getElementById("filter-customers")?.addEventListener("input", debouncedRenderCustomers);
  document.getElementById("filter-customer-role")?.addEventListener("change", () => renderCustomers());
  const debouncedRenderSupportThreads = ui().debounce
    ? ui().debounce(() => renderSupportThreads(), 200)
    : () => renderSupportThreads();
  document.getElementById("filter-support-threads")?.addEventListener("input", debouncedRenderSupportThreads);
  document.getElementById("support-thread-list")?.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-thread-id]");
    if (!btn) return;
    openSupportThread(btn.getAttribute("data-thread-id"));
  });
  document.getElementById("btn-send-support-reply")?.addEventListener("click", () => {
    sendActiveSupportReply().catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("support-reply-input")?.addEventListener("keydown", (e) => {
    if (e.key === "Enter" && !e.shiftKey) {
      e.preventDefault();
      sendActiveSupportReply().catch((err) => toast(err.message || String(err), "error"));
    }
  });
  const debouncedRenderVendorSupportThreads = ui().debounce
    ? ui().debounce(() => renderVendorSupportThreads(), 200)
    : () => renderVendorSupportThreads();
  document.getElementById("filter-vendor-support-threads")?.addEventListener("input", debouncedRenderVendorSupportThreads);
  document.getElementById("vendor-support-thread-list")?.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-vendor-thread-id]");
    if (!btn) return;
    openVendorSupportThread(btn.getAttribute("data-vendor-thread-id"));
  });
  document.getElementById("btn-send-vendor-support-reply")?.addEventListener("click", () => {
    sendActiveVendorSupportReply().catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("vendor-support-reply-input")?.addEventListener("keydown", (e) => {
    if (e.key === "Enter" && !e.shiftKey) {
      e.preventDefault();
      sendActiveVendorSupportReply().catch((err) => toast(err.message || String(err), "error"));
    }
  });
  const debouncedRenderOngoing = ui().debounce
    ? ui().debounce(() => renderOngoingRiders(), 220)
    : () => renderOngoingRiders();
  document.getElementById("filter-ongoing-riders")?.addEventListener("input", debouncedRenderOngoing);
  document.getElementById("filter-ongoing-type")?.addEventListener("change", () => renderOngoingRiders());
  document.getElementById("btn-refresh-ongoing-riders")?.addEventListener("click", () => {
    if (cache.riders.length === 0) {
      loadRiders()
        .then(() => startOngoingJobsListeners())
        .then(() => {
          renderOngoingRiders();
          toast("Ongoing riders refreshed.", "success");
        })
        .catch((e) => toast(e.message || String(e), "error"));
      return;
    }
    startOngoingJobsListeners()
      .then(() => {
        renderOngoingRiders();
        toast("Ongoing riders refreshed.", "success");
      })
      .catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("btn-new-vendor")?.addEventListener("click", () => openVendorModal(null));
  document.getElementById("btn-new-product")?.addEventListener("click", () => openProductModal(null));
  document.getElementById("btn-new-banner")?.addEventListener("click", () => openBannerModal(null));
  document.getElementById("btn-new-coupon")?.addEventListener("click", () => openCouponModal(null));
  document.getElementById("btn-new-offer")?.addEventListener("click", () => openOfferModal());
  document.getElementById("offers-status-filter")?.addEventListener("change", () => renderOffers());
  document.getElementById("btn-refresh-job-reports")?.addEventListener("click", () => {
    loadJobReports()
      .then(() => {
        renderJobReports();
        toast("Reported jobs refreshed.", "success");
      })
      .catch((e) => toast(e.message || String(e), "error"));
  });
  document.getElementById("btn-new-job")?.addEventListener("click", () => openJobModal(null));
  document.getElementById("btn-add-shop-category")?.addEventListener("click", () => addShopCategoryFromWebForm());
  document.getElementById("shop-category-new-label")?.addEventListener("keydown", (e) => {
    if (e.key === "Enter") {
      e.preventDefault();
      addShopCategoryFromWebForm();
    }
  });
  document.getElementById("btn-add-shop-type")?.addEventListener("click", () => addShopTypeFromWebForm());
  document.getElementById("shop-type-new-label")?.addEventListener("keydown", (e) => {
    if (e.key === "Enter") {
      e.preventDefault();
      addShopTypeFromWebForm();
    }
  });
  document.getElementById("btn-add-grocery-aisle")?.addEventListener("click", () => addGroceryAisleFromWebForm());
  document.getElementById("grocery-aisle-new-label")?.addEventListener("keydown", (e) => {
    if (e.key === "Enter") {
      e.preventDefault();
      addGroceryAisleFromWebForm();
    }
  });
  document.getElementById("btn-seed-grocery-aisles")?.addEventListener("click", () => seedGroceryAislesDefaults());
  document.getElementById("btn-new-rider")?.addEventListener("click", () => openRiderModal(null));
  document.getElementById("btn-refresh")?.addEventListener("click", () => {
    loadViewData(currentView)
      .then(() => toast("Data refreshed.", "success"))
      .catch((e) => toast(e.message || String(e), "error"));
  });

  try {
    initFirebase();
  } catch (e) {
    redirectToLogin("Firebase init failed: " + (e.message || String(e)));
    return;
  }

  let dashboardSessionReady = false;

  async function bootstrapDashboardAuth() {
    const user = await window.MndFirebase.waitForAuthState();
    if (!user) {
      if (elTopEmail) elTopEmail.textContent = "";
      redirectToLogin();
      return;
    }
    try {
      await user.getIdToken();
      await assertAdmin(user.uid);
      hideAuthGate();
      if (elTopEmail) elTopEmail.textContent = user.email || user.uid;
      startPaymentAlerts();
      if (window.MndRouter) {
        window.MndRouter.init({ defaultName: "dashboard" });
      } else {
        await loadViewData(currentView);
        if (currentView === "dashboard") renderDashboard();
      }
      dashboardSessionReady = true;
    } catch (err) {
      try {
        await firebase.auth().signOut();
      } catch (_) {}
      redirectToLogin(err.message || "Not authorized.");
    }
  }

  if (typeof firebase !== "undefined" && firebase.apps.length) {
    bootstrapDashboardAuth().catch((e) => redirectToLogin(e.message || String(e)));

    firebase.auth().onAuthStateChanged((user) => {
      if (!dashboardSessionReady) {
        return;
      }
      if (!user) {
        redirectToLogin();
      }
    });
  }
})();
