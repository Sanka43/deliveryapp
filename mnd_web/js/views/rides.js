/**
 * BRUM Admin — Rides view.
 *
 * Cut out of js/app.js verbatim (safe-views modularization). No behavior change.
 *
 * Depends on globals exposed by app.js: db, cache, escapeHtml, fmtMoney, fmtTs,
 * badgeClass, statusLabel, customerById, customerDisplayName, riderById,
 * riderDisplayName, riderVehicleTypeLabel, tripPickupDropoff, compactText,
 * placeLabel, orderDetailLine, paymentMethodLabel, openModal, modalSave,
 * adminCancelTrip, loadTrips, getCurrentView.
 */
(function () {
  function tripDisplayNumber(trip) {
    return `Trip ${String(trip?.id || "").slice(0, 8).toUpperCase()}`;
  }

  async function cancelTripFromRidesTab(id) {
    await adminCancelTrip(id);
    if (getCurrentView() === "rides") {
      await loadTrips();
      renderTrips();
    }
  }

  function renderTrips() {
    const q = (document.getElementById("filter-rides")?.value || "").toLowerCase();
    const st = document.getElementById("filter-ride-status")?.value || "";
    let list = [...cache.trips];
    if (st) list = list.filter((t) => String(t.status || "").toLowerCase() === st);
    if (q) {
      list = list.filter((t) => {
        const id = t.id.toLowerCase();
        const cust = customerDisplayName(t).toLowerCase();
        const rider = riderById(compactText(t.riderId, t.assignedRiderId));
        const riderName = rider ? riderDisplayName(rider).toLowerCase() : "";
        const route = tripPickupDropoff(t);
        return (
          id.includes(q) ||
          cust.includes(q) ||
          riderName.includes(q) ||
          route.pickupLabel.toLowerCase().includes(q) ||
          route.dropoffLabel.toLowerCase().includes(q) ||
          String(t.contactPhone || "").toLowerCase().includes(q)
        );
      });
    }
    const tbody = document.querySelector("#table-rides tbody");
    tbody.innerHTML =
      list.length === 0
        ? `<tr><td colspan="7"><div class="empty-state">No rides.</div></td></tr>`
        : list
            .map((t) => {
              const stRaw = String(t.status || "searching");
              const customer = customerById(t.customerId);
              const customerName = customerDisplayName(t);
              const customerMeta = compactText(customer?.phoneNumber, customer?.phone, t.contactPhone);
              const rider = riderById(compactText(t.riderId, t.assignedRiderId));
              const riderLabel = rider
                ? riderDisplayName(rider)
                : compactText(t.riderId, "Unassigned — searching");
              const vehicle = riderVehicleTypeLabel(t.vehicleType);
              const route = tripPickupDropoff(t);
              const canCancel = !["completed", "cancelled"].includes(stRaw.toLowerCase());
              const cancelBtn = canCancel
                ? `<button type="button" class="btn btn-ghost btn-sm" data-cancel-ride="${escapeHtml(t.id)}">Cancel</button>`
                : "";
              return `<tr class="order-row" tabindex="0" data-view-trip="${escapeHtml(t.id)}" aria-label="View ride details">
          <td data-label="Trip"><strong>${escapeHtml(tripDisplayNumber(t))}</strong><br/><small>${escapeHtml(fmtTs(t.createdAt))}</small></td>
          <td data-label="Customer"><strong>${escapeHtml(customerName)}</strong>${customerMeta ? `<br/><small>${escapeHtml(customerMeta)}</small>` : ""}</td>
          <td data-label="Rider"><strong>${escapeHtml(riderLabel)}</strong><br/><small>${escapeHtml(vehicle)}</small></td>
          <td class="ongoing-route-cell" data-label="Route">${escapeHtml(route.pickupLabel)} → ${escapeHtml(route.dropoffLabel)}</td>
          <td data-label="Fare">${fmtMoney(t.estimatedFareLkr)}</td>
          <td data-label="Status"><span class="badge ${badgeClass(stRaw)}">${escapeHtml(statusLabel(stRaw))}</span></td>
          <td class="row-actions" data-label="Actions">${cancelBtn}</td>
        </tr>`;
            })
            .join("");
    tbody.querySelectorAll("[data-view-trip]").forEach((row) => {
      const open = () => openTripDetails(row.getAttribute("data-view-trip"));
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
    tbody.querySelectorAll("[data-cancel-ride]").forEach((btn) => {
      btn.addEventListener("click", () => {
        cancelTripFromRidesTab(btn.getAttribute("data-cancel-ride")).catch((e) => alert(e.message || String(e)));
      });
    });
  }

  function openTripDetails(id) {
    const t = cache.trips.find((x) => x.id === id);
    if (!t) return;
    const customer = customerById(t.customerId);
    const rider = riderById(compactText(t.riderId, t.assignedRiderId));
    const customerName = customerDisplayName(t);
    const customerPhone = compactText(customer?.phoneNumber, customer?.phone, t.contactPhone);
    const riderLabel = rider
      ? riderDisplayName(rider)
      : compactText(t.riderId, "Unassigned — searching");
    const route = tripPickupDropoff(t);
    const stops = Array.isArray(t.stops) ? t.stops : [];
    const vehicle = riderVehicleTypeLabel(t.vehicleType);
    const title = tripDisplayNumber(t);
    const paymentStatusLabel =
      t.paymentStatus !== "paid" && t.qrPayment && t.qrPayment.status === "submitted"
        ? "QR payment to check"
        : t.unpaidReport && t.paymentStatus !== "paid" ? "Customer didn't pay (reported)"
        : t.paymentStatus ? statusLabel(t.paymentStatus) : "—";
    const html = `<div class="order-detail">
      <div class="order-detail-receipt">
        <div class="order-detail-head">
          <span class="order-detail-kicker">BRUM Ride</span>
          <h4>${escapeHtml(title)}</h4>
          <p>${escapeHtml(vehicle)}</p>
        </div>

        <div class="order-detail-meta">
          ${orderDetailLine("Date", fmtTs(t.createdAt))}
          ${orderDetailLine("Customer", customerName)}
          ${orderDetailLine("Phone", customerPhone)}
          ${orderDetailLine("Rider", riderLabel)}
          ${orderDetailLine("Vehicle", vehicle)}
          ${orderDetailLine("Status", statusLabel(t.status || "searching"))}
          ${t.cancelReason ? orderDetailLine("Cancel reason", t.cancelReason) : ""}
          ${orderDetailLine("Payment", `${paymentMethodLabel(t.paymentMethod)} · ${paymentStatusLabel}`)}
        </div>

        <span class="badge ${badgeClass(t.status)}">${escapeHtml(statusLabel(t.status || "searching"))}</span>

        <div class="order-detail-divider"></div>

        <div class="order-detail-section">
          <h5>Route</h5>
          <p class="order-detail-address">${escapeHtml(route.pickupLabel)} → ${escapeHtml(route.dropoffLabel)}</p>
          ${
            stops.length
              ? `<p class="order-detail-address">Stops: ${escapeHtml(
                  stops.map((s) => placeLabel(s, "Stop")).join(" · ")
                )}</p>`
              : ""
          }
          ${orderDetailLine("Distance", t.distanceKm != null ? `${Number(t.distanceKm).toFixed(1)} km` : "—")}
        </div>

        ${(() => {
          const pMin = Number(t.pickupWaitingMins) || 0;
          const mMin = Number(t.midRideWaitingMins) || 0;
          const pFee = Number(t.pickupWaitingFareLkr) || 0;
          const mFee = Number(t.midRideWaitingFareLkr) || 0;
          const total = Number(t.waitingFareLkr) || pFee + mFee;
          const live = t.waitingStartedAt && !["completed", "cancelled"].includes(t.status);
          if (!pMin && !mMin && !total && !live) return "";
          const reason = t.waitingReason === "stop" ? "at stop" : "mid-ride";
          return `<div class="order-detail-section">
            <h5>Waiting</h5>
            ${live ? orderDetailLine("Now", `Waiting ${reason} since ${fmtTs(t.waitingStartedAt)}`) : ""}
            ${orderDetailLine("Pickup waiting", `${pMin} min · ${fmtMoney(pFee)}`)}
            ${orderDetailLine("Mid-ride / stops", `${mMin} min · ${fmtMoney(mFee)}`)}
            ${orderDetailLine("Waiting total", fmtMoney(total))}
          </div>`;
        })()}

        <div class="order-detail-section order-detail-section--payment">
          ${orderDetailLine("Fare",fmtMoney(t.estimatedFareLkr), "order-detail-line--total")}
        </div>

        ${t.driverNote ? `<div class="order-detail-note"><span>Note</span>${escapeHtml(t.driverNote)}</div>` : ""}
      </div>
    </div>`;
    openModal("Ride details", html, "trip-detail", id);
    modalSave.style.display = "none";
  }

  window.renderTrips = renderTrips;
  window.openTripDetails = openTripDetails;
})();
