# BRUM — Database & Data Layer Overview

This document describes the **current** data storage used by the BRUM workspace (`mnd_customer` Flutter app, `mnd_web` static site) and **likely future** extensions. Primary online database: **Google Cloud Firestore** (Firebase project referenced from app config, e.g. `mnd-masterndelivery`).

---

## 1. Project layout (data-related)

| Area | Role |
|------|------|
| `mnd_customer/` | Main Flutter app: Firestore reads/writes, Firebase Auth, FCM |
| `mnd_customer/lib/core/constants/firebase_collections.dart` | Canonical collection name constants |
| `mnd_customer/firestore.rules` | Server-side access control |
| `mnd_customer/firestore.indexes.json` | Composite indexes for queries |
| `mnd_web/js/firebase-config.js` | Web Firebase client config (same project as mobile where applicable) |

**Not a server SQL database:** there is no Postgres/MySQL schema in-repo; operational truth for users, catalog, and orders is **Firestore documents**.

---

## 2. Other persistence (non-Firestore)

| Mechanism | Data | Notes |
|-----------|------|--------|
| **Firebase Authentication** | UID, phone/email providers, tokens | User identity; `customers/{uid}` doc mirrors profile fields |
| **SharedPreferences** | Notification UI toggles (`notif_pref_order_updates`, `notif_pref_promotions`) | Local only; FCM topics `mnd_order_updates`, `mnd_promotions` synced on device |
| **In-memory (Riverpod)** | Shopping cart, coupons, delivery notes, map drop-off coords | Not persisted to Firestore until checkout |
| **FCM** | Push delivery | Topics documented in `NotificationSettingsRepository`; no `device_tokens` writes found in `mnd_customer` — `mnd_rider` does write `device_tokens` (see §3.9) |

---

## 3. Firestore collections (as implemented)

### 3.1 `customers` / `{uid}`

**Purpose:** Profile and role for signed-in customer/vendor/admin users; subcollection for saved addresses.

**Migration:** If you previously used the `users` collection, copy or move documents to `customers` with the same document id (Auth UID), then deploy updated rules and apps.

**Created/updated by app (`phone_auth_controller`, profile repo):**

| Field | Type | Notes |
|-------|------|--------|
| `uid` | string | Must match Auth UID; enforced on create |
| `role` | string | Default `'customer'` on customer sign-up. **Shop app** can self-register as **`vendor`** with `vendorStoreId == uid` (see `validVendorUserCreate` in rules); store doc `vendors/{uid}`. |
| `displayName` | string? | Merged with Auth display name in UI |
| `email` | string? | Optional; can be deleted on profile update |
| `phoneNumber` | string? | From phone auth or Google |
| `createdAt` | timestamp | Server on first create |
| `updatedAt` | timestamp | Server on updates |

**Optional (read by `CustomerProfile.merge` if present):**

| Field | Type |
|-------|------|
| `photoUrl` | string? |

**Job posting membership credits (admin-granted):**

| Field | Type | Notes |
|-------|------|--------|
| `jobPostCredits` | number | Remaining job posts the customer may submit (default `0` if missing). Each successful customer job create decrements by 1. |
| `jobPostCreditsUpdatedAt` | timestamp | Last credit change |
| `jobPostCreditsUpdatedBy` | string? | Admin UID when credits were granted |
| `jobsBlocked` | bool? | If `true`, customer cannot create jobs (enforced in rules + app) |

Admin grants credits from `mnd_web` Customers (amounts 1 / 5 / 10 / 20). Customers cannot self-increase credits; self-update may only decrement by 1 as part of job submit.

**Queries:** `user_role_provider` reads `role`; profile stream reads full doc; job post UI streams `jobPostCredits`.

**Rules:** Owner read/update (immutable `uid`/`role` on update; credit fields admin-grant or self decrement-only); admin read/update/delete; create only as customer with matching `uid` (no self-granted credits on create).

---

### 3.2 `customers` / `{uid}` / `saved_addresses` / `{addressId}`

**Purpose:** Customer delivery address book.

| Field | Type | Rules / validation |
|-------|------|---------------------|
| `label` | string | 1–48 chars |
| `line1` | string | 1–200 chars |
| `line2` | string | ≤200 chars |
| `city` | string | 1–80 chars |
| `phone` | string | 8–20 chars |
| `isDefault` | bool | Batch-updated when setting default |
| `createdAt` | timestamp | Set on add |

**Query:** `orderBy('createdAt', ascending: true)` — ensure index if scale grows (single-field may auto-index).

---

### 3.3 `vendors` / `{vendorId}`

**Purpose:** Stores (vendors) shown in customer home/search and used at order placement.

**Fields used by Flutter client:**

| Field | Type | Usage |
|-------|------|--------|
| `active` | bool | `== true` for listing; must be true in transaction to place order. Auto-synced from `openingHours` (Asia/Colombo) unless a manual override is active. |
| `openingHours` | map | Schedule from registration / profile: `defaultOpen` / `defaultClose` (`HH:MM`), `closedSunday` (bool), optional `note`. |
| `openOverrideUntil` | Timestamp? | When set and in the future, scheduler keeps current `active` until this instant (next open/close boundary after a manual toggle), then resumes auto hours. |
| `name` | string | Store name in search |
| `tag` | string? | **Shop type** label (e.g. Restaurant, Rice and curry) — shown on customer cards |
| `category` | string? | **Shop category** label (e.g. Food, Grocery) — broad bucket; not the same as `tag` |
| `rating` | number | Average of **visible** `store_ratings` (Cloud Function); shown on search cards |
| `ratingCount` | number | Count of visible ratings (Cloud Function) |
| `eta` | string | ETA label |
| `imageUrl` | string? | Hero / card image |
| `deliveryFee` | string or number | Display as fee string |
| `location` | GeoPoint? | Pickup coords for delivery fee / distance |
| `latitude` / `longitude` | number? | Alternative to `location` |
| `customFoodTypes` | string[]? | Shop-remembered food product types beyond presets (e.g. `Mutton`). Written by shop app when a product uses Type × Size options; shown as chips on later add-product forms. |

**Rules:** Any signed-in user read; write admin or vendor. Non-admin vendor updates cannot change `rating` / `ratingCount` (owned by Cloud Functions).

---

### 3.3.1 `shop_categories` / `{categoryId}`

**Purpose:** Broad groups for vendor registration and future customer filters (e.g. Food, Grocery).

| Field | Type | Notes |
|-------|------|--------|
| `label` | string | 1–80 chars |
| `order` | number | Sort ascending in admin + apps |
| `active` | bool | Hidden when false |

**Rules:** Public read; admin write (`mnd_customer/firestore.rules`).

---

### 3.3.2 `shop_types` / `{typeId}`

**Purpose:** Specific kinds under a **shop category** (e.g. Restaurant, Juice bar under Food).

| Field | Type | Notes |
|-------|------|--------|
| `label` | string | 1–80 chars |
| `categoryId` | string | Must reference a `shop_categories/{id}` document |
| `order` | number | Sort ascending within the category |
| `active` | bool | Hidden when false |

**Indexes:** Composite `categoryId` ASC + `order` ASC for vendor registration queries (`mnd_customer/firestore.indexes.json`).

**Rules:** Public read; admin write; creates/updates require valid `categoryId`.

**Migration (existing projects):** Older docs may lack `categoryId` until backfilled — rules require the field on new writes. After deploy:

1. In Firestore, create at least one `shop_categories` document (e.g. label `Food`, `order: 0`, `active: true`) and note its **document id**.
2. For each `shop_types` document, set `categoryId` to that id (or split by label as needed).
3. Re-save or delete unusable rows; then use **BRUM Admin → Shop types** to add new types.

---

### 3.3.3 `grocery_aisles` / `{aisleId}`

**Purpose:** Product aisle labels for grocery shops (e.g. Dairy, Snacks). Used by the shop add-product form and customer grocery hub chips. Distinct from `shop_types` (those are shop kinds like Mini mart).

| Field | Type | Notes |
|-------|------|--------|
| `label` | string | 1–80 chars; stored on products as `productCategory` when vendor picks an aisle |
| `order` | number | Sort ascending in admin + apps |
| `active` | bool | Hidden when false |

**Rules:** Public read; admin write (`mnd_customer/firestore.rules`).

**Admin:** BRUM Admin → Shop types view → **Grocery aisles** panel (add / edit / active / delete; seed defaults when empty).

**Defaults (seed):** Fresh Produce, Dairy, Bakery, Beverages, Snacks, Household, Personal Care, Other.

---

### 3.4 `products` / `{productId}`

**Purpose:** Catalog items; global collection filtered by `storeId` / `active`.

**Fields referenced in code:**

| Field | Type | Usage |
|-------|------|--------|
| `active` | bool | Search stream `where('active', isEqualTo: true)` |
| `storeId` | string | Link to vendor; availability stream per store |
| `name` | string | Display / search |
| `price` | number or string | LKR display / parsing |
| `imageUrl` | string? | |
| `lookupKey` | string? | Stable key for cart + availability map; fallback `productId` or doc id or slug from `name` |
| `productId` | string? | Alternate lookup |
| `storeName` | string? | Fallback `vendorName` |
| `vendorName` | string? | Fallback store label |
| `description` | string? | Shop product details |
| `stockQty` | number? | On-hand units when `manageStock` is true |
| `manageStock` | bool? | When `true`, customer treats `stockQty ≤ 0` as unavailable; missing/`false` = stock not tracked (always available if active) |
| `eta` | string? | Product-level ready / prep time label |
| `sizeOptions` | array? | `{ name, priceLkr }` absolute LKR variants (food sizes, grocery packs, or Type × Size combos) |
| `productCategory` | string? | Grocery aisle label (e.g. Dairy, Snacks); used by customer grocery chips when set |
| `isAvailable` | bool? | Availability precedence |
| `inStock` | bool? | Second precedence |
| `active` | bool? | Third precedence for availability |

**Type × Size combos (food):** Shop form can optionally add a second dimension (Chicken / Beef / Egg / custom types) on top of Size, Portion, or Half/Full. Each sold combo is stored as one `sizeOptions` row with name `{Type} · {Size}` (middle dot), e.g. `Chicken · Full`, `Beef · Half`, each with its own absolute `priceLkr`. Customer product sheet detects this pattern and shows **Choose type** then **Choose size**; cart/order still send a single `selectedSize` equal to the full combo label. Grocery pack pricing is unchanged (no type dimension).

**Grocery vs food (shop app):** Vendors with `category`/`tag` matching grocery heuristics get aisle + pack presets in the product form; food shops keep size/portion/half (plus optional type matrix). Grocery add-product includes optional **Manage stock**; customer availability only enforces `stockQty` when `manageStock` is true. Customer grocery hub chips and shop aisle dropdown read `grocery_aisles` (fallback to hardcoded labels when empty). Prefers `productCategory` over name keywords when present.

**Note:** Store detail tabs still use **local demo product lists**; Firestore is used for **availability overlay** (`storeProductAvailabilityProvider`) and global search — full Firestore-driven product grids may come later.

**Rules:** Any signed-in user read; write admin or vendor.

---

### 3.5 `banners` / `{bannerId}`

**Purpose:** Marketing strips on customer home.

| Field | Type |
|-------|------|
| `active` | bool |
| `title` | string |
| `subtitle` | string |
| `startColor` | int (ARGB) or hex `string` |
| `endColor` | int or hex `string` |
| `iconKey` | string |
| `order` | number | Sort ascending in app |
| `badge` | string? | Small pill on the hero slide |
| `ctaLabel` | string? | Button label; no button when empty |
| `targetRoute` | string? | `food`/`grocery`/`rides`/`jobs`/`shops`/`rider_register`/`rider_app`, a `/customer/...` path, or an `https://` link (opens in browser) |
| `textColor`, `ctaColor` | int (ARGB)? | Text / button colours (defaults: white / brand) |
| `overlay` | number? | Image darkening 0–0.8 (default 0.45) |
| `align` | string? | `left` / `center` / `right` |
| `hideText` | bool? | Image-only banner |
| `targetStoreId` | string? | Opens that shop (overrides `targetRoute`) |
| `imageUrl` | string? | Background image (Storage `banners/{id}.ext`) |
| `endsAt` | timestamp? | Hidden after this time |
| `button` | map? | Overlay button placed on the banner; absent/null = no overlay (old banners unchanged). Shape below |

**`button` map** (rules reject missing or extra keys at every level):

| Key | Type | Rule |
|-----|------|------|
| `enabled` | bool | `false` keeps config but hides the button |
| `text` | string | 1–40 chars |
| `action` | map `{type, value}` | `type` `route` → `value` starts with `/` (in-app, e.g. `/customer/food`); `type` `url` → `value` starts with `https://` |
| `position` | string | `topLeft` `topCenter` `topRight` `centerLeft` `center` `centerRight` `bottomLeft` `bottomCenter` `bottomRight` |
| `offset` | map `{x, y}` | numbers, px, each −200…200 |
| `style` | map `{bg, fg, radius, size, variant}` | `bg`/`fg` `#RRGGBB`; `radius` 0–32; `size` `s`/`m`/`l` (height 32/40/48); `variant` `filled`/`outline` |

**Customer app:** these are the only top-of-home hero slides besides live `offers` (no hard-coded slides). Managed from dashboard → Banners.

**Rules:** Public read; admin write; `button` shape validated (`validBannerButton`).

---

### 3.5b `offers` / `{offerId}`

**Purpose:** Standalone shop offers (not product discounts). Vendor creates → admin approves → customer home banner + store page. Expired offers stay for sale history.

| Field | Type | Notes |
|-------|------|--------|
| `storeId`, `storeName` | string | Vendor owner (`storeId` usually Auth UID) |
| `title` | string | Offer name |
| `description` | string? | Optional |
| `imageUrl` | string | Promo image (`vendor_offers/{storeId}/…`) |
| `priceLkr` | int | Sell price |
| `endsAt` | timestamp | Required end time |
| `status` | string | `pending` \| `approved` \| `rejected` |
| `rejectionReason` | string? | Admin note |
| `approvedAt` | timestamp? | |
| `approvedBy` | string? | Admin uid |
| `order` | number | Banner sort |
| `createdBy` | string | Vendor uid |
| `createdAt`, `updatedAt` | timestamp | |

**Live for customers:** `status == approved` AND `endsAt > now` (client filter). Docs are not deleted on expiry.

**Rules:** Approved readable by anyone; vendor reads own store; vendor create forces `pending`; vendor update cannot set `approved`; admin full write.

---

### 3.5c `coupons` / `{code}`

**Purpose:** Checkout discount codes. Doc id is the code itself (uppercased). Two origins: platform-wide (admin-created, no `storeId`) and vendor-submitted (`storeId` set, admin-approved) — a vendor-submitted coupon only ever discounts an order placed at that one store, and its discount comes out of the shop's own `productCashLkr` cut, same as any other coupon.

| Field | Type | Notes |
|-------|------|--------|
| `discountType` | string | `flat` \| `percent` |
| `value` | int | Flat LKR or percent (1-70 for vendor-submitted) |
| `active` | bool | Owner's on/off switch |
| `minSubtotalLkr` | int? | Optional minimum cart subtotal |
| `maxDiscountLkr` | int? | Optional cap for `percent` |
| `expiresAt` | timestamp | Required for vendor-submitted; ≤1 year out |
| `maxUses` | int? | Global redemption cap (tracked via `usage_shards`, not this field) |
| `perCustomerLimit` | int? | Per-customer cap (tracked via `customer_usage`) |
| `storeId` | string? | Set only for a vendor-submitted coupon; absent = platform-wide |
| `status` | string? | `pending` \| `approved` \| `rejected` — vendor-submitted only; absent (admin-created) == usable |
| `createdBy` | string? | `admin` \| `vendor` |
| `createdAt`, `updatedAt` | timestamp | |

Subcollections `usage_shards/{shardId}` and `customer_usage/{uid}` are Cloud-Function-only counters (see 3.7's sibling pattern) — never client-writable, not even by admin.

**Create (vendor):** `requestVendorCoupon` callable only (functions/src/coupons.ts) — validates code format/length, discount bounds, expiry window, and that the shop is `approved`; writes `status: 'pending'`. A vendor cannot create a coupon doc directly.

**Approve/reject (admin):** Direct Firestore update on `status` from the mnd_web Coupons page (same pattern as `offers`).

**Eligibility:** `couponUsableForVendor(coupon, vendorId)` — `status` must not be `pending`/`rejected`, and if `storeId` is set it must match the order's vendor. Checked in `validateCoupon` (customer app passes the cart's `storeId`), `onOrderCreatedValidateCoupon`, and `placeOrder.ts`'s coupon loader — all three, so a store-scoped coupon can never discount another vendor's order regardless of entry point.

**Rules:** Never customer-readable. Admin full read/write. A vendor may read their own (`storeId` match) coupon docs and update only the `active` field on them; everything else (including `status`) is admin-only.

---

### 3.6 `riders` / `{riderId}`

**Purpose:** Operational rider profile + **live location** for tracking UI.

**Location fields (read by `RiderLiveLocation.fromMap`):**

| Field | Type |
|-------|------|
| `currentLocation` or `location` | GeoPoint |
| or `latitude` / `longitude` | number |
| `heading` | number? (degrees) |
| `locationUpdatedAt` or `updatedAt` | timestamp |

**App expectation:** Order detail may reference `riderId` or `assignedRiderId` (both read paths exist).

**Rating fields (read by `mnd_rider` profile):**

| Field | Type | Notes |
|-------|------|--------|
| `rating` | number | Average of **visible** `rider_ratings` (Cloud Function); shown on rider profile |
| `ratingCount` | number | Count of visible ratings (Cloud Function) |

**Preference fields:**

| Field | Type | Notes |
|-------|------|--------|
| `acceptsPassengerRides` | bool | Rider self-toggle in Settings. Missing/absent treated as `true` (opt-out, not opt-in). Gates only *new* ride offers — an already-accepted trip stays visible/completable regardless. |
| `locale` | string, optional | Rider app UI language: `'en'`, `'si'` or `'ta'` only (rules deny null, `''` and anything else). Missing = `'en'`. Rider writes own doc only (`locale` + optional `updatedAt`). No backfill, no index. |

**Compliance document fields:**

| Field | Type | Notes |
|-------|------|--------|
| `licensePhotoUrl` / `licenseExpiresAt` | string / timestamp (date-only) | Driving license |
| `insurancePhotoUrl` / `insuranceExpiresAt` | string / timestamp (date-only) | Insurance |
| `revenueLicensePhotoUrl` / `revenueLicenseExpiresAt` | string / timestamp (date-only) | Revenue license |
| `licenseReminderDaysSent` / `insuranceReminderDaysSent` / `revenueLicenseReminderDaysSent` | number\|null | Last reminder bucket (14/7/1) sent per doc — Cloud Function only |
| `complianceExpiredFields` | array of `'license'`\|`'insurance'`\|`'revenueLicense'` | Set by the expiry sweep when it flips `status` to `pending`; server-only |

Rider self-write of `licensePhotoUrl`/`licenseExpiresAt`/`insurancePhotoUrl`/`insuranceExpiresAt`/`revenueLicensePhotoUrl`/`revenueLicenseExpiresAt`/`vehicleType`/`vehicleNumber` (via `riderComplianceKeys()`) forces `status → 'pending'` in the same write, re-flagging the rider for admin review.

**Document expiry sweep (Cloud Function `sweepRiderDocumentExpiry`, daily 8am Colombo):** Scans `riders` where `status in ['approved','active']`.

| `daysUntilExpiry` (Colombo calendar day) | Action |
|---|---|
| 14, 7, or 1 (bucketed; self-healing if a run is missed) | Push + inbox notification `documents_expiring`, marker field updated so the same bucket isn't resent |
| `< 0` (expired) | `status → 'pending'`, `online → false`, `complianceExpiredFields` set, push + inbox notification `documents_expired` — stops an already-online rider from continuing to take jobs on an expired document |

**Rules:** Any signed-in read; rider can create/update own `riders/{uid}` doc (self-update field allow-lists exclude `rating`/`ratingCount`/reminder markers/`complianceExpiredFields`/all `cash*` fields — Cloud Functions only); admin full control.

---

**Cash-in-hand fields (server-only — every rider self-update path is a `hasOnly()` allow-list that excludes them):**

| Field | Type | Notes |
|-------|------|--------|
| `cashInHandLkr` | int | Collected cash the rider has not handed over: cash ride fares + COD `amountDueFromCustomer` |
| `cashOwedToAdminLkr` | int | The slice of the above that must reach admin: shop product cash + service charge + ride/delivery commission |
| `cashOwedShopLkr` | int | Shop product cash inside `cashOwedToAdminLkr`; the rest is BRUM's (service charge + fees). Missing on riders last written before the split: `readCashCounters` rebuilds it from their unsettled `cash_ledger` entries on the next cash write |
| `cashPendingSettlementLkr` | int | Locked in a handover waiting for admin confirmation |
| `cashHoldActive` | bool | `true` once BRUM's part goes **above** `platform_config/fees.maxRiderBrumOwedLkr` or the shop part goes above `maxRiderShopOwedLkr` |
| `cashHoldSince` | timestamp\|null | Stamped when the hold starts, cleared when it lifts |
| `cashUpdatedAt` | timestamp | Last cash-counter write |
| `unpaidTripIds` | string[] | Finished rides still waiting for a payment confirmation. Added by `completeCashOrRideTrip` (only for `paymentLock` rides), removed by `onTripPaymentSettledFreeRider` once the ride is paid, refunded, reported unpaid, or edited by an admin. While not empty, `riderHasUnpaidRide()` rejects new ride and delivery claims |

While `cashHoldActive` is true, `riderCashHoldActive()` in `firestore.rules` rejects `validRiderClaimTrip()` and `validRiderClaimOrder()` — the rider can claim no new ride or delivery. It is deliberately **not** applied to the progress rules, so work already in flight stays finishable.

#### 3.6.1 `riders` / `{riderId}` / `cash_ledger` / `{entryId}`

One row per cash job. Written only by `onTripCompletedCreditRider` / `onOrderDeliveredCreditRider` and the settlement callables (Admin SDK). Deterministic ids — `ride_{tripId}`, `order_{orderId}` — make the writes idempotent.

| Field | Type | Notes |
|-------|------|--------|
| `type` | `'ride_cash'` \| `'order_cash'` | |
| `cashLkr` | int | Cash the rider took from the customer |
| `owedLkr` | int | Of that, what must reach admin (ride commission, or the order's `productCashLkr` + `serviceCharge` + delivery commission) |
| `breakdown` | map | `{productCashLkr, serviceChargeLkr, rideCommissionLkr}` — component split of `owedLkr`; `rideCommissionLkr` holds the BRUM fee for both ride and order entries (the job's `riderFeeChargedLkr`). Absent on entries written before this field existed, in which case `owedLkr` is inferred as 100% `productCashLkr` (order) or 100% `rideCommissionLkr` (ride) |
| `status` | `'open'` → `'pending_settlement'` → `'settled'` | Reject sends it back to `'open'` |
| `settlementId` | string? | Set while pending/settled |
| `tripId` / `orderId` | string? | Whichever applies |
| `title` / `subtitle` | string | Rider-facing labels |
| `createdAt` / `settledAt` | timestamp | |

#### 3.6.2 `riders` / `{riderId}` / `cash_settlements` / `{settlementId}`

A handover the rider asked admin to confirm (`riderRequestCashSettlement`), closed by `adminConfirmCashSettlement` / `adminRejectCashSettlement`. Confirming also advances the covered orders' `productCashStatus` to `remitted_to_admin`, which is why the per-order `riderMarkProductCashRemitted` path is deprecated.

| Field | Type | Notes |
|-------|------|--------|
| `riderId` | string | |
| `amountLkr` | int | Total owed to admin in this handover |
| `cashCoveredLkr` | int | Total collected cash the handover clears |
| `breakdown` | map | `{productCashLkr, serviceChargeLkr, rideCommissionLkr}` |
| `entryIds` / `orderIds` / `tripIds` | array\<string\> | Snapshot at request time, capped at 200 entries |
| `entryCount` | int | |
| `status` | `'requested'` \| `'confirmed'` \| `'rejected'` | |
| `method` | `'bank'` \| `'cash'` | |
| `reference` | string? | Deposit slip reference / note |
| `requestedAt/By`, `confirmedAt/By`, `rejectedAt/By`, `rejectReason` | | Audit trail |

**Rules:** both subcollections are read-only to the owning rider and admin; all writes go through Cloud Functions. A collection-group read on `cash_settlements` is allowed for admin (the mnd_web handover queue), mirroring `withdrawals`.

#### 3.6.3 `riders` / `{riderId}` — remaining subcollections used by `mnd_rider`

All of the below are written only by Cloud Functions (`riderEarnings.ts`) or read/created by the rider's own client through callables; none accept direct client writes.

| Subcollection | Purpose | Key fields |
|---|---|---|
| `wallet` / `summary` (single doc) | Withdrawable balance | `balanceLkr`, `pendingWithdrawalLkr`, `lifetimeEarnedLkr`, `lifetimeWithdrawnLkr`, `updatedAt` |
| `transactions` / `{id}` | Ledger of earnings + withdrawals | `type` (`delivery_earning`\|`ride_earning`\|`withdrawal`), `amountLkr`, `status`, `orderId`/`tripId`/`withdrawalId`, `title`, `subtitle`, `createdAt`. Deterministic ids (`earning_{orderId}`, `earning_trip_{tripId}`) make delivery/ride credits idempotent |
| `withdrawals` / `{id}` | Payout requests | `amountLkr`, `status` (`pending`\|`approved`\|`paid`\|`rejected`), `payoutMethod`, `payoutAccount`, `note?`, `processedAt/By`. Created via `requestRiderWithdrawal`, settled via `adminSettleRiderWithdrawal` |
| `earnings_aggregates` / `{periodKey}` | Daily/weekly/monthly totals, e.g. `daily_2026-05-17`, `weekly_2026-W20`, `monthly_2026-05` (Asia/Colombo wall-clock) | `periodType`, `totalLkr` (commission-adjusted net, deliveries + rides combined), `tripCount`, `updatedAt`. Incremented transactionally alongside each `transactions` write; this is the source of truth the rider app's Earnings screen reads for period totals |
| `notifications` / `{id}` | Rider inbox feed (distinct from the top-level `notifications` collection in §3.8, which `mnd_rider` does not use) | `type` (e.g. `documents_expiring`, `documents_expired`, `withdrawal_settled`, `cash_hold_started`), `title`, `body`, `amountLkr?`, `read`, `createdAt` |

---

### 3.7 `orders` / `{orderId}`

**Purpose:** Customer orders; COD placement from app or vendor phone/manual create; lifecycle + cancellation fields.

**On create (customer COD, via `placeCashOnDeliveryOrder`):**

| Field | Type |
|-------|------|
| `customerId` | string (Auth UID) |
| `vendorId` | string — **store id**; same value as `vendors/{id}` document id (see below). |
| `vendorStoreId` | string (optional duplicate) — app writes **same value as `vendorId`** so order docs align with the `vendorStoreId` field name used on `vendors` / profile docs. Rules accept either field when resolving store access. |
| `storeName` | string |
| `trackingNumber` | string — human-readable ref, e.g. `BRUM2509150142`: `BRUM` + `YYMMDD` (Colombo wall-clock) + 4-digit sequence. Reserved via a sharded daily counter (`functions/src/trackingNumber.ts`, `reserveTrackingNumber`) so concurrent orders don't serialize on one hot document; each shard owns a slice of the 0000-9999 range for the day. Shared logic also backs `trips.tripNumber`, under separate `order_sequence_*` / `trip_sequence_*` counter docs in `system/`. |
| `status` | `'placed'` |
| `paymentMethod` | `'cashOnDelivery'` |
| `items` | list of maps (see below) |
| `subtotal`, `discount`, `deliveryFee`, `serviceCharge`, `total` | int (LKR) |
| `productCashLkr` | int — `subtotal − discount`. Fee/discount/products are all final at placement for this fixed-fee flow (unlike `placeVendorManualOrder`'s actual-trip orders), so this is set here rather than on delivery — the rider's own status update (`updateOrderStatus` in the rider app) just flips `status` with no recalculation, and `completeDeliveryOrder` never runs for these orders. |
| `productCashStatus` | `'owed'` — read by `onOrderDeliveredCreditRider` when the rider marks the order delivered, and by `adminConfirmCashSettlement`'s remittance tracking. |
| `deliveryAddress` | map: `line1`, `line2`, `city`, `phone` |
| `deliveryNote`, `specialInstructions` | string |
| `createdAt` | timestamp |
| `dropoffLatitude`, `dropoffLongitude` | number? |
| `couponCode` | string? |
| `serverPlaced` | bool — `true` when created by Cloud Function |
| `fulfillmentMode` | `'delivery'` \| `'selfPickup'` |

**On create (customer, paying online via `createPayHereCheckoutForOrder`):** same fields as above (`status: 'draft_payment'`, `paymentMethod: 'payhere'`, `paymentStatus: 'pending'` until `markOrderPaidAndPlace` flips both to `'placed'`/`'paid'`), plus:

| Field | Type |
|-------|------|
| `ipgFeeLkr` | int — payment-gateway processing fee (`platform_config/fees.ipgFeePercent`, default 3.3%) computed on `subtotal − discount + deliveryFee + serviceCharge` and folded into `total`. Never present on Cash on Delivery orders. |

**On create (vendor phone / manual, via `placeVendorManualOrder`):**

Same pricing fields as customer COD, plus:

| Field | Type | Notes |
|-------|------|--------|
| `status` | `'confirmed'` | Vendor already took the order (skips Accept) |
| `orderSource` | `'vendor_manual'` | Distinguishes from customer-app orders |
| `createdByVendorUid` | string | Auth UID of the shop user who created it |
| `customerName` | string | Required for guests; filled from profile when linked |
| `customerPhoneE164` | string | Normalized phone |
| `isGuestCustomer` | bool | `true` when no Auth user for that phone |
| `customerId` | string | Auth UID when linked, else `guest_<nationalDigits>` |
| `fulfillmentMode` | `'delivery'` | v1 delivery-only; Mark ready opens rider pool |
| `productsPaid` | bool | Customer already paid shop for products; rider collects delivery only when true |
| `deliveryFeeMode` | `'actual_trip'` | Fee finalized from rider path KM via `completeDeliveryOrder` |
| `deliveryFee` | int | `0` until deliver; then fee from traveled km |
| `total` | int | `productsPaid ? 0 : subtotal` until deliver; then subtotal−discount+deliveryFee |
| `dropoffLatitude`, `dropoffLongitude` | number? | Optional map pin |
| `traveledKm` | number? | Set on complete (1 decimal) |
| `amountDueFromCustomer` | int? | Set on complete: delivery only if `productsPaid`, else products+delivery |
| `productCashLkr` | int | Product cash rider holds when not paid (`subtotal − discount`); `0` if paid |
| `productCashStatus` | `'none'` \| `'owed'` \| `'remittance_requested'` \| `'remitted_to_admin'` \| `'settled_to_shop'` | Admin settlement ledger. `owed → remitted_to_admin` now normally happens via `adminConfirmCashSettlement` (see 3.6.2); the per-order `remittance_requested` step is the deprecated `riderMarkProductCashRemitted` path. |
| `productCashRiderId` | string? | Rider who owes product cash |
| `productCashRemittedAt` / `productCashSettledAt` | timestamp? | Admin transition times |
| `productCashRemittedBy` / `productCashSettledBy` | string? | Admin UID |

Lookup helper: callable `lookupVendorOrderCustomer` (vendor auth) returns found/guest + optional saved address hints.

Completion helper: callable `completeDeliveryOrder` (assigned rider) takes `orderId` + `traveledKm`, writes fee/total/`amountDueFromCustomer` / product-cash ledger, sets `status: delivered`.

**Rider earnings and commission (`onOrderDeliveredCreditRider`, fires on `status: delivered`):** the rider earns `deliveryFee − commission`, where commission comes from the order's locked `riderFee` (see 'Rider fee' under `platform_config/fees`; capped at the delivery fee, 0 on a plan). Where that money sits depends on who collected it — same split as passenger rides (see 5.2): online-paid orders credit the net to `wallet/summary.balanceLkr`; COD orders credit nothing and instead write an `order_{orderId}` `cash_ledger` entry with `cashLkr` = `amountDueFromCustomer` and `owedLkr` = `productCashLkr` + `serviceCharge` + commission.

Product cash admin helpers: `adminMarkProductCashRemitted` (`owed` → `remitted_to_admin`), `adminMarkProductCashSettledToShop` (`remitted_to_admin` → `settled_to_shop`).

**Order line item map (`_cartItemToMap`):**

| Field | Type |
|-------|------|
| `productKey`, `productName`, `storeId`, `storeName`, `imageUrl`, `selectedSize` | string |
| `quantity` | int |
| `basePrice`, `sizePriceDelta`, `unitPrice`, `lineTotal` | int |
| `extras` | list of `{ name, priceDelta }` |

**Customer cancellation updates (`CustomerOrdersRepository`):**

| Field | Type |
|-------|------|
| `status` | `'cancelled'` |
| `cancellationReason` | string (preset id, e.g. `changed_mind`) |
| `cancellationReasonDetail` | string? (when reason is `other`) |
| `cancelledAt` | timestamp |
| `cancelledBy` | `'customer'` |

**Vendor accept reminders (Cloud Function `sweepStalePlacedOrders`, every 1 min):** Customer `placed` orders (not `vendor_manual`) that the shop has not confirmed.

| Elapsed | Action |
|---------|--------|
| +2 min | Vendor inbox + FCM `order_reminder` (stage 1) |
| +5 min | Final vendor reminder (stage 2) |
| +7 min | Auto-cancel + admin escalate |

| Field | Type |
|-------|------|
| `vendorAcceptReminderStage` | int — `0` / missing, `1`, or `2` |
| `status` | `'cancelled'` on timeout |
| `cancelledBy` | `'system'` |
| `cancellationReason` | `'vendor_no_response'` |
| `cancelledAt` | timestamp |
| `adminEscalated` | bool |
| `adminEscalatedAt` | timestamp |
| `adminEscalationReason` | `'vendor_no_response'` |

Auto-refund on that same timeout, when the order was paid via PayHere (`paymentStatus == 'paid' && paymentProvider == 'payhere'`, skipped for COD — nothing was charged):

| Field | Type |
|-------|------|
| `paymentStatus` | `'refunded'` on success |
| `refundedAt` | timestamp |
| `refundReason` | `'vendor_no_response'` |
| `refundReference` | string — PayHere refund id |
| `refundFailed` | bool — set instead of the above if the PayHere refund call failed; needs manual admin refund |
| `refundFailedAt` | timestamp |
| `refundError` | string |

**Customer-initiated cancellation and refunds** (`cancelOrderByCustomer` / `requestOrderRefund` callables, `functions/src/orderRefunds.ts` — region `asia-south1`): the client never writes these fields directly, only the callables (Admin SDK) do.

`cancelOrderByCustomer({orderId, reasonId, otherDetail?})` — customer cancels their own `placed`/`confirmed`, unassigned order. Sets the same `status`/`cancellationReason`/`cancelledAt`/`cancelledBy: 'customer'` fields as before, and — new — refunds automatically when paid via PayHere, same eligibility check as the vendor-no-response sweep above.

`requestOrderRefund({orderId, reason?})` — customer asks for money back on an order they can no longer cancel (already `cancelled`, `delivered`, etc). A `cancelled` + paid-online order refunds immediately; anything else is queued for admin review (`refundRequestStatus: 'pending_review'`) since it needs a person to judge (delivered-with-an-issue, COD, etc).

| Field | Type |
|-------|------|
| `refundRequestStatus` | `'processing'` (refund call in flight) → `'completed'`, or `'pending_review'` (needs admin) |
| `refundRequestedAt` | timestamp |
| `refundRequestedBy` | `'customer'` |
| `refundRequestReason` | string? — customer's free-text reason, `requestOrderRefund` only |
| `paymentStatus` | `'refunded'` on success |
| `refundedAt` / `refundReason` (`'customer_cancelled'` \| `'customer_requested'`) / `refundReference` / `refundedBy: 'customer'` | set on success, mirroring the vendor-no-response fields above |
| `refundFailed` / `refundFailedAt` / `refundError` | set instead if the PayHere refund call failed — falls back to `refundRequestStatus: 'pending_review'` so admin can retry |

**Admin review of a queued refund request** (mnd_web "Refund requests" tab; `adminApproveOrderRefund` / `adminMarkOrderRefundedManually` / `adminDismissOrderRefundRequest` callables, `functions/src/orderRefunds.ts`): all three only act on an order currently at `refundRequestStatus: 'pending_review'`.

`adminApproveOrderRefund({orderId})` — same PayHere refund path as the customer flows above, just admin-triggered; fails with `failed-precondition` if the order isn't eligible for an automatic gateway refund (not paid via PayHere, or missing `paymentTransactionId`) — use the manual action below for those.

`adminMarkOrderRefundedManually({orderId, note?})` — admin refunded the customer outside PayHere (COD, or a gateway refund that kept failing). Records the action without calling the gateway.

`adminDismissOrderRefundRequest({orderId, reason})` — admin decided no refund is owed; takes the order off the queue without moving money.

| Field | Type |
|-------|------|
| `refundReason` | adds `'admin_approved'` (gateway, via `adminApproveOrderRefund`) / `'admin_manual'` (via `adminMarkOrderRefundedManually`) |
| `refundedBy` | adds `'admin'` |
| `refundedByUid` | string — set by `adminMarkOrderRefundedManually` only |
| `refundManualNote` | string? — admin's note, `adminMarkOrderRefundedManually` only |
| `refundRequestStatus` | adds `'dismissed'` (via `adminDismissOrderRefundRequest`) |
| `refundDismissedAt` / `refundDismissedReason` / `refundDismissedBy` | set by `adminDismissOrderRefundRequest` |

**Other fields (read by detail UI, may be set by ops/admin):**

| Field | Type |
|-------|------|
| `riderId` or `assignedRiderId` | string? |
| `openForRiders` | bool — `true` when vendor marks `ready`; `false` on rider accept/cancel |
| `riderAcceptedAt` | timestamp — set when rider claims job (`mnd_rider`) |
| `pickupLatitude`, `pickupLongitude` | number? — optional snapshot from vendor at claim |
| `storeRated` | bool — `true` after customer submits a shop rating |
| `storeRatingStars` | int? — 1–5 stars denormalized for order UI |
| `riderRated` | bool — `true` after customer submits a rider rating |
| `riderRatingStars` | int? — 1–5 stars denormalized for order UI |

**Rider self-accept (`mnd_rider`):** Query `openForRiders == true` && `status == 'ready'`. Claim transaction sets `assignedRiderId`, `riderId`, `openForRiders: false`, `status: 'out_for_delivery'`, `riderAcceptedAt`.

**Status values referenced in UI/policy:** `placed`, `confirmed`, `preparing`, `ready`, `out_for_delivery`, `on_the_way`, `delivered`, `cancelled` (not all enforced in rules — align with backend).

**Queries:** `where('customerId', isEqualTo: uid).orderBy('createdAt', descending: true)` — composite index defined.

**Rules:** Customer read/update own; admin/rider/vendor broader read/update (see `firestore.rules`). Create validated with `validOrderCreate` / admin variant.

---

### 3.7.1 `store_ratings` / `{orderId}`

**Purpose:** Customer → shop ratings after delivery. Document id equals the order id (one rating per order).

| Field | Type | Notes |
|-------|------|--------|
| `orderId` | string | Same as document id |
| `customerId` | string | Auth UID of rater |
| `vendorId` | string | Shop id |
| `storeName` | string | Denormalized for admin list |
| `stars` | int | 1–5 |
| `comment` | string | Optional, ≤500 chars |
| `status` | string | `visible` \| `hidden` (admin moderation) |
| `createdAt` / `updatedAt` | timestamp | |

**Create (customer):** Order must be `delivered`, owned by the customer, and not already rated (`storeRated != true`). Same transaction sets `orders.storeRated` / `storeRatingStars`.

**Aggregation:** Cloud Functions `onStoreRatingCreated` / `Updated` / `Deleted` recompute `vendors.rating` (1 decimal) and `vendors.ratingCount` from visible ratings.

**Admin:** `mnd_web` Rating Management — hide/unhide (`status`) or delete.

**Rules:** Customer create with validation; signed-in read of visible (or own); admin update status / delete.

---

### 3.7.2 `rider_ratings` / `{orderId}`

**Purpose:** Customer → rider ratings after delivery. Document id equals the order id (one rating per order). Delivery orders only (not `trips`).

| Field | Type | Notes |
|-------|------|--------|
| `orderId` | string | Same as document id |
| `customerId` | string | Auth UID of rater |
| `riderId` | string | Assigned rider's Auth UID (from order's `riderId`/`assignedRiderId`) |
| `stars` | int | 1–5 |
| `comment` | string | Optional, ≤500 chars |
| `status` | string | `visible` \| `hidden` (admin moderation) |
| `createdAt` / `updatedAt` | timestamp | |

**Create (customer):** Order must be `delivered`/`completed`, owned by the customer, have a rider assigned, and not already rated (`riderRated != true`). Same transaction sets `orders.riderRated` / `riderRatingStars`.

**Aggregation:** Cloud Functions `onRiderRatingCreated` / `Updated` / `Deleted` recompute `riders.rating` (1 decimal) and `riders.ratingCount` from visible ratings.

**Rules:** Customer create with validation; signed-in read of visible (or own); admin update status / delete.

---

### 3.8 `notifications` / `{notificationId}`

**Purpose:** Per-user notification feed (rules assume `userId` on document).

**Rules:** User read only if `resource.data.userId == request.auth.uid`; admin manages writes.

**Client:** No Flutter repository usage found in current tree — **reserved for future or server-driven feed**.

---

### 3.8.1 `admin_alerts` / `{alertId}`

**Purpose:** Durable ops record when a shop does not confirm a `placed` order in time. Written by `sweepStalePlacedOrders` (Admin SDK). Document id equals the order id.

| Field | Type |
|-------|------|
| `type` | `'vendor_no_response'` |
| `orderId` | string |
| `vendorId` | string |
| `storeName` | string |
| `trackingNumber` | string |
| `customerId` | string |
| `createdAt` | timestamp |
| `read` | bool |

**Ride not paid** (`ride_not_paid_{tripId}`, written by `reportRideUnpaid` when a rider taps "Customer didn't pay"):

| Field | Type |
|-------|------|
| `type` | `'ride_not_paid'` |
| `tripId` / `tripNumber` / `customerId` / `customerPhone` / `riderId` | string |
| `fareLkr` | int |
| `status` | `'open'` \| `'handled'` (admin) \| `'paid'` (the ride was paid later) |
| `handledBy` / `handledAt` | string / timestamp? |
| `createdAt` / `read` | timestamp / bool |

**Rules:** Admin read/update/delete; create is Cloud Functions only.

---

### 3.9 `device_tokens` / `{tokenId}`

**Purpose:** FCM device registration keyed for targeted push.

**Rules:** Owner read/write with `userId` matching Auth.

**Client:** No writes located in `mnd_customer`. `mnd_rider` writes here on every sign-in and token refresh (`FirebaseMessagingService.syncDeviceToken`, doc id = the token with `/` replaced by `_`; fields: `userId`, `token`, `platform`, `app: 'mnd_rider'`, `role: 'rider'`, `updatedAt`), and deletes the doc on sign-out (`clearDeviceToken`).

---

### 3.10 `admins` (constant only)

`FirebaseCollections` defines `admins` for possible future use — **not referenced** by the scanned Dart sources in-repo.

---

### 3.11 `rate_limits` / `{uid}`

Server-only (rules deny all client access). Written by callables that rate-limit per user.

| Field | Type | Notes |
|-------|------|-------|
| `nearbyRiders` | map `{windowStartMs: number, count: number}` | `getNearbyRiders`: 12 calls per 60 s fixed window (`nearbyRidersLogic.ts`) |

### `rider_locations` / `{riderId}` — nearby-drivers fields (Phase 1, rider 1.0.13)

| Field | Type | Notes |
|-------|------|-------|
| `online` | bool | Presence flag (`RiderPresenceRepository`) |
| `vehicleType` | `'bike'`\|`'wheel'`\|`'car'` | Ride category |
| `geohash` | string? | geofire-common, precision 9, written with every GPS publish from 1.0.13. Rules: `[0-9b-hjkmnp-z]{1,12}`; optional so older rider builds keep writing |
| `locationUpdatedAt` | timestamp | Last real GPS fix only (never the heartbeat). Must be `request.time` when written by the rider |
| `heartbeatAt` | timestamp? | 30 s online heartbeat from 1.0.13 (app alive, no GPS). Must be `request.time`; optional for older builds |

Rider writes only its own doc (approved riders). Index `vehicleType` ASC, `online` ASC, `geohash` ASC serves the 5 km geohash-range query (`nearbyDrivers`). Stale (>90 s) rows are dropped server-side. Signed-in clients can still read `online == true` docs (live tracking + searching map in shipped apps); tightening that waits for a customer release that stops reading them directly.

**Callable `getNearbyRiders`** (`functions/src/nearbyRiders.ts`) reads `rider_locations` (`online == true`, latitude band, optional `vehicleType`, fresh `locationUpdatedAt`) and returns only `{vehicleType, lat, lng}` per rider within 3 km of the pickup, with positions moved 100–200 m (direction fixed per rider per 10 min) and rounded to 4 decimals. No rider ids or names.

## 4. Firestore composite indexes (`firestore.indexes.json`)

| Collection | Fields | Likely query |
|------------|--------|--------------|
| `banners` | `active` ASC, `order` ASC | Active banners sorted |
| `vendors` | `active` ASC, `name` ASC | Optional / future sort |
| `products` | `active` ASC, `name` ASC | Optional / future sort |
| `rider_locations` | `online` ASC, `latitude` ASC | `getNearbyRiders` (all vehicle types) |
| `rider_locations` | `vehicleType` ASC, `online` ASC, `geohash` ASC | `nearbyDrivers` 5 km geohash bounds |
| `orders` | `customerId` ASC, `createdAt` DESC | My orders |
| `orders` | `status` ASC, `createdAt` DESC | Ops dashboards; `sweepStalePlacedOrders` (placed + createdAt) |
| `orders` | `vendorId` ASC, `createdAt` DESC | Vendor shop app order board (`mnd_shop`) |
| `orders` | `assignedRiderId` ASC, `createdAt` DESC | Rider assigned jobs (`mnd_rider`) |
| `orders` | `openForRiders` ASC, `status` ASC, `createdAt` DESC | Open jobs pool (`mnd_rider`) |
| `orders` | `riderId` ASC, `status` ASC, `createdAt` DESC | Rider earnings/history (`mnd_rider`) |
| `store_ratings` | `vendorId` ASC, `createdAt` DESC | Ratings by shop |
| `store_ratings` | `status` ASC, `createdAt` DESC | Admin filter |
| `store_ratings` | `vendorId` ASC, `status` ASC | CF aggregation query |
| `store_ratings` | `vendorId` ASC, `status` ASC, `createdAt` DESC | Vendor reviews list (`mnd_shop`) — visible-only, newest first |
| `rider_ratings` | `riderId` ASC, `createdAt` DESC | Ratings by rider |
| `rider_ratings` | `status` ASC, `createdAt` DESC | Admin filter |
| `rider_ratings` | `riderId` ASC, `status` ASC | CF aggregation query |
| `cash_ledger` | `status` ASC, `createdAt` ASC | Rider's outstanding cash + settlement snapshot |
| `cash_settlements` (collection group) | `status` ASC, `requestedAt` DESC | Admin handover queue (mnd_web) |

**Vendor onboarding (required for `mnd_shop` order reads/updates):** In Firestore `customers/{vendorAuthUid}`, set `role` to `vendor` and add string field `vendorStoreId` equal to the same id used in `vendors/{id}` and in customer orders as `vendorId`. The shop app can write this field via **Sync store ID to profile** after you set the store id under Products.

---

## 5. Security model (summary)

- **Role** is resolved from `customers/{request.auth.uid}` for admin/customer/vendor checks; rider privileges are based on existence of `riders/{request.auth.uid}`.
- **Customers** can create orders only with strict field checks (COD, own `customerId`, etc.).
- **Vendor order access:** Vendors may read/update `orders` only when `customers/{uid}.vendorStoreId` is set and equals the order’s `vendorId` (see `vendorMayAccessThisOrder` in `firestore.rules`).
- **Rider location:** Riders may create/update their own document `riders/{request.auth.uid}` for live tracking (GPS / online flags); admin retains full control.
- **Vendors / products / banners / offers / riders** writes are privileged (admin ± vendor where noted).
- **Saved addresses** have field-size validation in rules.
- **Gap to watch:** `orders` `allow update` for customers is broad in rules text — app only sends cancellation fields; **tighten rules** to allowed field paths for customer role when hardening.

---

## 5.1 Jobs module collections (`mnd_customer`)

| Collection | Purpose |
|------------|---------|
| `jobs` | Employment listings (`status`: `pending`, `active`, `rejected`, `expired`) |
| `job_applications` | Quick apply submissions (`applicantId`, `jobId`, `cvUrl`, …) |
| `saved_jobs` | User bookmarks (`userId`, `jobId`, `savedAt`) |
| `job_reports` | Safety reports (`reporterId`, `jobId`, `reason`) |

Public browse: active `jobs` only. New posts require admin approval (`pending` → `active`).

Customer job create also requires `customers/{uid}.jobPostCredits > 0` and `jobsBlocked != true`. Submit decrements one credit in the same Firestore transaction. Admin-created jobs skip the credit check.

---

## 5.2 Passenger rides (`trips` / `ride_fare_quotes` / `ride_fare_config`)

### `platform_config` / `fees`

Admin-editable knobs from the **Fees & commissions** page in `mnd_web`. Read server-side by `loadPlatformFeeConfig()` (functions/src/platformConfig.ts); every field falls back to a code default when missing, out of range, or unreadable, so checkout never breaks on a config problem. Signed-in read, admin write.

| Field | Type | Default | Used by |
|-------|------|---------|---------|
| `serviceChargePercent` | number 0–100 | 5 | Order service charge at checkout |
| `minDeliveryFeeLkr` | int | 120 | Delivery-fee curve (first 1.5 km) |
| `pricePerKmLkr` | int | 42 | Delivery-fee curve (after 1.5 km) |
| `shopMonthlyCommissionPercent` | number 0–100 | 1 | Monthly shop invoices (admin-generated) |
| `rideCommissionType` | `fixed` \| `percent` | `fixed` | How riders without a plan are charged per passenger ride |
| `rideCommissionLkr` | int | 0 | Fixed fee per completed passenger ride |
| `rideCommissionPercent` | number 0–100 | – | Percent of the fare; used when the type is `percent`. Missing or invalid falls back to the fixed fee |
| `orderRiderCommissionType` | `fixed` \| `percent` | `fixed` | Same choice for food deliveries |
| `orderRiderCommissionLkr` | int | 0 | Fixed fee out of the delivery fee per delivered food order |
| `orderRiderCommissionPercent` | number 0–100 | – | Percent of `deliveryFee` |
| `maxRiderBrumOwedLkr` | int | 7000 | BRUM fees + service charge a rider may owe before new jobs stop being claimable; 0 = no limit. Falls back to the legacy single limit `maxRiderCashOwedLkr`, then `maxRiderCashInHandLkr` |
| `maxRiderShopOwedLkr` | int | 7000 | Same for shop product cash from COD orders |
| `ipgFeePercent` | number 0–100 | 3.3 | Payment-gateway processing fee, added to the total only on orders paid online via PayHere (never on Cash on Delivery) |

**Rider fee (server-written on `trips/{id}` and `orders/{id}`):** `onTripRiderFeeLock` / `onOrderRiderFeeLock` write `riderFee: {type: fixed|percent, value, source: per_ride|subscription, riderId, lockedAt}` when a rider accepts, so later rate changes do not affect a job already taken. A rider with an active plan locks at 0 (`source: subscription`). The earnings transaction stamps the amount actually charged as `riderFeeChargedLkr` (int). Clients must not write either field.

`riderCommissionLkr` and `orderCommissionLkr` are legacy fields that were never read by anything; the fees page deletes both on save.

### `platform_config` / `payments`

`ridePayHereEnabled` (bool, default off): whether rides can be paid through PayHere. While off the customer app hides "Pay online". Changed from the admin **Bank & QR** page.

### `payment_accounts` / `{id}`

BRUM bank accounts shown to customers and riders. Managed from the admin **Bank & QR** page; written by the server only. Signed-in clients can read active accounts only, so they must query `where('active', '==', true)`.

| Field | Type |
|-------|------|
| `bankName` / `accountName` / `accountNumber` / `branch` | string |
| `qrImageUrl` / `qrImagePath` | string — QR image in Storage under `payment_qr/` |
| `active` | bool |
| `sortOrder` | int |
| `createdAt` / `updatedAt` / `updatedBy` | audit |

### `qr_payments` / `{tripId}`

One QR payment per ride, sent by the rider and checked by an admin. Server-written; customers cannot read it (they see `trips.qrPayment`).

| Field | Type |
|-------|------|
| `tripId` / `tripNumber` / `riderId` / `customerId` | string |
| `amountLkr` | int |
| `reference` / `referenceKey` | string — as typed, and normalised for duplicate checks |
| `slipPath` | string — Storage `riders/{uid}/ride_slips/` |
| `duplicateTripIds` | string[] — other rides that used the same reference |
| `status` | `submitted` \| `approved` \| `rejected` \| `cancelled` (`cancelReason: 'paid_cash'`, the rider confirmed cash instead) |
| `attempts` | int |
| `rejectReason` / `lastRejectReason` | string? |
| `submittedAt` / `updatedAt` / `reviewedAt` / `reviewedBy` | audit |

### `ride_fare_config` / `rates`

Admin-managed pricing for passenger rides. Cloud Function `quoteRideFares` reads this doc (falls back to built-in defaults if missing). Signed-in customers may read for UI previews; only admins write.

| Field | Type |
|-------|------|
| `bike` / `wheel` / `car` | `{ baseLkr: int, baseKm: number, per500mLkr: int, perKmLkr: int, minLkr: int, perStopLkr: int, waitingPerMinLkr: int, freeWaitingMins: int, midRideWaitingPerMinLkr: int, midRideFreeWaitingMins: int, taxType: string, taxValue: number }` |
| `updatedAt` | timestamp? |
| `updatedBy` | string? (admin uid) |

**Formula:** `fareLkr = max(minLkr, baseLkr + ceil(distanceKm × perKmLkr) + stopCount × perStopLkr)`, where `distanceKm` sums the haversine legs `pickup → stop₁ → stop₂ → dropoff`. `perStopLkr` defaults to `0` for configs written before this field existed.

### `ride_fare_quotes` / `{quoteId}`

Written only by Cloud Function `quoteRideFare` / `quoteRideFares` (Admin SDK). Customer may read own quote.

| Field | Type |
|-------|------|
| `customerId` | string |
| `vehicleType` | `'wheel'` \| `'bike'` \| `'car'` |
| `pickup` / `dropoff` | `{ lat, lng, label }` |
| `stops` | `{ lat, lng, label }[]` — 0-2 intermediate stops, in visit order |
| `distanceKm` | number |
| `fareLkr` | int |
| `expiresAt` | timestamp |
| `createdAt` | timestamp |

### `trips` / `{tripId}`

| Field | Type |
|-------|------|
| `tripNumber` | string — human-readable ref, e.g. `Trip2509150042`: `Trip` + `YYMMDD` (Colombo wall-clock) + 4-digit sequence. Reserved via the same sharded daily counter as orders' `trackingNumber` (`functions/src/trackingNumber.ts`), scoped to its own `trip_sequence_*` counter docs under `system/` so it doesn't share a sequence pool with orders. Absent on trips created before this field existed. |
| `customerId` | string |
| `contactPhone` | string |
| `driverNote` | string? |
| `pickup` / `dropoff` | `{ lat, lng, label }` |
| `stops` | `{ lat, lng, label }[]` — 0-2 intermediate stops, in visit order (copied from the fare quote; absent on trips created before this field existed) |
| `currentStopIndex` | int — how many stops the assigned rider has visited so far; only advances while `status == 'in_progress'`, via a dedicated Firestore-rules-guarded update (not a `status` transition) |
| `vehicleType` | `'wheel'` \| `'bike'` \| `'car'` |
| `distanceKm` | number |
| `estimatedFareLkr` | int |
| `fareQuoteId` | string |
| `status` | `draft_payment` → `searching` → `accepted` → `arrived` → `in_progress` → `completed` \| `cancelled` |
| `openForRiders` | bool |
| `riderId` / `assignedRiderId` | string? |
| `riderAcceptedAt` | timestamp? |
| `riderSnapshot` | `{ name, photoUrl\|null, vehicleNumber, vehicleType, rating\|null, acceptedAt }`? — what the customer sees about the driver once a ride is accepted; copied from `riders/{riderId}` (`fullName`, `profilePhotoUrl`, `vehicleNumber`, `vehicleType`; `rating` only from the server aggregate `rating`/`ratingCount`, null with no ratings). No phone. Server-written by `onTripContactsSync`; no client can write it |
| `customerSnapshot` | `{ name }`? — what the driver sees about the customer (from `customers/{customerId}.displayName`). No phone. Server-written by `onTripContactsSync` |
| `paymentMethod` | `'cash'` \| `'payhere'` \| `'bank_qr'` (set by the server when an admin approves a QR payment) |
| `paymentChoice` | `'cash'` \| `'qr'` \| `'bank'` \| `'payhere'` — what the customer picked at booking; a `qr` or `bank` ride keeps `paymentMethod: 'cash'` until approved (both use the same QR/bank sheet after the ride) |
| `originalPaymentMethod` | string? — the method before it became `bank_qr` |
| `qrPayment` | `{ status, submittedAt, rejectReason }`? — mirrors `qr_payments/{tripId}`; server-written |
| `paymentStatus` | `'pending'` \| `'paid'` \| `'failed'` \| `'refunded'` |
| `startPinRequired` | bool? — `true` on every ride trip created from this release on (client flag ignored), so only `startRideTrip` can start the ride; older trips keep what they were booked with; server-written |
| `startPinInApp` | bool? — `true` when the booking client sent `supportsStartPin` (its app shows the PIN). When `false`, the Arrived push and inbox message carry the PIN read from `start_pin/code`; server-written |
| `startPinVerifiedAt` | timestamp? — when the rider typed the right PIN |
| `paymentLock` | bool? — set by `startRideTrip`; the rider gets no new jobs until this ride is settled |
| `unpaidReport` | `{ riderId, reportedAt }`? — the rider reported that the customer did not pay; server-written |
| `paymentProvider` / `paymentTransactionId` | string? |
| `paidAt` / `createdAt` / `updatedAt` / `cancelledAt` | timestamp |
| `waitingStartedAt` | timestamp\|null — server timestamp when an active mid-ride/stop waiting timer started (written only by `setRideWaitingState` / cleared by `advanceRideStop` or `completeCashOrRideTrip`) |
| `waitingReason` | `'mid_ride'` \| `'stop'` \| null |
| `midRideWaitingSec` | int — accumulated mid-ride/stop waiting seconds |
| `waitingEvents` | `{ reason, startedAt, endedAt, durationSec }[]` — bounded audit trail of closed waiting intervals |
| `pickupWaitingMins` / `midRideWaitingMins` / `waitingMins` | int — computed at trip completion |
| `pickupWaitingFareLkr` / `midRideWaitingFareLkr` / `waitingFareLkr` | int — computed at trip completion and folded into `estimatedFareLkr` |

**Rider claim (`mnd_rider`):** `openForRiders == true` && `status == 'searching'`. Sets `accepted`, clears pool flag.

**PayHere:** `createPayHereCheckout` creates `draft_payment`; `payHereNotify` / `paymentWebhook` with `tripId` sets `paid` then `searching` + `openForRiders: true`. For rides paid online, payment is actually collected after the trip ends — see `needsOnlinePayment` in the customer app (`status == 'completed' && paymentMethod == 'payhere' && paymentStatus != 'paid'`) and `createPayHereCheckoutForTrip` / `markTripPaidAfterCompletion`.

**Contacts (`trips/{id}/contacts/current`):** `{ riderName, riderPhone, customerName, customerPhone }` (`customerPhone` = the trip's `contactPhone`, else `customers.phone`). Written by `onTripContactsSync` in one transaction with `riderSnapshot`/`customerSnapshot` when the trip moves to `accepted` (the rider app claims by a client write, so this trigger is the server side of the claim). Deleted when the trip leaves `accepted`/`arrived`/`in_progress` for any status (snapshots are cleared too, except on `completed`, where they stay for the rating screen) (by `completeCashOrRideTrip`/`cancelRideTrip` in their transactions, and by the trigger for client-side cancels). Readable only by the trip's customer or its `riderId`, and only while the trip `status` is `accepted`, `arrived` or `in_progress`; no client writes. `contactPhone` on the trip and `getCustomerTripRiderContact` still work for older apps.

**Start PIN (`trips/{id}/start_pin/code`):** `{ code, createdAt, attempts, lockedUntil }`. Created by `confirmCashRide` when the customer app sends `supportsStartPin`. Only the customer can read it; the rider types it and `startRideTrip` checks it (5 wrong tries lock it for 2 minutes).

**Stops (`mnd_rider` navigation):** with intermediate stops, the rider app tracks the active leg as `pickup → stop₁ → stop₂ → dropoff` using `currentStopIndex`, independent of `status`. Only the final leg (`currentStopIndex == stops.length`, heading to drop-off) transitions `status` to `completed`.

**Payment confirmation is decoupled from completion for both payment methods** — `completeCashOrRideTrip` only ever sets `status: 'completed'` + `completedAt`; it does not touch `paymentStatus`. Each method settles `paymentStatus` separately, after completion, via its own callable:

| Method | Who confirms | Callable |
|---|---|---|
| `cash` | Rider (explicit "Payment received" tap in `mnd_rider`, after seeing the ride summary) | `confirmCashRidePayment` — rider-only, requires `status == 'completed' && paymentMethod == 'cash'`, sets `paymentStatus: 'paid'`, `paymentProvider: 'cash'`, `paidAt`. Idempotent. |
| `payhere` | Customer (pays online after the ride, from the "Pay now" prompt) | `createPayHereCheckoutForTrip` / `markTripPaidAfterCompletion` (existing, unchanged) |
| `bank_qr` | Admin (after the rider sends a reference or slip) | The review callable in `functions/src/qrPayments.ts` — approval sets `paymentStatus: 'paid'` and `paymentMethod` / `paymentProvider: 'bank_qr'`; rejection leaves the ride unpaid so it can be paid again |

**Rider earnings and commission (`onTripCompletedCreditRider`, fires on `completed` + `paid`):** the rider earns `estimatedFareLkr − commission`, where commission comes from the trip's locked `riderFee` (capped at the fare, 0 on a plan). Where that money sits depends on who collected it:

| Payment method | `riders/{id}/wallet/summary.balanceLkr` | `riders/{id}/cash_ledger` |
|---|---|---|
| `payhere` / `bank_qr` | credited with fare − commission | untouched — the platform holds the money |
| `cash` | **not credited** — the rider was paid in full at the kerb | `ride_{tripId}` entry: `cashLkr` = fare, `owedLkr` = commission |

`earnings_aggregates` is incremented by fare − commission either way, so the rider's earnings charts show what they actually earned. The same rule applies to deliveries in `onOrderDeliveredCreditRider`: a COD order records an `order_{orderId}` cash entry (`cashLkr` = `amountDueFromCustomer` or `total`, `owedLkr` = `productCashLkr` + `serviceCharge` + commission) and skips the wallet credit, while an online-paid order credits `deliveryFee − commission`. The invariant is that `wallet.balanceLkr` only ever holds money the **platform** owes the rider.

The rider app shows a ride-summary sheet on completion (fare, distance, route) instead of exiting immediately; for cash trips it stays until the rider confirms, or they can tap "Done" without confirming. The customer's live-tracking screen reflects the unconfirmed state as "Waiting for the driver to confirm your payment" rather than assuming payment collected.

---

## 6. Future database evolution (recommended)

1. **`device_tokens` + Cloud Functions** — Persist FCM tokens per user doc for transactional notifications; keep topics for broadcasts.
2. **`notifications` subcollection** — `customers/{uid}/notifications` vs top-level; align with query patterns and retention.
3. **Payment expansion** — Food checkout still COD-only; rides support cash, BRUM QR and PayHere via `trips`.
4. **Coupon integrity** — Server-side validation (Cloud Function or backend) before trusting `discount` / `couponCode` on orders.
5. **Multi-vendor carts** — Today cart assumes single `storeId`; schema already per-line `storeId` but placement uses first item only — future split orders or merged delivery fee model.
6. **Product schema** — Formalize `sizes[]`, `extras[]` in Firestore to match cart line shape; retire demo tabs or load tabs from `category` / flags.
7. **`admins` collection** — If introduced for audit logs, document denormalization vs `customers` to avoid drift.
8. **Analytics / reporting** — BigQuery export or aggregate collections for vendor dashboards (avoid heavy client queries).
9. **Indexes** — Add composite indexes when adding `where` + `orderBy` on new fields (e.g. `vendorId` + `createdAt` for store order boards).
10. **Geospatial** — If querying “vendors near me” at scale, evaluate GeoFirestore or precomputed zones in addition to storing `GeoPoint`.
11. **Ride Directions API** — Replace haversine + straight polyline with Google Routes when ready.
## 7. How to keep this document accurate

After schema or rules changes, update:

- `firebase_collections.dart` (names)
- `firestore.rules` (authoritative validation)
- This file **field tables** and **section 6** roadmap items

---

*Generated from repository analysis; Firestore is schemaless — unknown fields may exist in production documents that the app ignores.*
