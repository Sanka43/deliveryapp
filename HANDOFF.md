# BRUM (MND) — Project Handoff

> Snapshot date: **2026-12-03**. Branch: `main`. Remote: `https://github.com/Sanka43/deliveryapp.git`.
> Firebase project: **`mnd-masterndelivery`** (default in `.firebaserc`). Primary region: **`asia-south1`**.
> This file is a *map*. Deep schema detail lives in [`DATABASE.md`](DATABASE.md); deploy rules in [`CONTRIBUTING.md`](CONTRIBUTING.md). Verify against code before trusting any detail here — things move.

---

## 1. What this product is

**BRUM Delivery** (repo/package prefix `mnd`) is a Sri Lanka–focused local-services platform with four user roles on one Firebase backend:

| Role | App | What they do |
|------|-----|--------------|
| Customer | `mnd_customer` (Flutter; Android + Web) | Browse shops, order (COD or PayHere), book passenger rides (Tuk / Bike / Car / Wheel), browse & post jobs, referrals, support chat, refunds |
| Vendor / shop owner | `mnd_shop` (Flutter, Android) | Register storefront, manage products/inventory/offers/coupons, accept orders, phone/manual orders, sales reports, payouts, job posts |
| Rider / driver | `mnd_rider` (Flutter, Android) | Go online, accept delivery jobs + rides, live navigation, wallet/cash ledger, withdrawals, subscription plans |
| Admin / ops | `mnd_web` (static HTML/JS dashboard on Firebase Hosting) | Approvals (riders, shops, jobs, offers, coupons), orders, cash flow, PayHere log, ratings moderation, refunds, settlements |

Languages: English, Sinhala, Tamil (customer app i18n). Currency: LKR. Timezone logic: Asia/Colombo.

---

## 2. Repository layout (monorepo, `E:\mnd`)

```
mnd_customer/   Flutter customer app (pubspec name: mnd_delivery_app, v1.0.7+13). Also OWNS firestore.rules, firestore.indexes.json, storage.rules, and firebase.json hosting (web + legal targets)
mnd_rider/      Flutter rider app (v1.0.7+8)
mnd_shop/       Flutter vendor app (v1.0.2+7)
mnd_web/        Admin dashboard + landing + legal pages (plain HTML/CSS/JS, no build step)
mnd_admin/      EMPTY placeholder (README only) — admin is mnd_web, not a Flutter app
functions/      Firebase Cloud Functions (TypeScript, Node 20, firebase-functions ^7.3, firebase-admin ^13)
k6/             Load tests against the local emulator (see k6/README.md)
tools/          Vendored node/firebase-cli, firestore rules tests, seed script, static_serve.js
.github/workflows/ci.yml   CI (functions build+test; mnd_customer analyze+test+chrome test)
DATABASE.md     Authoritative Firestore schema (~850 lines)
CONTRIBUTING.md Pre-deploy checklist + git workflow
run_dev.ps1     Boots Pixel_10a emulator and `flutter run` an app (default mnd_customer)
```

Root also contains stray artefacts (screenshots `*.png`, `ui*.xml`, `*.log`, `temp_download.mobileconfig`, `__pycache__`, `.dart-appdata`). They are not source; safe to clean up (check `git status` first).

### Per-app architecture
- **Common stack:** Flutter, **Riverpod** (not Bloc), **go_router**, Firebase Auth/Firestore/Storage/FCM/Functions, Google Maps. Feature-first folders with `data / domain / presentation`.
- **mnd_customer** features: `auth cart checkout customer jobs offers orders referral rider rides store support vendor admin`. `lib/core/` has config, constants, error, locale, network, services, theme, widgets. Fonts are bundled (`google_fonts/`), runtime fetching is disabled.
- **mnd_rider** features: `auth dashboard delivery_requests earnings history jobs notifications orders presence profile reports shell subscription trip trips`. Docs: `mnd_rider/docs/FIRESTORE_SCHEMA.md`, `FIRESTORE_SECURITY.md`. Primary colour `#2563EB`.
- **mnd_shop** features: `auth billing coupons create_order dashboard incoming_orders inventory jobs notifications offers orders products profile ratings reports support`.
- **mnd_web** `js/views`: `approvals cashflow dashboard job-approvals orders payhereLog rider-approvals shop-approvals`; `js/core`: charts, dom, router, pagination, etc. Firebase client config in `mnd_web/js/firebase-config.js`.

---

## 3. Backend (`functions/`)

~100 exports, all re-exported from `functions/src/index.ts`. Region `asia-south1` except `blockSyntheticRiderEmailSignup` (Auth blocking, `us-east1`). By domain:

| Domain | Files | Notable functions |
|--------|-------|-------------------|
| Orders | `placeOrder.ts`, `orderNotifications.ts`, `orderVendorAcceptReminders.ts`, `orderRefunds.ts`, `checkoutOrderType.ts`, `deliveryFee.ts`, `serviceCharge.ts`, `trackingNumber.ts` | `placeCashOnDeliveryOrder`, `placeVendorManualOrder`, `completeDeliveryOrder`, `markOrderDelivered` (new, uncommitted), `cancelOrderByCustomer`, `requestOrderRefund`, `adminApproveOrderRefund`, `sweepStalePlacedOrders` (every 1 min: reminders 2m/5m, auto-cancel + admin alert at 7m) |
| Payments | `payHere.ts`, `payHereRefund.ts`, `paymentWebhook.ts`, `ipgFee.ts` | `createPayHereCheckout*`, `payHereNotify`, `paymentWebhook` (HMAC `x-mnd-signature`, fails closed without `PAYMENT_WEBHOOK_SECRET`) |
| Rides | `rideFare.ts`, `rideTrips.ts`, `tripNotifications.ts` | `quoteRideFare(s)`, `confirmCashRide`, `cancelRideTrip`, `completeCashOrRideTrip`, `sweepStaleSearchingTrips`, `sweepUnpaidCompletedTrips` |
| Rider money | `riderFee.ts`, `riderCash.ts`, `riderEarnings.ts`, `productCash.ts`, `platformCashFlow*.ts`, `riderPlans.ts` | `onTripRiderFeeLock`, `onOrderRiderFeeLock`, `onOrderDeliveredCreditRider`, `onTripCompletedCreditRider`, `requestRiderWithdrawal`, `adminSettleRiderWithdrawal`, `riderRequestCashSettlement`, `adminConfirm/RejectCashSettlement`, product-cash remit/settle, `createRiderPlanCheckout`, `claimRiderFreeTrial`, `backfillPlatformCashFlow` |
| Vendor | `vendorEarnings.ts`, `vendorStats.ts`, `vendorOpenHours.ts`, `shopPasswordReset.ts`, `vendorAccountDeletion.ts`, `coupons.ts` | `requestVendorPayout`, `adminSettleVendorPayout`, `syncVendorOpenHours`, shop password-reset OTP flow, `requestVendorCoupon` |
| Rider ops | `riderPresence.ts`, `riderDocumentExpiry.ts`, `riderRatings.ts`, `riderNotify.ts`, `riderAuthBlocking.ts`, `riderAccountDeletion.ts` | `sweepStaleRiderPresence`, `sweepRiderDocumentExpiry` (daily 08:00 Colombo) |
| Auth / OTP | `phoneOtp.ts`, `smslenz.ts`, `phoneNormalize.ts` | `requestPhoneOtp`, `verifyPhoneOtp` (SMSlenz → Firebase custom token; the only function with `minInstances`, for cost reasons) |
| Maps proxy | `mapsProxy.ts`, `drivingDistance.ts` | `getDrivingRoute`, `geocodePlace`, `findNearestPlace`, `placeAutocomplete`, `placeDetails`; `MAPS_API_MOCK=true` for local emulator only |
| Jobs | `jobs.ts` | `createJobPost` (spends `jobPostCredits`), `approveJobPost`, `rejectJobPost`, `sweepExpiredJobs`, notification triggers |
| Referrals / support | `referrals.ts`, `supportChat.ts` | `redeemReferralCode`, `onOrderDeliveredIssueReferralReward`, support message triggers |
| Ratings | `storeRatings.ts`, `riderRatings.ts` | aggregate into `vendors.rating/ratingCount` and rider docs |

Configuration: `functions/.env` (template `.env.example`) and Secret Manager (`firebase functions:secrets:set PAYMENT_WEBHOOK_SECRET`, `SMSLENZ_API_KEY`). PayHere env: `PAYHERE_MERCHANT_ID`, `PAYHERE_MERCHANT_SECRET`, `PAYHERE_MODE` (`sandbox|live`). `SHOP_PASSWORD_RESET_DEBUG` **must stay `false` in prod**. Server Maps key is `GOOGLE_MAPS_KEY` in `functions/.env`. **No secret values are recorded in this file** — get them from the owner / Firebase console.

Scripts (`functions/scripts/`): `seed-coupons.mjs`, `seed-banners.mjs`, `seed-e2e-rider.mjs`, `rotate-legacy-rider-passwords.mjs` (dry-run first, then `--apply`; rotates accounts still using the old shared rider temp password documented in `functions/README.md`). Need ADC (`gcloud auth application-default login`) or `GOOGLE_APPLICATION_CREDENTIALS`.

Tests: `cd functions && npm run build && npm test` (node:test over compiled `lib/*.test.js`): fares, fees, coupons, cash logic, earnings, plans, tracking numbers, vendor stats, open hours, phone normalize.

---

## 4. Data model & security (summary — see DATABASE.md)

Firestore is the only database. Key collections: `customers/{uid}` (+`saved_addresses`), `vendors`, `products`, `shop_categories`, `shop_types`, `grocery_aisles`, `banners`, `offers`, `coupons`, `riders/{uid}` (+`cash_ledger`, `cash_settlements`, `wallet`, `transactions`, `withdrawals`, `notifications`), `rider_locations`, `orders`, `trips`, `ride_fare_quotes`, `ride_fare_config`, `platform_config/fees`, `store_ratings`, `rider_ratings`, `notifications`, `admin_alerts`, `device_tokens`, `jobs`, `job_applications`, `saved_jobs`, `job_reports`.

Security model highlights:
- Role comes from `customers/{uid}.role` (`customer|vendor|admin`); rider = existence of `riders/{uid}`. Vendor↔order access via `customers/{uid}.vendorStoreId == order.vendorId`.
- **Money-sensitive writes are server-only** (callables/Admin SDK): order pricing, coupon usage, wallet/ledger credits, rating aggregates, referral rewards, refunds, settlements.
- Rider edits to compliance fields (licence/insurance/revenue licence/vehicle) force `status → pending`; a daily sweep expires documents.
- Rules live in `mnd_customer/firestore.rules` (root `firebase.json` points to them). Rules tests: `tools/firestore_rules_tests` (`node run_tests.mjs`).
- Known gap (DATABASE.md §5): customer `orders` update rule is broader than needed.
- Customer/rider sign-in = **phone OTP via SMSlenz** → custom token (not Firebase phone auth). Riders use synthetic emails `@riders.mnd.app` (bare email signup blocked). Shop app = **email + password**.

### Order lifecycle
`draft_payment` (PayHere only) → `placed` → `confirmed` (vendor accepts; vendor-manual orders start here) → `ready` (`openForRiders=true`) → rider claim → `out_for_delivery` → `picked_up` → `on_the_way` → `delivered` → rider credit (`onOrderDeliveredCreditRider`). Also `cancelled`. Fee modes: fixed fee vs `actual_trip` (computed from path km in `completeDeliveryOrder`). Order types: Emergency / Standard / Scheduled.

### Ride lifecycle
`quoteRideFares` → `confirmCashRide` (or PayHere `draft_payment`) → `searching` (rider pool, 12 km geofence) → `accepted` → … → completed. Cash vs online decides whether the rider's net goes to wallet or the cash ledger. Server-side cancel and unpaid-ride reminders exist; drop-off verification PIN supported.

---

## 5. Environments, builds and deploy

### Local dev
```powershell
.\run_dev.ps1 -app mnd_customer     # starts Pixel_10a AVD + flutter run (uses dart_defines.json if present)
```
- **Not in git (must be supplied):** `mnd_customer/dart_defines.json` (from `dart_defines.example.json`, needs `GOOGLE_MAPS_KEY`), `android/local.properties` per app, `ios/Flutter/Secrets.xcconfig`, `android/key.properties` + upload `.jks` per app, `functions/.env`, `functions/.secret.local`.
- Use a **separate** Maps key for Dart-side Directions calls (no package restriction) vs the native SDK key, otherwise `REQUEST_DENIED`.
- Emulators: `cd functions && npm run serve` (functions+firestore), or the k6 config with Auth (see `k6/README.md`).

### CI
`.github/workflows/ci.yml` on push/PR to `main`: functions `npm ci/build/test`; `mnd_customer` `flutter analyze`, `flutter test`, `xvfb-run flutter test --platform chrome` (Flutter 3.44.9 in CI). **`mnd_rider` and `mnd_shop` have no CI.** Deploys are manual.

### Deploy (manual — follow CONTRIBUTING.md)
- Functions + rules + indexes: `cd functions && npm run build && npm test`, then from root `firebase deploy --only functions,firestore:rules,firestore:indexes`.
- Customer web: analyze → test → `flutter test --platform chrome` → `flutter build web --release --dart-define-from-file=dart_defines.json --dart-define=APP_ENV=prod` → grep the build to confirm the Maps key is embedded → `firebase deploy --only hosting:web`.
- Legal pages / admin hosting: `firebase deploy --only hosting:admin`; `mnd_customer/firebase.json` also has a `legal` target (`store/legal_hosting`).
- Android release (customer): `flutter build appbundle --release --dart-define-from-file=dart_defines.json --dart-define=APP_ENV=prod`. **Never drop the defines file** — route polylines silently vanish. Shop: `flutter build appbundle --release`. Helpers: `mnd_customer/tool/build_android.ps1`, `build_web.ps1`.
- Play: packages `com.mnd.mnd_customer`, `com.mnd.mnd_shop` (rider in its gradle file). Listing copy: `*/store/PLAY_CONSOLE.md`. Bump build number every upload. Release notes: `mnd_customer/RELEASE_NOTES.md`, `mnd_rider/RELEASE_NOTES.md`.
- **Play gotcha:** an "AD_ID missing" error means another track still holds a version code < 8 — push the new build to that track; don't choose "Release without permission".

### Git workflow
Commit **only files you touched** (never `git add -A`). Push straight to `main`; red CI = don't deploy. Commit style: `area: short message` (`customer: …`, `functions: …`, `riders: …`).

---

## 6. Current state

Recent commits (customer UI polish): hero banner tweaks, Settings header redesign, warming Maps/Jobs/Rides after first paint, faster OTP sign-in, `minInstances` only on `verifyPhoneOtp`, Crashlytics release-only.

**Uncommitted working tree (15 modified + 1 untracked) — not committed, not deployed:**

1. **Server-authoritative "delivered"** (functions + rules + rider app must ship together):
   - `functions/src/placeOrder.ts`, `index.ts`: new callable `markOrderDelivered` (assigned rider only; status must be `picked_up`/`on_the_way`; rejects `actual_trip` orders; guest orders need customer confirmation).
   - `mnd_customer/firestore.rules`: clients can no longer write `status: 'delivered'`.
   - `mnd_rider/.../rider_orders_repository.dart`: `delivered` goes through `markOrderDelivered`.
   - **Deploy order:** function first, then rules, then rider app release. If rules go live before the new rider build is out, older rider builds can't mark orders delivered.
2. **Rider reliability / error handling:** `rider_location_service.dart`, `rider_path_distance_tracker.dart`, `rider_presence_repository.dart`, `rider_session_actions.dart`, `rider_avatar_storage.dart`, `rider_profile_repository.dart`, `rider_trips_repository.dart`, `firebase_messaging_service.dart`, plus untracked `mnd_rider/lib/core/utils/report_error.dart` (`userFacingError` helper — **must be committed with the rider changes** or the build breaks).
3. **Customer jobs UI:** `job_card.dart` (large rewrite), `job_detail_page.dart`, `jobs_horizontal_section.dart`.

Suggested: 3 commits (delivered path / rider hardening / jobs UI); run `flutter analyze` in rider + customer, `npm test` in functions, and the rules tests before pushing.

---

## 7. Known gaps, risks, TODOs

- No CI for `mnd_rider` / `mnd_shop`; no automated deploys.
- `mnd_admin/` is empty; admin lives in `mnd_web` (plain JS, untested). `mnd_web/README.md` is a stale "placeholder" description.
- `mnd_customer` still carries `features/admin|vendor|rider` code (ops UI behind a flag; long-term plan is separate apps).
- Customer `orders` update rule is too broad.
- DATABASE.md §6 backlog: multi-vendor carts (cart uses first `storeId`), formal product `sizes/extras` schema, BigQuery/aggregates for vendor analytics, geospatial vendor search, Routes API migration.
- Keep `firebase_collections.dart`, rules, indexes and DATABASE.md in sync on schema changes. Rider schema is also in `mnd_rider/docs/*`.
- Stray e2e screenshots/logs in app roots — clean up.
- k6 coverage gaps: rider trip completion, `completeDeliveryOrder`, product-cash remittance. High-VU slowness is emulator capacity, not app code.
- Payments: confirm which PayHere flows (rides, online order checkout, rider plans) are live in production before changing them.
- `mnd_shop` audit (2026-09-16/17, 24 findings + follow-ups) is fully fixed — don't re-audit from scratch.

---

## 8. Gotchas learned the hard way

1. **dart2js bugs** (e.g. bitwise `~`/`<<` truncating to 32-bit) are invisible to VM tests → always run `flutter test --platform chrome` before a web deploy.
2. **Maps key silently missing** when `--dart-define-from-file` is omitted → no polylines, tiles still render. Grep the web build.
3. **Fonts / i18n:** runtime Google Fonts fetch is disabled by design. For a new script, bundle the TTF into `mnd_customer/google_fonts/` with the exact filename the error message names. `fontFamilyFallback` rendered Tamil as tofu on web; use the per-locale TextTheme swap (`applyLocalizedFont` in `core/theme/app_theme.dart`, used in `app/app.dart`). Verify by forcing `locale:` temporarily.
4. **Emulator + Maps:** use `MAPS_API_MOCK=true`; exporting a fake `GOOGLE_MAPS_KEY` does not override `functions/.env` and will bill real requests.
5. **Vendor effective store id** can differ from the auth uid for linked-vendor accounts; using the raw uid while the provider loads causes empty boards / auto-dismissed popups.
6. Empty `PAYMENT_WEBHOOK_SECRET` ⇒ webhook rejects everything (intentional).
7. Old rider accounts may still use a legacy shared temp password — run the rotation script (see §3).
8. Windows dev box: vendored `tools/node` and `tools/firebase-cli` exist if global installs are missing.
9. **mnd_rider l10n exclusions:** the legal policy dialog (`auth/presentation/widgets/rider_legal_policy_dialog.dart`) and the PDF earnings report (`reports/pdf/rider_report_pdf_builder.dart`) stay English this release; their strings are `status=excluded` in `docs/i18n/rider_app_strings.csv`. Translate only with a reviewed legal text and a PDF font that renders Sinhala/Tamil.

---

## 9. First-day checklist

1. `git pull`; review `git status` (§6) and decide on the pending work.
2. Obtain secrets from §5 (Maps keys, `functions/.env`, signing keystores, Firebase access, PayHere + SMSlenz credentials, Play Console access).
3. `cd functions && npm ci && npm test`; `cd mnd_customer && flutter pub get && flutter analyze && flutter test`.
4. Run an app via `run_dev.ps1`; walk `mnd_customer/docs/MANUAL_QA.md`.
5. Read `DATABASE.md` §3.7 (orders), §5.2 (rides) and `functions/src/placeOrder.ts` — the core money path.
6. Confirm who holds Firebase deploy rights and the Play track version codes.

---

## 10. Team instructions (for the group taking over)

### 10.1 Ownership — assign one owner per area (fill in names)

| Area | Folder(s) | Owner | Backup |
|------|-----------|-------|--------|
| Customer app (Android + Web) | `mnd_customer/` | _TBD_ | _TBD_ |
| Rider app | `mnd_rider/` | _TBD_ | _TBD_ |
| Shop (vendor) app | `mnd_shop/` | _TBD_ | _TBD_ |
| Backend / Cloud Functions | `functions/` | _TBD_ | _TBD_ |
| Firestore rules + indexes + `DATABASE.md` | `mnd_customer/firestore.*`, `DATABASE.md` | _TBD_ | _TBD_ |
| Admin dashboard | `mnd_web/` | _TBD_ | _TBD_ |
| Releases (Play Console, Hosting deploys) | — | _TBD_ | _TBD_ |
| Secrets / access (Firebase, PayHere, SMSlenz, Maps keys, keystores) | — | _TBD_ | _TBD_ |

### 10.2 Working agreement

1. **Pull before you start, commit only your own files.** Never `git add -A` / `git add .`. Stage explicit paths; one logical change per commit, message format `area: what` (e.g. `rider: …`, `functions: …`).
2. **Everyone pushes to `main`** (no PR flow today), so keep commits small, run the checks in §5 first, and don't push on a red CI run. Consider switching to short-lived branches + PRs once there are 3+ active developers.
3. **Cross-cutting changes ship as a set.** Anything touching a callable + `firestore.rules` + an app (like `markOrderDelivered`, §6) needs one person coordinating the order: **functions → rules → app release**. Announce it in the group chat before deploying.
4. **Only the Releases owner deploys** (`firebase deploy`, Play uploads). Others request a deploy and say what changed. Never deploy rules/functions from an unmerged or un-pushed tree.
5. **Schema changes** = update rules + `firestore.indexes.json` + `firebase_collections.dart` + `DATABASE.md` in the same change.
6. **Secrets never go in git or chat.** Share via a password manager / Firebase IAM. `dart_defines.json`, `local.properties`, `key.properties`, `.jks`, `functions/.env` stay local. If one leaks, rotate it and tell the Secrets owner.
7. **Don't touch another owner's area without telling them** — especially `functions/src/placeOrder.ts` and the cash/earnings files (real money).
8. **Bump the Play build number on every upload**; add a line to the app's `RELEASE_NOTES.md`.
9. **Update this file** when something here becomes untrue (state in §6 especially).

### 10.3 Access to request on day one

- GitHub write access to `Sanka43/deliveryapp`
- Firebase project `mnd-masterndelivery` (Functions, Firestore, Hosting, Auth, Crashlytics)
- Google Cloud (Secret Manager, Maps API keys)
- Play Console (customer, shop, rider apps)
- PayHere merchant account, SMSlenz account
- Upload keystores for each Android app (store the backup safely — losing it blocks updates)

### 10.4 Suggested first sprint

1. Decide owners (§10.1) and get access (§10.3).
2. Review and land the pending work in §6 (3 commits), then deploy in the safe order.
3. Add CI jobs for `mnd_rider` and `mnd_shop`.
4. Tighten the customer `orders` update rule (§7).
5. Clean stray files from repo root / app roots; refresh `mnd_web/README.md`.
