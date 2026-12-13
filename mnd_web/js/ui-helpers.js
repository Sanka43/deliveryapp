/**
 * BRUM Admin — shared UI utilities (toasts, loading, debounce, theme & pill hub shell).
 */
(function (global) {
  const TOAST_DURATION = 4200;
  const THEME_STORAGE_KEY = "mnd_admin_theme";

  const VIEW_TO_HUB = {
    dashboard: "dashboard",
    orders: "operations",
    rides: "operations",
    "ongoing-riders": "operations",
    "cash-flow": "finance",
    "payhere-log": "finance",
    "bank-qr": "finance",
    withdrawals: "finance",
    "vendor-payouts": "finance",
    "rider-cash": "finance",
    "shop-cash": "finance",
    refunds: "finance",
    "rider-subscriptions": "finance",
    approvals: "people",
    riders: "people",
    vendors: "people",
    customers: "people",
    support: "people",
    "vendor-support": "people",
    products: "catalog",
    banners: "catalog",
    coupons: "catalog",
    offers: "catalog",
    "shop-types": "catalog",
    jobs: "catalog",
    "ride-fares": "catalog",
    ratings: "catalog",
    "platform-fees": "catalog",
    "rider-plans": "catalog",
    help: "catalog",
  };

  const HUB_DEFAULT_VIEW = {
    dashboard: "dashboard",
    operations: "orders",
    finance: "cash-flow",
    people: "approvals",
    catalog: "products",
  };

  function ensureToastRoot() {
    let root = document.getElementById("toast-root");
    if (!root) {
      root = document.createElement("div");
      root.id = "toast-root";
      root.className = "toast-root";
      root.setAttribute("aria-live", "polite");
      document.body.appendChild(root);
    }
    return root;
  }

  function showToast(message, type) {
    const kind = type || "info";
    const root = ensureToastRoot();
    const el = document.createElement("div");
    el.className = `toast toast--${kind}`;
    el.setAttribute("role", "status");
    el.textContent = String(message || "");
    root.appendChild(el);
    requestAnimationFrame(() => el.classList.add("toast--visible"));
    const remove = () => {
      el.classList.remove("toast--visible");
      setTimeout(() => el.remove(), 280);
    };
    setTimeout(remove, TOAST_DURATION);
    el.addEventListener("click", remove);
  }

  function setLoading(active, label) {
    let overlay = document.getElementById("global-loading");
    if (!overlay) {
      overlay = document.createElement("div");
      overlay.id = "global-loading";
      overlay.className = "global-loading";
      overlay.hidden = true;
      overlay.innerHTML =
        '<div class="global-loading__card" role="status" aria-live="polite">' +
        '<div class="spinner" aria-hidden="true"></div>' +
        '<span class="global-loading__label">Loading…</span></div>';
      document.body.appendChild(overlay);
    }
    const lbl = overlay.querySelector(".global-loading__label");
    if (lbl) lbl.textContent = label || "Loading…";
    overlay.hidden = !active;
    overlay.classList.toggle("global-loading--on", !!active);
    document.body.classList.toggle("is-loading", !!active);
  }

  function debounce(fn, ms) {
    let t;
    return function (...args) {
      clearTimeout(t);
      t = setTimeout(() => fn.apply(this, args), ms);
    };
  }

  function setLastSync() {
    const el = document.getElementById("last-sync");
    if (!el) return;
    const now = new Date();
    el.textContent = `Updated ${now.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}`;
  }

  // —— Theme (Light / Dark) ——
  function applyTheme(theme) {
    const next = theme === "dark" ? "dark" : "light";
    document.documentElement.setAttribute("data-theme", next);
    try {
      localStorage.setItem(THEME_STORAGE_KEY, next);
    } catch (_) {}
    document.querySelectorAll("[data-set-theme]").forEach((btn) => {
      const isCurrent = btn.getAttribute("data-set-theme") === next;
      btn.classList.toggle("active", isCurrent);
      btn.setAttribute("aria-pressed", String(isCurrent));
    });
    const metaTheme = document.querySelector('meta[name="theme-color"]');
    if (metaTheme) metaTheme.setAttribute("content", next === "dark" ? "#061826" : "#e8f0f9");
    window.dispatchEvent(new CustomEvent("mnd:theme-change", { detail: { theme: next } }));
  }

  function initTheme() {
    let saved = "light";
    try {
      const stored = localStorage.getItem(THEME_STORAGE_KEY);
      if (stored === "dark" || stored === "light") saved = stored;
    } catch (_) {}
    applyTheme(saved);
    document.querySelectorAll("[data-set-theme]").forEach((btn) => {
      btn.addEventListener("click", () => applyTheme(btn.getAttribute("data-set-theme")));
    });
  }

  // —— Hub & Sub-nav sync ——
  function syncHubShell(viewName) {
    const hub = VIEW_TO_HUB[viewName] || "dashboard";
    document.querySelectorAll(".hub-pill").forEach((pill) => {
      const active = pill.getAttribute("data-hub") === hub;
      pill.classList.toggle("active", active);
      pill.setAttribute("aria-current", active ? "true" : "false");
    });

    const subnav = document.getElementById("subnav-bar");
    if (subnav) {
      const hideSubnav = hub === "dashboard";
      if (subnav.hidden !== hideSubnav) subnav.hidden = hideSubnav;
      subnav.querySelectorAll(".nav-btn").forEach((btn) => {
        const want = btn.getAttribute("data-hub") === hub ? "false" : "true";
        if (btn.getAttribute("data-hub-hidden") !== want) btn.setAttribute("data-hub-hidden", want);
      });
    }

    const pageStrip = document.getElementById("page-strip");
    if (pageStrip) {
      const hideStrip = hub === "dashboard";
      if (pageStrip.hidden !== hideStrip) pageStrip.hidden = hideStrip;
    }
  }

  function syncHubBadges() {
    const hubSums = { operations: 0, finance: 0, people: 0, catalog: 0 };
    document.querySelectorAll(".subnav-bar .nav-btn .nav-badge").forEach((badge) => {
      if (badge.hidden) return;
      const btn = badge.closest(".nav-btn");
      const hub = btn ? btn.getAttribute("data-hub") : "";
      const val = parseInt(badge.textContent || "0", 10);
      if (hub && hubSums[hub] != null && !Number.isNaN(val)) {
        hubSums[hub] += val;
      }
    });
    Object.keys(hubSums).forEach((hub) => {
      const el = document.getElementById(`hub-badge-${hub}`);
      if (!el) return;
      const count = hubSums[hub];
      if (el.textContent !== String(count)) el.textContent = String(count);
      if (el.hidden !== (count <= 0)) el.hidden = count <= 0;
    });
  }

  function initHubShell() {
    document.querySelectorAll(".hub-pill").forEach((pill) => {
      pill.addEventListener("click", () => {
        const hub = pill.getAttribute("data-hub");
        const target = HUB_DEFAULT_VIEW[hub] || "dashboard";
        if (global.MndRouter) global.MndRouter.navigate(target);
      });
    });

    document.getElementById("brand-home-btn")?.addEventListener("click", () => {
      if (global.MndRouter) global.MndRouter.navigate("dashboard");
    });

    // Observe nav-btn active changes set by app.js __legacyShowView
    const subnav = document.getElementById("subnav-bar");
    if (subnav && typeof MutationObserver === "function") {
      const observer = new MutationObserver(() => {
        const activeBtn = subnav.querySelector(".nav-btn.active");
        if (activeBtn) {
          const view = activeBtn.getAttribute("data-nav");
          if (view) syncHubShell(view);
        }
        syncHubBadges();
      });
      observer.observe(subnav, { attributes: true, subtree: true, characterData: true, attributeFilter: ["class", "hidden"] });
    }

    // Also sync on hashchange
    window.addEventListener("hashchange", () => {
      const m = (window.location.hash || "").match(/^#\/?([^?]*)/);
      if (m && m[1]) syncHubShell(decodeURIComponent(m[1]));
    });

    // Period switcher in topbar
    document.getElementById("shell-period-pills")?.addEventListener("click", (e) => {
      const btn = e.target.closest("[data-period-days]");
      if (!btn) return;
      const days = Number(btn.getAttribute("data-period-days")) || 30;
      document.querySelectorAll("#shell-period-pills .period-pill").forEach((p) => {
        p.classList.toggle("active", p === btn);
      });
      if (typeof global.setDashboardRangeDays === "function") {
        global.setDashboardRangeDays(days);
      }
      window.dispatchEvent(new CustomEvent("mnd:period-change", { detail: { days } }));
    });
  }

  function initSidebar() {
    const toggle = document.getElementById("sidebar-toggle");
    const backdrop = document.getElementById("sidebar-backdrop");
    const closeBtn = document.getElementById("subnav-drawer-close");
    const close = () => {
      document.body.classList.remove("sidebar-open");
      toggle?.setAttribute("aria-expanded", "false");
    };

    toggle?.addEventListener("click", () => {
      const open = document.body.classList.toggle("sidebar-open");
      toggle.setAttribute("aria-expanded", String(open));
    });
    backdrop?.addEventListener("click", close);
    closeBtn?.addEventListener("click", close);
    document.querySelectorAll(".nav-btn").forEach((btn) => {
      btn.addEventListener("click", () => {
        if (window.matchMedia("(max-width: 960px)").matches) close();
      });
    });
  }

  function initModalKeys() {
    document.addEventListener("keydown", (e) => {
      if (e.key === "Escape") {
        const modal = document.getElementById("modal-backdrop");
        if (modal?.classList.contains("visible")) {
          modal.classList.remove("visible");
        }
        document.body.classList.remove("sidebar-open");
      }
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") {
        const search = document.getElementById("dashboard-search");
        if (search) {
          e.preventDefault();
          search.focus();
          search.select();
        }
      }
    });
  }

  global.MndUI = {
    showToast,
    setLoading,
    debounce,
    setLastSync,
    initSidebar,
    initModalKeys,
    applyTheme,
    syncHubShell,
  };

  function boot() {
    initTheme();
    initSidebar();
    initHubShell();
    initModalKeys();
    const m = (window.location.hash || "").match(/^#\/?([^?]*)/);
    syncHubShell(m && m[1] ? decodeURIComponent(m[1]) : "dashboard");
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", boot);
  } else {
    boot();
  }
})(window);
