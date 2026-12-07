# mnd_web Admin Dashboard — QA Audit (read-only)

Author: Vera (QA) · Date: 2026-12-03 · Scope: `mnd_web/js/app.js` (9154 lines), `js/core/*`, `js/views/*`, `dashboard.html`, cross-checked against `mnd_customer/firestore.rules`, `firestore.indexes.json` and `functions/src` callables.
Method: static code review only. **No source files were modified and nothing was executed in a browser or the emulator**; every item below is "confirmed in code" unless it says *needs runtime check*.

---

## 1. Modularization status (router Phase 1–3)

**Phase 1 (hash router) — done.** `core/router.js` gives deep links (`#/orders`) and back/forward. Every route is registered in one loop in app.js (`Object.keys(titles).forEach(register → __legacyShowView)`), so **no view registers its own handler yet**. Bridge = `window.__legacyShowView` → `loadViewData(name)` → `loadViewDataInner` (one 100-line if-chain).
**Phase 2 (file split) — partial.** Cut-out files are classic scripts that read app.js internals through ~65 `window.*` aliases (app.js ~L1190-1290). Scripts load *after* app.js (`dashboard.html` L1757-1765).

| View | Where | Status |
|---|---|---|
| Dashboard | `views/dashboard.js` (704 ln) | migrated; data listeners (`startDashboardListeners`) still in app.js |
| Orders | `views/orders.js` (438) | migrated; edit/create **save handler** (`handleModalSave`) still in app.js L5428-5500 |
| Cash Flow | `views/cashflow.js` (274) | migrated, owns its listeners |
| PayHere | `views/payhereLog.js` (172) | migrated |
| Approvals | `views/approvals.js` + `shop-/job-/rider-approvals.js` | migrated (render only; approve/reject fns + loaders in app.js) |
| Rides | app.js `loadTrips/renderTrips` (~L1830, L2784) | **not migrated** |
| Payouts (vendor-payouts, shop-cash) | app.js ~L6740, ~L8000 | not migrated |
| Withdrawals, rider-cash | app.js ~L7340, ~L7680 | not migrated |
| Refunds | app.js ~L7480 | not migrated |
| Support, vendor-support | app.js ~L6880+ | not migrated |
| Catalog (products, banners, coupons, offers, shop-types) | app.js | not migrated |
| Fees / Plans (platform-fees, rider-plans, rider-subscriptions, ride-fares) | app.js ~L8560+ | not migrated |
| Vendors, riders, customers, ongoing-riders, jobs, ratings, help | app.js | not migrated |

Remaining: ~23 of 28 routes live in app.js. Risks for Pixel's next cuts:
- Moved code calls bare identifiers (`renderOrders()`, `renderApprovals()`, `renderDashboard()`) that resolve through `window`. If a view script 404s or throws at load, `loadViewDataInner` throws `ReferenceError`, which shows as an error state but with a cryptic message. No load-failure check exists.
- Cache-bust is a hand-edited `?v=dashboard-redesign-v31` on every script tag: forgetting to bump on one file serves stale code.
- `window.__legacyShowView` hard-codes teardown per view (`stopXListeners`) — a new module must register its teardown there (cashflow does via `window.stopCashFlowListeners`) or listeners leak.
- `window.db` is a getter (reassigned in `initFirebase`); modules must not cache `db` at load.

---

## 2. Prioritized backlog

### P0 — broken / data-integrity
1. **Ride fares view is unreachable and corrupts layout.** `dashboard.html` L1404: the `ride-fares` panel has **no opening `<section data-view="ride-fares" class="view" hidden>`**, but there is a closing `</section>` at L~1447. Result: nav "Ride fares" hides every view and shows nothing of its own; the orphan panel is outside any `.view` so it likely renders on *every* page, and the stray `</section>` unbalances the DOM for sections after it (Ratings, Fees, Plans, Help — *needs runtime check of how badly*). Fix: wrap L1404-1446 in the missing section tag.
2. **Order edit modal writes financial fields + status straight to Firestore** (app.js L5428-5455, rules `orders` L1314 `isAdmin()` = any field). Setting status to `delivered` here bypasses the server-authoritative `markOrderDelivered` (commit 8ba60d9a) — no cash ledger, commission, productCash or cashflow side effects — and silently edits `total/subtotal/commission` with `Number(x) || 0` (blank → 0). Also overwrites/deletes `riderId` but not `assignedRiderId`, so riders can still see/own the order. Needs: route status changes through callables, make money fields read-only (or audit-logged), validate.
3. **Hard order delete** (`orders.js` L420: `deleteOrder`) — one `confirm()`, no try/catch (rejection becomes an unhandled promise, no toast), destroys paid/refunded records that cashflow, refunds and PayHere log depend on. Restrict to test/unpaid orders or soft-delete.

### P1 — user-visible failures, wrong info
4. **Errors masquerade as empty states** in listener-based views: Refunds (L7500+), Vendor payouts (L6785), Withdrawals, Rider cash, Support — `onSnapshot` error callback does `cache.x = []; console.error(e)` with no toast. A permission-denied or missing/building index therefore shows "No refund requests waiting / No payout requests waiting" and a nav badge of 0 — admin believes the queue is empty while money is waiting. Needs: error banner + retry in these views (the comment says they suppress it because they also run on Dashboard; show it only when `currentView` equals the view).
5. **`ensureFirestoreAuth()` forces `getIdToken(true)` on every navigation and Refresh** (`firebase-boot.js` L31-42; called from `loadViewData`). Network round-trip per click (latency, token-endpoint quota), and errors are swallowed. Refresh only on a timer / on `permission-denied`.
6. **Silent catches hide permission/index failures**: 26× `catch (_) {}` in app.js, e.g. `loadVendors`/`loadJobs`/`loadRiders` pending-queue merge (L1747, L1774). If the pending query fails, Approvals silently drops pending rows past the 300/200 cap — exactly the case the merge exists for. Log + toast once.
7. **Orders/Trips fallback masks index problems**: `loadOrders/loadTrips/loadVendors…` do `orderBy().get()` then on *any* error retry unordered. A permission error then fails twice (fine), but a missing-index error returns unsorted, capped-200 data with no warning. Rides (`loadTrips`) has **no pagination at all** and caps at 200; the empty state says "No rides." even when a filter/cap hides rows.
8. **Fees: blank or invalid input saves 0** (`savePlatformFeesFromForm` L8591+: `Number(v) || 0`). Emptying "service charge %" or "price per km" silently sets 0 on a live pricing doc. Add required/NaN validation and a confirm diff. Dashboard listener also uses `Number(x) || default`, so an intentional `0` shows as the default (e.g. `minDeliveryFeeLkr`), and `emergencyFeeLkr` isn't mapped into `cache.platformFees` there.
9. **Approve rider is not idempotent** (`approveRider` L5821): always `set(merge)` `online:false, freeTrialClaimed:true, approvedAt` — re-approving an active rider kicks them offline and resets approvedAt. Guard on current status; also do it via callable (3-day trial grant is client-side).

### P2 — robustness / UX
10. Router: `decodeURIComponent` on a malformed hash throws before dispatch (white screen on `#/%E0`). No auth check in router (relies on bootstrap order) — OK today.
11. 67 native `confirm()/prompt()/alert()` calls: no styled confirm, not accessible, `alert()` used on modal save failure (L5420). Refund "Dismiss" uses prompt for a required reason.
12. Race on fast navigation: `__legacyShowView` doesn't cancel an in-flight `loadViewData`; A→B quickly lets A's load complete and call `renderA()` while B is visible (harmless to DOM, but wastes reads) and A's error toast/skeleton error can overwrite B's section state. Add a navigation token.
13. Listener start/stop: `startXListeners` calls `stopX()` first, good; but `refreshing` the Dashboard re-attaches ~25 live listeners (`startDashboardListeners`, many with `limit(200)`); heavy for reads. Consider caps/aggregates (cashflow already has `platform_daily_cashflow`).
14. `shop-cash` listener has **no orderBy/limit** (`productCashStatus == settled_to_shop`) — unbounded read growing with history (also the dashboard copy L1525).
15. Hard-coded Google Maps API key in app.js L62 — confirm it is HTTP-referrer-restricted.
16. Refund "Mark refunded"/"Dismiss": check for double-click (no button disable while callable runs).
17. Support/chat: threads capped at 200 by `lastMessageAt`; unread older threads fall off.

### P3 — polish / debt
18. app.js is a 9k-line IIFE with 343 functions; finish Phase 2/3 (see §1), replace `window.*` bridge with a small `MndApp` namespace.
19. Loading: skeleton overlay shown for all views, but listener views settle on first snapshot only; later errors never surface.
20. Inline styles (`style="width:auto"`), duplicated empty-state HTML per view, no shared table renderer; `help` view duplicates README setup text.
21. `titles` map and `data-nav` buttons are maintained separately — add a startup self-check that each route has a `data-view` section (would have caught #1).

### Firestore rules / index cross-check
- All admin reads/writes in app.js map to collections with `isAdmin()` allow rules (customers, vendors, riders, orders, trips, jobs, banners, coupons, offers, shop_*, grocery_aisles, platform_config, platform_daily_cashflow, rider_plan_purchases, store_ratings, support_threads, vendor_support_threads, cash_ledger). **No missing-rule mismatch found.**
- Collection-group queries (`withdrawals`, `payouts`, `cash_settlements`) have both a `/{path=**}/…` read rule and a COLLECTION_GROUP index (`status`,`createdAt|requestedAt`) → OK.
- Index present: orders `refundRequestStatus + refundRequestedAt`, `productCashStatus + deliveredAt`, `status + createdAt`; jobs `status+createdAt`; store_ratings. **Not covered by `firestore.indexes.json` (needs runtime check / rely on single-field auto-index):** `orders.where(productCashStatus==…)` alone is fine; `store_ratings.orderBy(createdAt)` fine; `rider_plan_purchases.where(status==…)` fine; `riders.where(status==pending)` fine. Realistic remaining risk: indexes deployed? — verify with `firebase firestore:indexes` against the project, since errors are swallowed (#4).
- `isAdmin()` resolves via `customers/{uid}.role` (fallback `vendors/{uid}.role`): an admin whose role doc is only in another collection works, but a missing/misspelled role gives `permission-denied` on every query while `assertAdmin` in boot may have passed — check both use the same source.
- `ride_fare_config` admin writes go through `validRideFareConfigDoc()` — the Ride fares save may be denied if the form shape drifts from the rule (*needs runtime check*, and view is currently unreachable, #1).
- All callables referenced by the web (`adminApproveOrderRefund`, `adminDismissOrderRefundRequest`, `adminMarkOrderRefundedManually`, `adminSettleRiderWithdrawal`, `adminSettleVendorPayout`, `adminApprove/RejectRiderPlanPurchase`, `approve/rejectJobPost`) exist in `functions/src`; client region `asia-south1` matches.

---

## 3. Per-view findings (concise)

| View | Loading / empty / error | Gaps |
|---|---|---|
| Dashboard | skeleton + coalesced re-render (150ms); partial-failure listeners not surfaced | #13, heavy listener fan-out; fee mapping #8 |
| Orders | paginated (`loadOrdersPage`); empty state present | #2, #3; status filter + pager — check pager after delete/edit |
| Rides | empty "No rides." ; no pager; cancel via button | #7; no detail of payment state for unpaid completed trips (backend sweeps them) |
| Cash Flow | own listeners, charts via `MndCharts` | depends on `platform_daily_cashflow` backfill; empty days vs failure indistinguishable |
| PayHere | one-shot derived log | not realtime; read-only |
| Approvals | tabs, instant switch | #6 (pending merge), #9 |
| Payouts / Withdrawals / Shop cash | realtime, empty state | #4, #14; "Mark paid" has no in-flight disable |
| Refunds | realtime, 3 actions | #4, #11, #16 |
| Support | realtime threads | #17 |
| Catalog | one-shot loaders w/ fallback | silent fallback #7; image enrichment N+1 (`enrichProductsWithDisplayImages`) *needs runtime check* |
| Fees / Plans | forms | #8, plans/rider-subscriptions pending badge only realtime from Dashboard |
| Ride fares | **unreachable** | #1 |

---

## 4. Smoke checklist (Pixel — run after each modularization step)

Setup: hosting/emulator, admin login with `role: admin`; open DevTools console (must stay free of `ReferenceError`/`permission-denied`/index errors). Hard-reload each time (cache-bust `?v=` bumped).

**Global**
- [ ] Login → lands on `#/dashboard`; non-admin account is signed out with message.
- [ ] Deep link `#/orders` after reload opens Orders; `#/nope` shows "Unknown page" toast + Dashboard; browser Back/Forward switch views.
- [ ] Click every sidebar item once: exactly one `section[data-view]` visible, page title matches, nav `aria-current` correct, skeleton clears, no console error. **Ride fares must show its own panel and only there.**
- [ ] Top "Refresh" works on current view; "Last sync" updates.
- [ ] Leave Dashboard/Support/Refunds/Withdrawals/Payouts/Cash Flow → listeners stop (Firestore network tab: no further `Listen` traffic for them).
- [ ] Rapid nav A→B→A: final view correct, no stuck skeleton.

**Dashboard** — KPI tiles populate; charts render; "needs action" and ongoing rides lists; quick-action links jump to correct routes; badges (approvals, refunds, withdrawals, payouts, support) match counts in their views.

**Orders** — list + pager next/prev; filters (status/search); details modal; edit saves (verify: status change, totals); assign-rider modal lists online riders and assigns; create-order modal validation; delete (confirm + success/failure toast); list refreshes after each.

**Rides** — list, status filter, search, cancel ride, trip details modal; empty state with an impossible search.

**Cash Flow** — hero + charts load, date range switch, empty-range message, pending withdrawals/payouts figures match Withdrawals/Payouts views.

**PayHere** — log loads, filters, amounts/status match an order known to be paid; empty state.

**Approvals** — tabs Shop/Job/Rider switch instantly with counts; approve + reject one test item each (via test data); pending badge decrements; row-open modals.

**Payouts** (vendor-payouts, shop-cash, withdrawals, rider-cash) — pending list renders; "Mark paid"/Reject calls callable and row disappears; temporarily deny access (rules) → an **error** (not "no payouts") should show (currently fails, #4).

**Refunds** — pending list; Refund via gateway (sandbox) / Mark refunded / Dismiss (reason required); row leaves queue; badge updates.

**Support** — thread list, open thread, reply, status toggle, unread badge clears; vendor-support same.

**Catalog** — products (search, edit, image shown), banners, coupons, offers (approve/reject), shop types/categories/aisles add + seed.

**Fees / Plans** — Fees load current values; change one value, save, reload, value persists; blank field behaviour (expect validation — currently saves 0, #8); monthly invoice month picker loads; Rider plans save/reset; Rider subscriptions approve/reject; Ride fares load/save/reset.

---

## 5. Not verified
No browser/emulator run; layout impact of the broken section (#1), index deployment state, and callable behavior were not exercised. Findings #2, #3, #8 are confirmed by reading the code and rules; severity of #1 DOM effect should be confirmed visually first.
