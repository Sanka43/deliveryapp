/**
 * BRUM Admin — Catalog (Products) view.
 *
 * Cut out of js/app.js verbatim (safe-views modularization). No behavior change.
 *
 * Depends on globals exposed by app.js: cache, escapeHtml, fmtMoney,
 * resolveProductShopName, productShopFilterOptions, productDisplayImageUrl,
 * openProductModal, deleteProduct.
 */
(function () {
  function populateProductShopFilter() {
    const sel = document.getElementById("filter-product-shop");
    if (!sel) return;
    const options = productShopFilterOptions();
    const optionsKey = options.map(([id]) => id).join("|");
    if (sel.dataset.optionsKey === optionsKey) return;
    sel.dataset.optionsKey = optionsKey;
    const prev = sel.value;
    sel.innerHTML =
      `<option value="">All shops</option>` +
      options
        .map(
          ([id, label]) =>
            `<option value="${escapeHtml(id)}">${escapeHtml(label)}</option>`
        )
        .join("");
    if (prev && options.some(([id]) => id === prev)) sel.value = prev;
  }

  function productInitials(name) {
    const parts = String(name || "?").trim().split(/\s+/).filter(Boolean);
    return ((parts[0] || "?")[0] + (parts[1] ? parts[1][0] : "")).toUpperCase();
  }

  function productThumbHtml(p) {
    const url = productDisplayImageUrl(p);
    const initials = escapeHtml(productInitials(p.name));
    if (!url) return `<span class="pt-thumb pt-thumb--empty" aria-hidden="true">${initials}</span>`;
    return `<a class="pt-thumb" href="${escapeHtml(url)}" target="_blank" rel="noopener" title="Open image">
      <img src="${escapeHtml(url)}" alt="" loading="lazy" decoding="async" referrerpolicy="no-referrer"
        onerror="this.parentNode.classList.add('pt-thumb--empty');this.parentNode.removeAttribute('href');this.replaceWith(Object.assign(document.createElement('span'),{textContent:'${initials}'}))" />
    </a>`;
  }

  function productTs(p) {
    const v = p.createdAt || p.updatedAt;
    if (!v) return 0;
    if (typeof v.toMillis === "function") return v.toMillis();
    if (v.seconds != null) return v.seconds * 1000;
    const t = new Date(v).getTime();
    return Number.isNaN(t) ? 0 : t;
  }

  function val(id) {
    return document.getElementById(id)?.value || "";
  }

  function renderProducts() {
    const tbody = document.querySelector("#table-products tbody");
    if (!tbody) return;
    populateProductShopFilter();
    const shopId = val("filter-product-shop");
    const status = val("filter-product-status");
    const image = val("filter-product-image");
    const price = val("filter-product-price");
    const sort = val("sort-products") || "name";
    const q = val("filter-products").toLowerCase().trim();

    const all = cache.products || [];
    let list = all.slice();
    if (shopId) list = list.filter((p) => p.storeId === shopId);
    if (status) list = list.filter((p) => (p.active === true) === (status === "active"));
    if (image) list = list.filter((p) => !!productDisplayImageUrl(p) === (image === "with"));
    if (price) {
      const [lo, hi] = price.split("-").map((x) => (x === "" ? null : Number(x)));
      list = list.filter((p) => {
        const n = Number(p.price) || 0;
        return (lo == null || n >= lo) && (hi == null || n < hi);
      });
    }
    if (q) {
      list = list.filter((p) =>
        `${p.name || ""} ${resolveProductShopName(p)} ${p.category || p.categoryName || ""}`.toLowerCase().includes(q)
      );
    }
    const byName = (a, b) => String(a.name || "").localeCompare(String(b.name || ""));
    const sorters = {
      name: byName,
      "price-asc": (a, b) => (Number(a.price) || 0) - (Number(b.price) || 0) || byName(a, b),
      "price-desc": (a, b) => (Number(b.price) || 0) - (Number(a.price) || 0) || byName(a, b),
      shop: (a, b) => resolveProductShopName(a).localeCompare(resolveProductShopName(b)) || byName(a, b),
      newest: (a, b) => productTs(b) - productTs(a),
    };
    list.sort(sorters[sort] || byName);

    const filtered = !!(shopId || status || image || price || q);
    const clearBtn = document.getElementById("btn-clear-product-filters");
    if (clearBtn) clearBtn.hidden = !filtered;

    const stats = document.getElementById("product-stats");
    if (stats) {
      const active = all.filter((p) => p.active === true).length;
      const noImg = all.filter((p) => !productDisplayImageUrl(p)).length;
      const shops = new Set(all.map((p) => p.storeId).filter(Boolean)).size;
      stats.innerHTML = `
        <div class="pt-stat"><span>Products</span><strong>${all.length}</strong></div>
        <div class="pt-stat"><span>Active</span><strong>${active}</strong></div>
        <div class="pt-stat"><span>Inactive</span><strong>${all.length - active}</strong></div>
        <button type="button" class="pt-stat pt-stat--btn ${noImg ? "pt-stat--warn" : ""}" data-pt-noimg><span>No image</span><strong>${noImg}</strong></button>
        <div class="pt-stat"><span>Shops</span><strong>${shops}</strong></div>
        <div class="pt-stat pt-stat--muted"><span>Showing</span><strong>${list.length}</strong></div>`;
      stats.querySelector("[data-pt-noimg]")?.addEventListener("click", () => {
        const el = document.getElementById("filter-product-image");
        if (el) el.value = "without";
        renderProducts();
      });
    }

    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="5"><div class="empty-state">No products${filtered ? " match your filters" : " yet"}.</div></td></tr>`
        : list
            .map((p) => {
              const shopName = resolveProductShopName(p);
              const cat = p.category || p.categoryName || "";
              const desc = String(p.description || "").trim();
              const sub = [cat, desc].filter(Boolean).join(" · ");
              const isActive = p.active === true;
              return `<tr class="${isActive ? "" : "pt-row--off"}">
        <td data-label="Product">
          <div class="pt-prod">
            ${productThumbHtml(p)}
            <div class="pt-prod__text">
              <strong>${escapeHtml(p.name || "—")}</strong>
              ${sub ? `<small>${escapeHtml(sub)}</small>` : ""}
            </div>
          </div>
        </td>
        <td data-label="Shop"><span class="pt-shop">${escapeHtml(shopName)}</span></td>
        <td data-label="Price" class="pt-num"><strong>${fmtMoney(p.price)}</strong></td>
        <td data-label="Status"><span class="pt-status ${isActive ? "is-on" : ""}">${isActive ? "Active" : "Inactive"}</span></td>
        <td class="row-actions pt-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-edit-product="${escapeHtml(p.id)}">Edit</button>
          <button type="button" class="btn btn-ghost btn-sm pt-del" data-del-product="${escapeHtml(p.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-edit-product]").forEach((btn) => {
      btn.addEventListener("click", () => openProductModal(btn.getAttribute("data-edit-product")));
    });
    tbody.querySelectorAll("[data-del-product]").forEach((btn) => {
      btn.addEventListener("click", () => deleteProduct(btn.getAttribute("data-del-product")));
    });
  }

  window.renderProducts = renderProducts;
  window.populateProductShopFilter = populateProductShopFilter;
})();
