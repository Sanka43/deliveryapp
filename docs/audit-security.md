# Admin Dashboard – Security Audit (read-only)

Author: Aegis · Date: 2026-12-03 · Scope: `mnd_web` (dashboard.html, js/app.js, js/views, js/core, firebase.json), `mnd_customer/firestore.rules`, `storage.rules`, `functions/src` (payHere, paymentWebhook, adminAuth), legacy `mnd_customer/lib/features/admin`.
Method: static code review + grep. Nothing was run, deployed or edited. Line numbers are as of commit 196886f0 plus the working-tree edit to dashboard.html.

## Summary

| Sev | # | Headline |
|---|---|---|
| High | 3 | Attribute-context XSS (esc() does not escape quotes); admin session has no CSP/headers; money fields written directly from client |
| Medium | 6 | See below |
| Low | 5 | See below |
| Critical | 0 confirmed | See "Needs runtime confirmation" |

Good: admin role is enforced server-side in rules (`isAdmin()`) and in callables (`assertAdmin`); self role escalation is blocked (customers.update freezes `role`; vendors identity fields frozen, rules L329-336); PayHere notify verifies merchant id + md5sig; 9 callables used by web are admin-checked; firebase-config.js contains only public client config.

## HIGH

### H1. Stored XSS via attribute injection – `escapeHtml()` does not escape quotes
- `js/core/dom.js:8-12` and `js/app.js:310-316`: implemented as `div.textContent = s; return div.innerHTML`. That escapes only `& < >`, **not `"` or `'`**.
- ~164 usages put it inside double-quoted attributes: e.g. `app.js:594, 609, 614-616, 850, 2200, 3006, 3271, 3323, 3679, 3850-3852, 4907, 5021, 5091, 7799, 7858, 8431`; `views/job-approvals.js:26,29`; `views/rider-approvals.js:25,30`.
- Attack: any user-writable field shown to admin (customer `displayName` ≤120 chars is user-set per rules L175; job title/company, rider/vendor names, image URLs, CV/slip URLs, support text) can contain `" autofocus onfocus="fetch(...)` or `" onerror="...` and run in the admin's origin. The admin session can then call `adminApproveOrderRefund`, `adminSettleRiderWithdrawal`, etc. and write Firestore as admin.
- `href`/`src` also accept `javascript:` URLs (`app.js:609, 3679, 5091, 7799, 7858, 8431`, rider-approvals.js:25,30): `escapeHtml` does not validate scheme.
- Fix: (1) make `esc()` also replace `"`→`&quot;`, `'`→`&#39;`, `` ` ``→`&#96;` (one-place change, protects all 164 sites). (2) Add `safeUrl(u)` allowing only `https:` (and `blob:`/`data:image/` if needed) and use it for every `href`/`src`. (3) Use `textContent`/DOM APIs for new code in views/. (4) Add a lint/grep check in CI for `="${` without esc.
- Verify: store `"><img src=x onerror=alert(1)>` and `" onfocus="alert(1)" autofocus="` in customer displayName, job title, vendor name; open each admin view.

### H2. No CSP / security headers on the admin hosting
- `mnd_web/firebase.json:1-26`: only Cache-Control headers. No `Content-Security-Policy`, `X-Frame-Options`/`frame-ancestors`, `X-Content-Type-Options`, `Referrer-Policy`, `Permissions-Policy`. Admin panel can be framed (clickjacking on approve/refund buttons) and any H1 XSS is unrestricted.
- `dashboard.html:1745-1749`: Firebase SDK from gstatic without SRI.
- Fix: add headers for `**`: `Content-Security-Policy: default-src 'self'; script-src 'self' https://www.gstatic.com https://maps.googleapis.com (add only what is used); connect-src 'self' https://*.googleapis.com https://*.firebaseio.com wss://*.firebaseio.com https://identitytoolkit.googleapis.com https://securetoken.googleapis.com https://*.cloudfunctions.net https://*.run.app; img-src 'self' data: blob: https://firebasestorage.googleapis.com https://*.googleusercontent.com; frame-ancestors 'none'; base-uri 'self'; object-src 'none'`, plus `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `Strict-Transport-Security`. Inline `style=`/`onerror=` attrs in templates (job-approvals.js:26,29) need `'unsafe-inline'` for style or refactor; start in `Content-Security-Policy-Report-Only`. Also set `"public": "."` → ship only needed files (see M5).

### H3. Money/state fields written directly from the browser, bypassing server logic
Rules allow `isAdmin()` any write on orders (`firestore.rules:1314`), so these are authorised but unaudited, unvalidated and bypass Cloud Function side effects (cash-flow ledger, commissions, notifications, refunds):
- `app.js:5440-5453` order edit modal: writes `status, subtotal, discount, deliveryFee, orderCommissionLkr, riderCommissionLkr, total` directly. Marking `delivered` here skips the server-authoritative `markOrderDelivered` (commit 8ba60d9a) so rider earnings/cash-flow/product-cash can diverge. Blank → 0 (`Number(x)||0`).
- `app.js:5503` `orders.add(payload)` (admin-created orders), `app.js:1084` assign rider (no check rider approved/online), `app.js:2568` trips update.
- `views/orders.js:423` + `app.js` deleteOrder: hard delete of a financial record, `confirm()` only, no audit trail.
- `app.js:8590-8640` platform fee save: blank/invalid → 0 (e.g. service charge 0%, commission 0), no confirm of change, no history. `app.js:5840` approveRider creates `active_plan` client-side.
- `app.js:4023` grant job credits: client `increment` on customers doc with `jobPostCreditsUpdatedBy` (OK but unaudited).
- Fix: move status transitions and money edits to callables (`adminUpdateOrder` that whitelists fields, validates numeric ranges, recomputes totals server-side, forbids `delivered` except via `markOrderDelivered`); replace order hard-delete with soft-delete/`cancelled` + `adminAuditLog` write; add `admin_audit/{id}` (uid, action, before/after, ts) written by the callables; Fees form: reject blank/NaN (don't coerce to 0), require confirm dialog showing diff. Optionally tighten rules so admin cannot write `total/commission*/paymentStatus/status=delivered` on orders directly.

## MEDIUM

- **M1. Admin role is read from a user-writable-adjacent store and duplicated 3 ways.** Rules use `customers/{uid}.role` (fallback `vendors/{uid}.role`); `adminAuth.ts` uses `users/{uid}.role` then `customers`; storage.rules `isAdminUser()` (L15-19) reads only `customers` and calls `.role.trim()` (errors → deny if missing, acceptable). `firebase-boot.js:54-70` is client-only gating (UX, not security – fine). Risk: drift, and any future rule that lets a doc owner touch `role` = instant admin. Fix: move to Auth custom claims (`admin: true`) set by a one-off script, check `request.auth.token.admin == true` in rules/callables, keep Firestore role only as a fallback during migration; add a rules unit test asserting customers/vendors/users self-updates can't change `role`. Also `isAdmin()` accepts 'Admin'/'ADMIN' variants (L71-74) but `firebase-boot.js:64` and `storage.rules` differ in casing tolerance → inconsistent.
- **M2. `vendors/{id}` is world-readable (`firestore.rules:288 allow read: if true`).** Vendor docs are also what admin edits (`app.js:5531`) and may contain `email`, `phoneNumber`, `uid`, bank/payout details. Fix: confirm which fields exist; move private fields to `vendors/{id}/private/*` (owner+admin read) or a public projection collection.
- **M3. Error handling hides failures on money views (security-relevant: admin acts on false "empty").** Refunds/Payouts/Withdrawals listener errors show "No requests waiting"; ~26 `catch (_) {}` (e.g. `app.js:5855` swallowed free-trial plan creation after `approveRider` already flipped status). Fix: surface error banner, log to Sentry/console with code, never show empty-state on error.
- **M4. Session handling:** `getIdToken(true)` on every navigation (QA P1) forces token refresh – rate-limit and DoS risk against securetoken, and masks revoked-token behaviour. No idle timeout / re-auth for destructive ops. Fix: refresh once per ~50 min (SDK does it automatically); add idle sign-out (e.g. 30 min) and password re-entry (`reauthenticateWithCredential`) for refunds, payouts, fee changes, deletes. Enforce MFA for admin accounts (Identity Platform) – not verified whether enabled.
- **M5. Hosting serves the whole `mnd_web` folder (`"public": "."`, firebase.json:3).** Only a short ignore list; `HANDOFF.md`, `docs/`, `.md`, test files or future drops would be public. `ignore` currently excludes README/skills-lock only. Fix: move deployable files into `mnd_web/public/` (or whitelist), and add `legal/` explicitly.
- **M6. Callable abuse controls:** admin callables (`adminSettleRiderWithdrawal`, `adminApproveOrderRefund`, `adminMarkOrderRefundedManually`, `adminSettleVendorPayout`, product-cash settle) rely on `assertAdmin` only. Verify each: idempotency key / state precondition inside a transaction (double click or two admins → double payout), amount cross-check against stored doc (never trust client `amount`), App Check enforcement (`enforceAppCheck: true`). I confirmed `assertAdmin` presence in orderRefunds.ts:430,472; did not open every callable – see "Unverified".

## LOW

- **L1.** Untracked-but-present junk in repo root, and **tracked** in git: `temp_download.mobileconfig`, `temp_headers.txt` (iOS profile download artefact, third-party headers). Remove from git; also `debug-5d2b4e.log`, `firestore-debug.log`, `rules_validate.log`, screenshots, `ui*.xml` – check that none are tracked (`git ls-files` showed only the two above) and add to `.gitignore`.
- **L2.** `payHereNotify` (payHere.ts:201-260): md5 compare uses `===` (non-constant-time; negligible for md5sig but use `crypto.timingSafeEqual`), accepts either mobile or domain secret (documented). Amount/currency re-check happens later via `paidAmount` – confirm it compares to the stored order total and that status transitions are idempotent on retried notifications. Statuses `-1/0/3` are handled.
- **L3.** `paymentWebhook.ts:38-110`: HMAC verified over raw body (good); `tripId` path trusts body `amount/currency` only as a check value – fine if `markTripPaidAndOpen` compares to stored fare (verify). No replay protection (timestamp/nonce) – add `x-mnd-timestamp` within 5 min.
- **L4.** `target="_blank"` links without `noopener` – all reviewed ones have `rel="noopener"`; fine. `alert(err.message)` (app.js:~1100) leaks internal error text – use toast with generic text.
- **L5.** Dead code `mnd_customer/lib/features/admin` (data/domain/presentation) is still **compiled into the customer app** and routed (`app_router.dart` references admin pages). It calls admin callables (`adminMarkProductCashRemitted`, `adminMarkProductCashSettledToShop`, `adminSettleRiderWithdrawal`) – server-side checks still protect, but the customer binary exposes admin UI routes/strings. Fix: before deleting, confirm no non-admin user flow depends on it; remove the routes, then the folder (Atlas to schedule). Also check `mnd_admin` placeholder has no secrets (README only).

## Needs runtime confirmation / Unverified
- H1 exploitability (payload in a real doc → admin view). Static reasoning only.
- Deployed rules == repo rules (`firebase deploy --only firestore:rules` status), deployed indexes, enabled Auth providers, MFA on admin accounts, App Check mode, Firebase API key restrictions (HTTP referrer limits on `AIzaSy…` key in firebase-config.js; public by design but should be restricted).
- Remaining callables beyond refunds (idempotency/transactions); full orders rules branches (`validVendorOrderUpdate`, rider progress) for privilege gaps (not fully read – 2,084-line file; I focused on admin/role/payment paths).
- Cloud Functions secrets are via env/`defineSecret` (payHere uses `process.env.PAYHERE_*` → confirm these come from Secret Manager, not committed `.env`; only `functions/.env.example` is tracked).
- Storage rules beyond the admin helper (L1-25) not reviewed in full.

## Recommended order
1. H1 (one-line `esc()` fix + `safeUrl`) – block Pixel's modularization from re-copying the unsafe helper.
2. H2 headers in Report-Only → enforce.
3. H3 order edit/delete/fees via callables + audit log (Forge/Dax).
4. M3/M4 error surfacing and token handling – can ride along with Pixel's view moves.
5. M1 claims migration, M2 vendor private fields (Dax).
6. L-items cleanup.

Hold on moving auth/money logic out of `app.js` until H1 and H3 decisions are made; moving views that only render (Rides, Support, Catalog) is safe provided they use the fixed `esc()`.
