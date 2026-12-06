/**
 * BRUM Admin — Bento Dashboard view (Light & Dark dual-theme).
 *
 * Depends on globals exposed by app.js: cache, escapeHtml, fmtMoney, fmtTs,
 * badgeClass, statusLabel, missedByShopBadge, orderMissedByShop,
 * orderDisplayNumber, shopDisplayName, vendorIsPending, countPendingVendors,
 * countPendingJobs, countPendingRiders, updateAllApprovalBadges,
 * riderIsOnline, riderIsApproved, riderCashInHand, riderDisplayName,
 * riderById, tripPickupDropoff, customerDisplayName, compactText,
 * countUnreadSupportThreads, countUnreadVendorSupportThreads,
 * openOrderDetails, openAssignRiderModal, openVendorModal,
 * openRiderDetailView, toast, ACTIVE_TRIP_STATUSES — also
 * window.MndCharts and window.MndRouter.
 */
(function () {
  let dashboardChartRangeDays = 7;
  let bentoFlowMode = "orders"; // "orders" | "rides" | "fees"
  let bentoCompareMode = "volume"; // "volume" | "money"

  function tsToDate(val) {
    if (!val) return null;
    if (typeof val.toDate === "function") return val.toDate();
    if (val.seconds != null) return new Date(val.seconds * 1000);
    return null;
  }

  function agoLabel(date) {
    if (!date) return "—";
    const ms = Date.now() - date.getTime();
    if (ms < 60000) return "just now";
    const totalMin = Math.floor(ms / 60000);
    if (totalMin < 60) return `${totalMin} min`;
    const h = Math.floor(totalMin / 60);
    const m = totalMin % 60;
    return `${h}h ${m}m`;
  }

  function setText(id, val) {
    const el = document.getElementById(id);
    if (el) el.textContent = String(val);
  }

  function setDelta(id, diff, suffix) {
    const el = document.getElementById(id);
    if (!el) return;
    const arrow = diff > 0 ? "▲" : diff < 0 ? "▼" : "—";
    el.textContent = `${arrow} ${Math.abs(diff)} ${suffix}`;
    el.className = `stat-card__delta ${diff > 0 ? "is-ok" : diff < 0 ? "is-warn" : ""}`;
  }

  function compactMoney(v) {
    const n = Number(v) || 0;
    const abs = Math.abs(n);
    if (abs >= 1_000_000) return `LKR ${(n / 1_000_000).toFixed(1)}M`;
    if (abs >= 1_000) return `LKR ${(n / 1_000).toFixed(1)}k`;
    return `LKR ${Math.round(n)}`;
  }

  function goNav(el) {
    window.MndRouter.navigate(el.getAttribute("data-go-nav"));
    const tab = el.getAttribute("data-go-tab");
    if (tab && window.setApprovalsTab) window.setApprovalsTab(tab);
  }

  function bindGoNav(container) {
    if (!container) return;
    container.querySelectorAll("[data-go-nav]").forEach((el) => {
      if (el.tagName !== "BUTTON") {
        el.setAttribute("role", "button");
        el.setAttribute("tabindex", "0");
        el.addEventListener("keydown", (e) => {
          if (e.key === "Enter" || e.key === " ") {
            e.preventDefault();
            goNav(el);
          }
        });
      }
      el.addEventListener("click", () => goNav(el));
    });
  }

  function bucketByDay(items, days, dateField) {
    const now = new Date();
    const daysArr = [];
    for (let i = days - 1; i >= 0; i--) {
      const d = new Date(now);
      d.setDate(d.getDate() - i);
      d.setHours(0, 0, 0, 0);
      daysArr.push(d);
    }
    const counts = daysArr.map(() => 0);
    items.forEach((it) => {
      const d = tsToDate(it[dateField]);
      if (!d) return;
      for (let i = 0; i < daysArr.length; i++) {
        const dayEnd = new Date(daysArr[i]);
        dayEnd.setDate(dayEnd.getDate() + 1);
        if (d >= daysArr[i] && d < dayEnd) {
          counts[i]++;
          break;
        }
      }
    });
    return daysArr.map((d, i) => ({
      label: days <= 10
        ? d.toLocaleDateString(undefined, { weekday: "short" }).toUpperCase()
        : d.toLocaleDateString(undefined, { month: "short", day: "numeric" }),
      value: counts[i],
    }));
  }

  function bucketByDaySum(items, days, dateField, valueFn) {
    const now = new Date();
    const daysArr = [];
    for (let i = days - 1; i >= 0; i--) {
      const d = new Date(now);
      d.setDate(d.getDate() - i);
      d.setHours(0, 0, 0, 0);
      daysArr.push(d);
    }
    const sums = daysArr.map(() => 0);
    items.forEach((it) => {
      const raw = typeof dateField === "function" ? dateField(it) : it[dateField];
      const d = tsToDate(raw);
      if (!d) return;
      for (let i = 0; i < daysArr.length; i++) {
        const dayEnd = new Date(daysArr[i]);
        dayEnd.setDate(dayEnd.getDate() + 1);
        if (d >= daysArr[i] && d < dayEnd) {
          sums[i] += Number(valueFn(it)) || 0;
          break;
        }
      }
    });
    return daysArr.map((d, i) => ({
      label: days <= 10
        ? d.toLocaleDateString(undefined, { weekday: "short" }).toUpperCase()
        : d.toLocaleDateString(undefined, { month: "short", day: "numeric" }),
      value: sums[i],
    }));
  }

  function renderDashboard() {
    // Each widget renders in isolation: one throwing (missing node, odd
    // doc shape) must not freeze every widget after it on live updates.
    const safe = (fn) => {
      try {
        fn();
      } catch (e) {
        console.error("[dashboard]", fn.name || "widget", e);
      }
    };
    [
      renderDashboardStatTiles,
      renderBentoQueues,
      renderBentoFlowBar,
      renderBentoSplit,
      renderDashboardOrdersVsRidesChart,
      renderDashboardIncomeVsOutgoings,
      renderBentoGrouped,
      renderBentoRadar,
      renderBentoBreakdown,
      renderDashboardNeedsAction,
      function renderOngoing() {
        const ongoingRides = (cache.trips || []).filter((t) =>
          ACTIVE_TRIP_STATUSES.includes(String(t.status || "").toLowerCase())
        );
        renderDashboardOngoingRides(ongoingRides);
      },
      renderDashboardRidersOnline,
      renderDashboardOrdersNeedingEyes,
      renderDashboardMoneyQueue,
      renderDashboardTopShops,
      renderDashboardLowRatingsReports,
      renderDashboardCatalogGrowth,
      updateAllApprovalBadges,
    ].forEach(safe);
    const live = document.getElementById("dash-live-badge");
    if (live) {
      live.classList.remove("is-tick");
      void live.offsetWidth;
      live.classList.add("is-tick");
      const t = live.querySelector(".dash-live-time");
      if (t) t.textContent = "updated " + new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit", second: "2-digit" });
    }
  }

  // Time-based bits ("today", "x min ago", stale orders) drift even when
  // Firestore is quiet, so re-render every 30s while the dashboard is open.
  setInterval(() => {
    if (document.hidden) return;
    const sec = document.querySelector('[data-view="dashboard"]');
    if (sec && !sec.hidden && sec.offsetParent !== null) renderDashboard();
  }, 30000);

  // ---------------------------------------------------------------------
  // Hero card + Stat tiles
  // ---------------------------------------------------------------------
  function renderDashboardStatTiles() {
    const now = new Date();
    const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const yestStart = new Date(todayStart);
    yestStart.setDate(yestStart.getDate() - 1);

    const ordersToday = cache.orders.filter((o) => {
      const d = tsToDate(o.createdAt);
      return d && d >= todayStart;
    }).length;
    const ordersYesterday = cache.orders.filter((o) => {
      const d = tsToDate(o.createdAt);
      return d && d >= yestStart && d < todayStart;
    }).length;
    const ridesToday = (cache.trips || []).filter((t) => {
      const d = tsToDate(t.createdAt);
      return d && d >= todayStart;
    }).length;
    const ridesYesterday = (cache.trips || []).filter((t) => {
      const d = tsToDate(t.createdAt);
      return d && d >= yestStart && d < todayStart;
    }).length;

    const delivered = cache.orders.filter((o) => String(o.status || "").toLowerCase() === "delivered");
    const deliveredRevenue = delivered.reduce((s, o) => s + (Number(o.total) || 0), 0);

    const monthStart = new Date(now.getFullYear(), now.getMonth(), 1);
    const orderFeesMonth = delivered
      .filter((o) => {
        const d = tsToDate(o.createdAt);
        return d && d >= monthStart;
      })
      .reduce((s, o) => s + (Number(o.orderCommissionLkr) || 0), 0);
    const completedTripsMonth = (cache.trips || []).filter((t) => {
      const d = tsToDate(t.createdAt);
      return String(t.status || "").toLowerCase() === "completed" && d && d >= monthStart;
    }).length;
    const rideRate = Number((cache.platformFees || {}).rideCommissionLkr) || 0;
    const platformFeesMonth = orderFeesMonth + completedTripsMonth * rideRate;

    const approvedRiders = (cache.riders || []).filter((r) => riderIsApproved(r));
    const onlineRiders = (cache.riders || []).filter((r) => riderIsOnline(r));
    const fleetPct = approvedRiders.length ? Math.round((onlineRiders.length / approvedRiders.length) * 100) : 0;

    const cancelled = cache.orders.filter((o) => String(o.status || "").toLowerCase() === "cancelled").length;
    const cancelRate = cache.orders.length ? Math.round((cancelled / cache.orders.length) * 1000) / 10 : 0;
    const CANCEL_TARGET = 5;

    setText("stat-orders-today", ordersToday);
    setDelta("stat-orders-today-delta", ordersToday - ordersYesterday, "vs yest");
    setText("stat-rides-today", ridesToday);
    setDelta("stat-rides-today-delta", ridesToday - ridesYesterday, "vs yest");
    setText("stat-delivered-revenue", fmtMoney(deliveredRevenue));
    setText("stat-platform-fees-month", fmtMoney(platformFeesMonth));
    setText("stat-riders-online-frac", `${onlineRiders.length} / ${approvedRiders.length}`);
    setText("stat-riders-online-pct", `${fleetPct}% of fleet`);
    setText("stat-cancel-rate", `${cancelRate}%`);

    const hint = document.getElementById("stat-cancel-rate-hint");
    if (hint) {
      if (cancelRate > CANCEL_TARGET) {
        hint.textContent = `above ${CANCEL_TARGET}% target`;
        hint.className = "stat-card__delta is-warn";
      } else {
        hint.textContent = `within ${CANCEL_TARGET}% target`;
        hint.className = "stat-card__delta is-ok";
      }
    }

    const diffOrders = ordersToday - ordersYesterday;
    const sign = diffOrders >= 0 ? "+" : "";
    setText("bento-hero-change", `Today: ${ordersToday} orders (${sign}${diffOrders})`);

    if (window.MndCharts) {
      const gaugeEl = document.getElementById("hero-fleet-gauge");
      if (gaugeEl) {
        window.MndCharts.renderRadialGauge(gaugeEl, fleetPct, {
          id: "hero-fleet",
          label: "Fleet Online",
          size: 58,
          stroke: 5.5,
        });
      }
      const sparkEl = document.getElementById("bento-hero-sparkline");
      if (sparkEl) {
        const sparkPoints = bucketByDaySum(delivered, 7, "createdAt", (o) => Number(o.total) || 0);
        window.MndCharts.renderLineChart(sparkEl, sparkPoints, {
          id: "hero-spark",
          title: "7-day delivered revenue trend",
          height: 64,
          width: 240,
          color: "#18e0d8",
          hideGrid: true,
          hideLabels: true,
        });
      }
    }
  }

  // ---------------------------------------------------------------------
  // Left Bottom: Action Queues Progress Card (matches "Goals")
  // ---------------------------------------------------------------------
  function renderBentoQueues() {
    const listEl = document.getElementById("bento-queues-list");
    if (!listEl) return;

    const shopsPending = countPendingVendors();
    const shopsTotal = Math.max(1, (cache.vendors || []).length);
    const shopsPct = Math.max(0, Math.round(((shopsTotal - shopsPending) / shopsTotal) * 100));

    const ridersPending = countPendingRiders();
    const ridersTotal = Math.max(1, (cache.riders || []).length);
    const ridersPct = Math.max(0, Math.round(((ridersTotal - ridersPending) / ridersTotal) * 100));

    const withdrawalsPending = (cache.withdrawals || []).filter((w) => String(w.status || "").toLowerCase() === "pending").length;
    const withdrawalsTotal = Math.max(1, (cache.withdrawals || []).length);
    const withdrawalsPct = Math.max(0, Math.round(((withdrawalsTotal - withdrawalsPending) / withdrawalsTotal) * 100));

    const openOrders = cache.orders.filter((o) => {
      const s = String(o.status || "").toLowerCase();
      return s !== "delivered" && s !== "cancelled";
    }).length;
    const ordersTotal = Math.max(1, cache.orders.length);
    const ordersPct = Math.max(0, Math.round(((ordersTotal - openOrders) / ordersTotal) * 100));

    const totalPending = shopsPending + ridersPending + withdrawalsPending + openOrders;
    const avgHealth = Math.round((shopsPct + ridersPct + withdrawalsPct + ordersPct) / 4);

    setText("bento-queues-summary", `${totalPending} waiting`);
    setText("bento-queues-pct", `${avgHealth}%`);
    const bar = document.getElementById("bento-queues-bar");
    if (bar) bar.style.width = `${avgHealth}%`;

    const rows = [
      {
        name: "Shops",
        detail: `${shopsPending} pending`,
        pct: shopsPct,
        nav: "approvals",
        tab: "shop",
        icon: "🏪",
      },
      {
        name: "Riders",
        detail: `${ridersPending} pending`,
        pct: ridersPct,
        nav: "approvals",
        tab: "rider",
        icon: "🛵",
      },
      {
        name: "Payouts",
        detail: `${withdrawalsPending} queued`,
        pct: withdrawalsPct,
        nav: "withdrawals",
        icon: "💳",
      },
      {
        name: "Orders",
        detail: `${openOrders} active`,
        pct: ordersPct,
        nav: "orders",
        icon: "📦",
      },
    ];

    listEl.innerHTML = rows
      .map(
        (r) => `
      <button type="button" class="bento-queue-item" data-go-nav="${escapeHtml(r.nav)}"${r.tab ? ` data-go-tab="${escapeHtml(r.tab)}"` : ""}>
        <div class="bento-queue-icon" aria-hidden="true">${r.icon}</div>
        <div class="bento-queue-main">
          <div class="bento-queue-row">
            <span class="bento-queue-name">${escapeHtml(r.name)}</span>
            <span class="bento-queue-count">${escapeHtml(r.detail)}</span>
          </div>
          <div class="bento-progress-track">
            <div class="bento-progress-fill" style="width:${r.pct}%"></div>
          </div>
        </div>
        <span class="bento-queue-pct">${r.pct}%</span>
      </button>`
      )
      .join("");
    bindGoNav(listEl);
  }

  // ---------------------------------------------------------------------
  // Center Top: Peak-highlighted Bar Chart (matches "Inflow")
  // ---------------------------------------------------------------------
  function renderBentoFlowBar() {
    const el = document.getElementById("bento-flow-bar-chart");
    if (!el || !window.MndCharts) return;

    const days = Math.min(14, dashboardChartRangeDays);
    let points = [];
    let totalLabel = "0";
    let formatter = (v) => String(Math.round(v));

    if (bentoFlowMode === "rides") {
      points = bucketByDay(cache.trips || [], days, "createdAt");
      const sum = points.reduce((s, p) => s + p.value, 0);
      totalLabel = `${sum} rides`;
    } else if (bentoFlowMode === "fees") {
      const rideRate = Number((cache.platformFees || {}).rideCommissionLkr) || 0;
      const orderFees = bucketByDaySum(cache.orders, days, "createdAt", (o) => Number(o.orderCommissionLkr) || 0);
      const completedTrips = (cache.trips || []).filter((t) => String(t.status || "").toLowerCase() === "completed");
      const rideFees = bucketByDaySum(completedTrips, days, "createdAt", () => rideRate);
      points = orderFees.map((p, i) => ({ label: p.label, value: p.value + rideFees[i].value }));
      const sum = points.reduce((s, p) => s + p.value, 0);
      totalLabel = fmtMoney(sum);
      formatter = compactMoney;
    } else {
      points = bucketByDay(cache.orders, days, "createdAt");
      const sum = points.reduce((s, p) => s + p.value, 0);
      totalLabel = `${sum} orders`;
    }

    setText("bento-flow-total", totalLabel);
    window.MndCharts.renderBarChart(el, points, {
      id: "bento-flow-bar",
      title: `Daily ${bentoFlowMode} (${days}d)`,
      height: 162,
      valueFormatter: formatter,
    });
  }

  document.getElementById("bento-flow-tabs")?.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-flow-mode]");
    if (!btn) return;
    bentoFlowMode = btn.getAttribute("data-flow-mode") || "orders";
    document.querySelectorAll("#bento-flow-tabs button").forEach((b) => {
      b.classList.toggle("active", b === btn);
    });
    renderBentoFlowBar();
  });

  // ---------------------------------------------------------------------
  // Center Middle: Split Donut & Inflow/Outflow Ratio Card (matches "Budget")
  // ---------------------------------------------------------------------
  function renderBentoSplit() {
    const donutEl = document.getElementById("bento-split-donut");
    const legendEl = document.getElementById("bento-split-legend");
    if (!donutEl || !legendEl || !window.MndCharts) return;

    const rideRate = Number((cache.platformFees || {}).rideCommissionLkr) || 0;
    const orderFees = cache.orders.reduce((s, o) => s + (Number(o.orderCommissionLkr) || 0), 0);
    const completedTrips = (cache.trips || []).filter((t) => String(t.status || "").toLowerCase() === "completed").length;
    const rideFees = completedTrips * rideRate;
    const withdrawals = (cache.withdrawals || []).reduce((s, w) => s + (Number(w.amountLkr) || 0), 0);
    const payouts = (cache.vendorPayouts || []).reduce((s, p) => s + (Number(p.amountLkr) || 0), 0);

    const inflow = orderFees + rideFees;
    const outflow = withdrawals + payouts;
    const combined = Math.max(1, inflow + outflow);
    const inflowPct = Math.round((inflow / combined) * 100);
    const outflowPct = 100 - inflowPct;

    setText("bento-ratio-inflow-pct", `${inflowPct}%`);
    setText("bento-ratio-outflow-pct", `${outflowPct}%`);
    const inBar = document.getElementById("bento-ratio-inflow-bar");
    const outBar = document.getElementById("bento-ratio-outflow-bar");
    if (inBar) inBar.style.width = `${inflowPct}%`;
    if (outBar) outBar.style.width = `${outflowPct}%`;

    const items = [
      { label: "Order fees", value: orderFees, color: "var(--cyan)" },
      { label: "Ride fees", value: rideFees, color: "#38bdf8" },
      { label: "Withdrawals", value: withdrawals, color: "var(--indigo)" },
      { label: "Shop payouts", value: payouts, color: "var(--bar-muted)" },
    ];

    window.MndCharts.renderDonutChart(donutEl, items, {
      id: "bento-split-donut-svg",
      title: "Income vs Outflow split",
      size: 132,
      thickness: 17,
      centerValue: compactMoney(inflow),
      centerLabel: "Income",
      centerFontSize: 13,
    });

    legendEl.innerHTML = items
      .map((it) => {
        const pct = combined > 0 ? Math.round((it.value / combined) * 100) : 0;
        return `
        <div class="bento-mini-item">
          <span class="bento-mini-item__left"><span class="bento-dot" style="background:${it.color}"></span>${escapeHtml(it.label)}</span>
          <span>${pct}% · <strong>${escapeHtml(compactMoney(it.value))}</strong></span>
        </div>`;
      })
      .join("");
  }

  // ---------------------------------------------------------------------
  // Center Bottom Left: Compare Trends (Orders/Rides vs Income/Outgoings)
  // ---------------------------------------------------------------------
  function syncCompareVisibility() {
    const volEl = document.getElementById("dashboard-orders-rides-chart");
    const cashEl = document.getElementById("dashboard-income-outgoings-chart");
    if (volEl) volEl.hidden = bentoCompareMode !== "volume";
    if (cashEl) cashEl.hidden = bentoCompareMode !== "money";
    document.querySelectorAll("#bento-compare-toggles [data-compare-mode]").forEach((btn) => {
      const on = btn.getAttribute("data-compare-mode") === bentoCompareMode;
      btn.classList.toggle("is-on", on);
      btn.classList.toggle("active", on);
    });
  }

  document.getElementById("bento-compare-toggles")?.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-compare-mode]");
    if (!btn) return;
    bentoCompareMode = btn.getAttribute("data-compare-mode") || "volume";
    syncCompareVisibility();
  });

  function renderDashboardOrdersVsRidesChart() {
    const el = document.getElementById("dashboard-orders-rides-chart");
    if (!el || !window.MndCharts) return;
    const days = dashboardChartRangeDays;
    const label = document.getElementById("dashboard-chart-range-label");
    if (label) label.textContent = String(days);
    const orderPoints = bucketByDay(cache.orders, days, "createdAt");
    const ridePoints = bucketByDay(cache.trips || [], days, "createdAt");
    window.MndCharts.renderMultiLineChart(
      el,
      [
        { name: "Orders", color: "var(--cyan)", points: orderPoints },
        { name: "Rides", color: "var(--indigo)", points: ridePoints },
      ],
      {
        id: "dashboard-orders-rides",
        title: `Orders vs rides — last ${days} days`,
        desc: "Count of orders and rides created each day, from the most recently loaded records.",
        xLabel: "Date",
        yLabel: "Count",
        height: 155,
      }
    );
    document.querySelectorAll("#dashboard-chart-range button").forEach((btn) => {
      btn.classList.toggle("active", Number(btn.getAttribute("data-range")) === days);
    });
    syncCompareVisibility();
  }

  function renderDashboardIncomeVsOutgoings() {
    const el = document.getElementById("dashboard-income-outgoings-chart");
    if (!el || !window.MndCharts) return;
    const days = dashboardChartRangeDays;
    const label = document.getElementById("dashboard-money-range-label");
    if (label) label.textContent = String(days);

    const rideRate = Number((cache.platformFees || {}).rideCommissionLkr) || 0;
    const orderIncome = bucketByDaySum(cache.orders, days, "createdAt", (o) => Number(o.orderCommissionLkr) || 0);
    const completedTrips = (cache.trips || []).filter((t) => String(t.status || "").toLowerCase() === "completed");
    const rideIncome = bucketByDaySum(completedTrips, days, "createdAt", () => rideRate);
    const incomePoints = orderIncome.map((p, i) => ({ label: p.label, value: p.value + rideIncome[i].value }));

    const withdrawalOut = bucketByDaySum(
      cache.withdrawals || [],
      days,
      (w) => w.processedAt || w.createdAt,
      (w) => Number(w.amountLkr) || 0
    );
    const payoutOut = bucketByDaySum(
      cache.vendorPayouts || [],
      days,
      (p) => p.processedAt || p.createdAt,
      (p) => Number(p.amountLkr) || 0
    );
    const productCashOut = bucketByDaySum(
      cache.productCashSettledToShop || [],
      days,
      (o) => o.productCashSettledAt || o.deliveredAt || o.createdAt,
      (o) => Number(o.productCashLkr) || 0
    );
    const outgoingPoints = withdrawalOut.map((p, i) => ({
      label: p.label,
      value: p.value + payoutOut[i].value + productCashOut[i].value,
    }));

    window.MndCharts.renderMultiLineChart(
      el,
      [
        { name: "Income", color: "var(--cyan)", points: incomePoints },
        { name: "Outgoings", color: "var(--indigo)", points: outgoingPoints },
      ],
      {
        id: "dashboard-income-outgoings",
        title: `Income vs outgoings — last ${days} days`,
        desc: "Platform commission earned vs rider/vendor payout amounts paid or still pending, by day.",
        xLabel: "Date",
        yLabel: "LKR",
        height: 155,
        valueFormatter: (v) => fmtMoney(v),
      }
    );
  }

  // ---------------------------------------------------------------------
  // Center Bottom Right: Period Comparison (matches "Annual Plans")
  // ---------------------------------------------------------------------
  function renderBentoGrouped() {
    const el = document.getElementById("bento-grouped-chart");
    if (!el || !window.MndCharts) return;

    const now = Date.now();
    const dayMs = 24 * 60 * 60 * 1000;
    const countWindow = (arr, startDaysAgo, endDaysAgo) =>
      arr.filter((it) => {
        const d = tsToDate(it.createdAt);
        if (!d) return false;
        const ageDays = (now - d.getTime()) / dayMs;
        return ageDays >= endDaysAgo && ageDays < startDaysAgo;
      }).length;

    const ordPrev = countWindow(cache.orders, 14, 7);
    const ordCurr = countWindow(cache.orders, 7, 0);
    const ridePrev = countWindow(cache.trips || [], 14, 7);
    const rideCurr = countWindow(cache.trips || [], 7, 0);
    const totalCurr = ordCurr + rideCurr;

    const groups = [
      {
        label: "Prev 7d",
        bars: [
          { name: "Orders", value: ordPrev },
          { name: "Rides", value: ridePrev },
        ],
      },
      {
        label: "This 7d",
        active: true,
        bars: [
          { name: "Orders", value: ordCurr },
          { name: "Rides", value: rideCurr, highlight: true },
        ],
      },
      {
        label: "Target",
        bars: [
          { name: "Orders", value: Math.max(10, Math.round(ordCurr * 1.15)) },
          { name: "Rides", value: Math.max(10, Math.round(rideCurr * 1.15)) },
        ],
      },
    ];

    window.MndCharts.renderGroupedBarChart(el, groups, {
      id: "bento-period-grouped",
      title: "Orders & Rides: Previous 7d vs Current 7d",
      peakLabel: `${totalCurr}`,
      height: 145,
    });
  }

  // ---------------------------------------------------------------------
  // Right Top: Structure Radar Chart
  // ---------------------------------------------------------------------
  function renderBentoRadar() {
    const el = document.getElementById("bento-structure-radar");
    if (!el || !window.MndCharts) return;

    const ordersCount = cache.orders.length;
    const ridesCount = (cache.trips || []).length;
    const activeShops = (cache.vendors || []).filter((v) => v.active === true).length;
    const approvedRiders = (cache.riders || []).filter((r) => riderIsApproved(r)).length;
    const jobsCount = (cache.jobs || []).length;

    const peak = Math.max(10, ordersCount, ridesCount, activeShops, approvedRiders, jobsCount);
    window.MndCharts.renderRadarChart(
      el,
      [
        { label: "Orders", value: ordersCount, max: peak },
        { label: "Rides", value: ridesCount, max: peak },
        { label: "Shops", value: activeShops, max: peak },
        { label: "Riders", value: approvedRiders, max: peak },
        { label: "Jobs", value: jobsCount, max: peak },
      ],
      { id: "bento-structure", title: "Platform structure mix", size: 210 }
    );
  }

  // ---------------------------------------------------------------------
  // Right Bottom: Breakdown Donut + Legend (matches "Costs")
  // ---------------------------------------------------------------------
  function renderBentoBreakdown() {
    const donutEl = document.getElementById("bento-costs-donut");
    const legendEl = document.getElementById("bento-costs-legend");
    if (!donutEl || !legendEl || !window.MndCharts) return;

    const cashRidersSum = (cache.cashRiders || []).reduce((s, r) => s + riderCashInHand(r), 0);
    const withdrawalsSum = (cache.withdrawals || []).reduce((s, w) => s + (Number(w.amountLkr) || 0), 0);
    const payoutsSum = (cache.vendorPayouts || []).reduce((s, p) => s + (Number(p.amountLkr) || 0), 0);
    const delivered = cache.orders.filter((o) => String(o.status || "").toLowerCase() === "delivered");
    const orderFees = delivered.reduce((s, o) => s + (Number(o.orderCommissionLkr) || 0), 0);
    const rideRate = Number((cache.platformFees || {}).rideCommissionLkr) || 0;
    const rideFees =
      (cache.trips || []).filter((t) => String(t.status || "").toLowerCase() === "completed").length * rideRate;

    const items = [
      { label: "Order fees", value: orderFees, color: "var(--cyan)" },
      { label: "Ride fees", value: rideFees, color: "#38bdf8" },
      { label: "Rider cash", value: cashRidersSum, color: "var(--indigo)" },
      { label: "Withdrawals", value: withdrawalsSum, color: "#2d5a7b" },
      { label: "Shop payouts", value: payoutsSum, color: "#64748b" },
    ];
    const total = items.reduce((s, x) => s + x.value, 0);

    window.MndCharts.renderDonutChart(donutEl, items, {
      id: "bento-costs-donut-svg",
      title: "Platform fees and float breakdown",
      size: 162,
      thickness: 22,
      centerValue: compactMoney(total),
      centerLabel: "Total",
      centerFontSize: 15,
    });

    legendEl.innerHTML = items
      .map((it) => {
        const pct = total > 0 ? Math.round((it.value / total) * 100) : 0;
        return `
        <div class="bento-costs-row">
          <span class="bento-costs-row__name"><span class="bento-dot" style="background:${it.color}"></span>${escapeHtml(it.label)}</span>
          <span class="bento-costs-row__pct">${pct}%</span>
          <span class="bento-costs-row__val">${escapeHtml(compactMoney(it.value))}</span>
        </div>`;
      })
      .join("");
  }

  function setRangeDays(days) {
    dashboardChartRangeDays = Number(days) || 7;
    document.querySelectorAll("#shell-period-pills .period-pill").forEach((p) => {
      p.classList.toggle("active", Number(p.getAttribute("data-period-days")) === dashboardChartRangeDays);
    });
    renderBentoFlowBar();
    renderDashboardOrdersVsRidesChart();
    renderDashboardIncomeVsOutgoings();
  }

  document.getElementById("dashboard-chart-range")?.addEventListener("click", (e) => {
    const btn = e.target.closest("button[data-range]");
    if (!btn) return;
    setRangeDays(Number(btn.getAttribute("data-range")) || 7);
  });

  // ---------------------------------------------------------------------
  // Needs action now (preserved below Bento grid)
  // ---------------------------------------------------------------------
  function renderDashboardNeedsAction() {
    const el = document.getElementById("dashboard-needs-action");
    const empty = document.getElementById("dashboard-needs-action-empty");
    if (!el) return;
    const shops = countPendingVendors();
    const jobs = countPendingJobs();
    const riders = countPendingRiders();
    const withdrawals = cache.withdrawals || [];
    const withdrawalsSum = withdrawals.reduce((s, w) => s + (Number(w.amountLkr) || 0), 0);
    const missedOrders = cache.orders.filter((o) => orderMissedByShop(o)).length;

    const tiles = [
      { label: "Shop approvals", n: shops, value: String(shops), action: "Review", nav: "approvals", tab: "shop" },
      { label: "Rider approvals", n: riders, value: String(riders), action: "Review", nav: "approvals", tab: "rider" },
      { label: "Job approvals", n: jobs, value: String(jobs), action: "Review", nav: "approvals", tab: "job" },
      { label: "Withdrawals", n: withdrawals.length, value: withdrawals.length ? `${withdrawals.length} · ${fmtMoney(withdrawalsSum)}` : "0", action: "Release", nav: "withdrawals" },
      { label: "Missed by shop", n: missedOrders, value: String(missedOrders), action: "Open", nav: "orders" },
    ];
    const waiting = tiles.reduce((s, t) => s + (t.n > 0 ? 1 : 0), 0);
    if (empty) empty.hidden = true;
    const hint = document.getElementById("dashboard-needs-action-hint");
    if (hint) {
      hint.textContent = waiting ? `${waiting} of ${tiles.length} queues need you` : "All clear — nothing waiting";
      hint.classList.toggle("is-clear", !waiting);
    }
    el.innerHTML = tiles
      .map(
        (t) => `<button type="button" class="needs-action-tile ${t.n > 0 ? "is-hot" : "is-clear"}" data-go-nav="${escapeHtml(t.nav)}"${t.tab ? ` data-go-tab="${escapeHtml(t.tab)}"` : ""}>
        <span class="na-icon" aria-hidden="true">${t.n > 0 ? "!" : "✓"}</span>
        <span class="na-body"><span class="label">${escapeHtml(t.label)}</span>
        <span class="value">${escapeHtml(t.value)}</span></span>
        <span class="na-cta">${t.n > 0 ? escapeHtml(t.action) + " →" : "Clear"}</span>
      </button>`
      )
      .join("");
    bindGoNav(el);
  }

  // ---------------------------------------------------------------------
  // Live now — ongoing rides + riders online
  // ---------------------------------------------------------------------
  function renderDashboardOngoingRides(ongoingRides) {
    const list = document.getElementById("dashboard-ongoing-rides-list");
    if (!list) return;
    const rows = ongoingRides.slice(0, 6);
    list.innerHTML =
      rows.length === 0
        ? '<div class="empty-state u-text-sm">No rides in progress right now.</div>'
        : rows
            .map((t) => {
              const rider = riderById(compactText(t.riderId, t.assignedRiderId));
              const riderLabel = rider ? riderDisplayName(rider) : "Unassigned — searching";
              const route = tripPickupDropoff(t);
              const stRaw = String(t.status || "searching");
              return `<div class="dash-approval-row">
            <div>
              <strong>${escapeHtml(customerDisplayName(t))}</strong>
              <br/><small style="color:var(--muted)">${escapeHtml(riderLabel)} · ${escapeHtml(route.pickupLabel)} → ${escapeHtml(route.dropoffLabel)}</small>
            </div>
            <span class="badge ${badgeClass(stRaw)}">${escapeHtml(statusLabel(stRaw))}</span>
          </div>`;
            })
            .join("");
  }

  function renderDashboardRidersOnline() {
    const el = document.getElementById("dashboard-riders-online-list");
    if (!el) return;
    const online = (cache.riders || []).filter((r) => riderIsOnline(r)).slice(0, 14);
    el.innerHTML =
      online.length === 0
        ? '<div class="empty-state u-text-sm">No riders online right now.</div>'
        : online
            .map(
              (r) =>
                `<span class="live-rider-chip"><span class="live-rider-chip__dot"></span>${escapeHtml(riderDisplayName(r))}</span>`
            )
            .join("");
  }

  // ---------------------------------------------------------------------
  // Orders needing eyes
  // ---------------------------------------------------------------------
  function orderNeedsEyesAction(o) {
    const st = String(o.status || "").toLowerCase();
    if (st === "ready" && !o.riderId) return { label: "Assign", run: () => openAssignRiderModal(o.id) };
    if (orderMissedByShop(o)) return { label: "Call shop", run: () => openOrderDetails(o.id) };
    return { label: "Open", run: () => openOrderDetails(o.id) };
  }

  function renderDashboardOrdersNeedingEyes() {
    const tbody = document.querySelector("#table-dashboard-orders tbody");
    const moreEl = document.getElementById("dashboard-orders-eyes-more");
    if (!tbody) return;
    const readyFirst = [...cache.orders]
      .filter((o) => {
        const s = String(o.status || "").toLowerCase();
        return s !== "delivered" && s !== "cancelled";
      })
      .sort((a, b) => {
        const ar = String(a.status || "").toLowerCase() === "ready" ? 0 : 1;
        const br = String(b.status || "").toLowerCase() === "ready" ? 0 : 1;
        if (ar !== br) return ar - br;
        const ta = a.createdAt?.seconds || 0;
        const tb = b.createdAt?.seconds || 0;
        return tb - ta;
      });
    const VISIBLE = 6;
    const list = readyFirst.slice(0, VISIBLE);
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="6"><div class="empty-state"><div class="empty-state__icon">📦</div>Nothing needs eyes right now.</div></td></tr>`
        : list
            .map((o) => {
              const stRaw = String(o.status || "placed");
              const stLower = stRaw.toLowerCase();
              const readyAttention = stLower === "ready" ? " badge-ready-attention" : "";
              const orderLabel = orderDisplayNumber(o);
              const created = tsToDate(o.createdAt);
              const age = created ? agoLabel(created) : "—";
              const noRider =
                stLower === "ready" && !o.riderId ? ` <span class="badge badge-cancelled">no rider</span>` : "";
              const action = orderNeedsEyesAction(o);
              return `<tr>
          <td data-label="Tracking"><strong>${escapeHtml(orderLabel)}</strong></td>
          <td data-label="Store">${escapeHtml(shopDisplayName(o))}</td>
          <td data-label="Total">${fmtMoney(o.total)}</td>
          <td data-label="Status"><span class="badge ${badgeClass(stRaw)}${readyAttention}">${escapeHtml(statusLabel(stRaw))}</span>${missedByShopBadge(o)}${noRider}</td>
          <td data-label="Age">${escapeHtml(age)}</td>
          <td class="row-actions" data-label="Action"><button type="button" class="btn btn-ghost btn-sm u-w-auto" data-eyes-action="${escapeHtml(o.id)}">${escapeHtml(action.label)}</button></td>
        </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-eyes-action]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const id = btn.getAttribute("data-eyes-action");
        const order = cache.orders.find((o) => o.id === id);
        if (order) orderNeedsEyesAction(order).run();
      });
    });
    if (moreEl) {
      const remaining = readyFirst.length - list.length;
      moreEl.textContent = remaining > 0 ? `… ${remaining} more rows` : "";
    }
  }

  // ---------------------------------------------------------------------
  // Money queue
  // ---------------------------------------------------------------------
  function renderDashboardMoneyQueue() {
    const el = document.getElementById("dashboard-money-queue");
    if (!el) return;
    const withdrawals = cache.withdrawals || [];
    const withdrawalsSum = withdrawals.reduce((s, w) => s + (Number(w.amountLkr) || 0), 0);
    const payouts = cache.vendorPayouts || [];
    const payoutsSum = payouts.reduce((s, p) => s + (Number(p.amountLkr) || 0), 0);
    const cashRiders = cache.cashRiders || [];
    const cashSum = cashRiders.reduce((s, r) => s + riderCashInHand(r), 0);
    const custUnread = countUnreadSupportThreads();
    const vendUnread = countUnreadVendorSupportThreads();

    const unreadThreads = [
      ...(cache.supportThreads || []).filter((t) => Number(t.unreadByStaff || 0) > 0),
      ...(cache.vendorSupportThreads || []).filter((t) => Number(t.unreadByStaff || 0) > 0),
    ];
    let oldest = "—";
    const oldestDate = unreadThreads
      .map((t) => tsToDate(t.lastMessageAt))
      .filter(Boolean)
      .sort((a, b) => a - b)[0];
    if (oldestDate) oldest = agoLabel(oldestDate);

    let invoiceRow = "";
    if ((cache.monthlyInvoices || []).length) {
      const unpaid = cache.monthlyInvoices.filter((i) => String(i.status || "").toLowerCase() !== "paid").length;
      if (unpaid > 0) {
        invoiceRow = `<div class="kv-row" data-go-nav="platform-fees"><span class="kv-row__label">Monthly invoices unpaid</span><span class="kv-row__value">${unpaid}</span></div>`;
      }
    }

    el.innerHTML = `
      <div class="kv-row" data-go-nav="withdrawals"><span class="kv-row__label">Rider withdrawals</span><span class="kv-row__value">${withdrawals.length} · ${fmtMoney(withdrawalsSum)}</span></div>
      <div class="kv-row" data-go-nav="vendor-payouts"><span class="kv-row__label">Vendor payouts</span><span class="kv-row__value">${payouts.length} · ${fmtMoney(payoutsSum)}</span></div>
      <div class="kv-row" data-go-nav="rider-cash"><span class="kv-row__label">Rider cash to collect</span><span class="kv-row__value">${cashRiders.length} riders · ${fmtMoney(cashSum)}</span></div>
      ${invoiceRow}
      <p class="kv-section-title">Support inbox</p>
      <div class="kv-row" data-go-nav="support"><span class="kv-row__label">Customer threads unread</span><span class="kv-row__value">${custUnread}</span></div>
      <div class="kv-row" data-go-nav="vendor-support"><span class="kv-row__label">Vendor threads unread</span><span class="kv-row__value">${vendUnread}</span></div>
      <div class="kv-row"><span class="kv-row__label">Oldest waiting</span><span class="kv-row__value">${escapeHtml(oldest)}</span></div>
    `;
    bindGoNav(el);
  }

  function renderDashboardTopShops() {
    const el = document.getElementById("dashboard-top-shops");
    if (!el) return;
    const now = new Date();
    const weekStart = new Date(now);
    weekStart.setDate(now.getDate() - now.getDay());
    weekStart.setHours(0, 0, 0, 0);
    const byShop = new Map();
    cache.orders.forEach((o) => {
      const d = tsToDate(o.createdAt);
      if (!d || d < weekStart) return;
      const key = compactText(o.vendorStoreId, o.vendorId, shopDisplayName(o));
      const entry = byShop.get(key) || { name: shopDisplayName(o), count: 0, total: 0 };
      entry.count++;
      entry.total += Number(o.total) || 0;
      byShop.set(key, entry);
    });
    const top = Array.from(byShop.values())
      .sort((a, b) => b.total - a.total)
      .slice(0, 5);
    el.innerHTML =
      top.length === 0
        ? '<div class="empty-state u-text-sm">No orders yet this week.</div>'
        : top
            .map(
              (s, i) =>
                `<div class="kv-row"><span class="kv-row__label">${i + 1}. ${escapeHtml(s.name)}</span><span class="kv-row__value">${s.count} orders · ${fmtMoney(s.total)}</span></div>`
            )
            .join("");
  }

  function renderDashboardLowRatingsReports() {
    const el = document.getElementById("dashboard-low-ratings");
    if (!el) return;
    const weekAgo = Date.now() - 7 * 24 * 60 * 60 * 1000;
    const lowShops = new Set();
    (cache.ratings || []).forEach((r) => {
      const d = tsToDate(r.createdAt);
      if (!d || d.getTime() < weekAgo) return;
      if (Number(r.stars) < 3) lowShops.add(r.vendorId || r.storeName || r.id);
    });
    const jobReportsOpen = (cache.jobReports || []).length;
    el.innerHTML = `
      <div class="kv-row" data-go-nav="ratings"><span class="kv-row__label">Shops rated &lt; 3★ (7d)</span><span class="kv-row__value">${lowShops.size}</span></div>
      <div class="kv-row" data-go-nav="jobs"><span class="kv-row__label">Job reports open</span><span class="kv-row__value">${jobReportsOpen}</span></div>
    `;
    bindGoNav(el);
  }

  function renderDashboardCatalogGrowth() {
    const el = document.getElementById("dashboard-catalog-growth");
    if (!el) return;
    const weekAgo = Date.now() - 7 * 24 * 60 * 60 * 1000;
    const newCustomers = (cache.customers || []).filter((c) => {
      const d = tsToDate(c.createdAt);
      return d && d.getTime() >= weekAgo;
    }).length;
    const activeShops = (cache.vendors || []).filter((v) => v.active === true).length;
    const totalShops = (cache.vendors || []).length;
    const soonMs = Date.now() + 3 * 24 * 60 * 60 * 1000;
    const nowMs = Date.now();
    const expiringOffers = (cache.offers || []).filter((o) => {
      const d = tsToDate(o.endsAt);
      return d && d.getTime() >= nowMs && d.getTime() <= soonMs;
    }).length;
    const expiringCoupons = (cache.couponsExpiringSoon || []).filter((c) => {
      const d = tsToDate(c.expiresAt);
      return d && d.getTime() >= nowMs && d.getTime() <= soonMs;
    }).length;
    el.innerHTML = `
      <div class="kv-row" data-go-nav="customers"><span class="kv-row__label">New customers (7d)</span><span class="kv-row__value">${newCustomers}</span></div>
      <div class="kv-row" data-go-nav="vendors"><span class="kv-row__label">Active shops / total</span><span class="kv-row__value">${activeShops} / ${totalShops}</span></div>
      <div class="kv-row" data-go-nav="offers"><span class="kv-row__label">Coupons / offers expiring</span><span class="kv-row__value">${expiringCoupons + expiringOffers} in 3 days</span></div>
    `;
    bindGoNav(el);
  }

  function handleDashboardSearch(raw) {
    const q = String(raw || "").trim();
    if (!q) return;
    const qLower = q.toLowerCase();

    const order = cache.orders.find(
      (o) => String(o.id).toLowerCase() === qLower || orderDisplayNumber(o).toLowerCase().includes(qLower)
    );
    if (order) {
      window.MndRouter.navigate("orders");
      openOrderDetails(order.id);
      return;
    }

    const rider = (cache.riders || []).find(
      (r) =>
        String(r.id).toLowerCase() === qLower ||
        riderDisplayName(r).toLowerCase().includes(qLower) ||
        String(r.phone || r.phoneNumber || "").includes(q)
    );
    if (rider) {
      window.MndRouter.navigate("riders");
      openRiderDetailView(rider.id);
      return;
    }

    const vendor = (cache.vendors || []).find(
      (v) => String(v.id).toLowerCase() === qLower || String(v.name || "").toLowerCase().includes(qLower)
    );
    if (vendor) {
      window.MndRouter.navigate("vendors");
      openVendorModal(vendor.id);
      return;
    }

    toast(`No order, rider, or shop matched "${q}".`, "error");
  }

  document.getElementById("dashboard-search")?.addEventListener("keydown", (e) => {
    if (e.key !== "Enter") return;
    e.preventDefault();
    handleDashboardSearch(e.target.value);
  });

  bindGoNav(document.querySelector('section[data-view="dashboard"]'));

  window.renderDashboard = renderDashboard;
  window.setDashboardRangeDays = setRangeDays;
  window.renderDashboardOngoingRides = renderDashboardOngoingRides;
  window.updateDashboardQuickActions = renderDashboardNeedsAction;
  window.renderDashboardRecentOrders = renderDashboardOrdersNeedingEyes;
})();
