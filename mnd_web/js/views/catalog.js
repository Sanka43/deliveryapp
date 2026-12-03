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

  function appendProductThumbEmpty(cell) {
    const span = document.createElement("span");
    span.className = "product-thumb product-thumb--empty";
    span.setAttribute("aria-hidden", "true");
    span.textContent = "—";
    cell.replaceChildren(span);
  }

  function appendProductThumbImage(cell, url) {
    const wrap = document.createElement("div");
    wrap.className = "product-thumb-wrap";
    const img = document.createElement("img");
    img.className = "product-thumb";
    img.alt = "";
    img.decoding = "async";
    img.loading = "eager";
    img.referrerPolicy = "no-referrer";
    const fallback = document.createElement("span");
    fallback.className = "product-thumb product-thumb--empty product-thumb--fallback";
    fallback.setAttribute("aria-hidden", "true");
    fallback.hidden = true;
    fallback.textContent = "—";
    img.addEventListener("error", () => {
      img.remove();
      fallback.hidden = false;
    });
    img.addEventListener("load", () => {
      fallback.hidden = true;
    });
    img.src = url;
    wrap.append(img, fallback);
    cell.replaceChildren(wrap);
  }

  function paintProductTableImages(tbody) {
    tbody.querySelectorAll("[data-product-img]").forEach((cell) => {
      const productId = cell.getAttribute("data-product-img");
      const product = cache.products.find((p) => p.id === productId);
      const url = productDisplayImageUrl(product);
      if (!url) {
        appendProductThumbEmpty(cell);
        return;
      }
      appendProductThumbImage(cell, url);
    });
  }

  function productActiveBadge(active) {
    if (active === true) {
      return `<span class="badge badge-delivered">Active</span>`;
    }
    return `<span class="badge badge-cancelled">Inactive</span>`;
  }

  function renderProducts() {
    const tbody = document.querySelector("#table-products tbody");
    populateProductShopFilter();
    const shopId = document.getElementById("filter-product-shop")?.value || "";
    const q = (document.getElementById("filter-products")?.value || "").toLowerCase().trim();
    let list = [...cache.products];
    if (shopId) list = list.filter((p) => p.storeId === shopId);
    if (q) {
      list = list.filter((p) => {
        const name = String(p.name || "").toLowerCase();
        const shop = resolveProductShopName(p).toLowerCase();
        return name.includes(q) || shop.includes(q);
      });
    }
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="6"><div class="empty-state">No products${shopId || q ? " match your filters" : ""}.</div></td></tr>`
        : list
            .map((p) => {
              const shopName = resolveProductShopName(p);
              return `<tr>
        <td class="cell-product-img" data-product-img="${escapeHtml(p.id)}"></td>
        <td data-label="Name"><strong>${escapeHtml(p.name || "—")}</strong></td>
        <td data-label="Shop">${escapeHtml(shopName)}</td>
        <td data-label="Price">${fmtMoney(p.price)}</td>
        <td data-label="Active">${productActiveBadge(p.active)}</td>
        <td class="row-actions" data-label="Actions">
          <button type="button" class="btn btn-ghost btn-sm" data-edit-product="${escapeHtml(p.id)}">Edit</button>
          <button type="button" class="btn btn-ghost btn-sm" data-del-product="${escapeHtml(p.id)}">Delete</button>
        </td>
      </tr>`;
            })
            .join("");
    paintProductTableImages(tbody);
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
