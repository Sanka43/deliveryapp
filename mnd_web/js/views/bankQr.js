/**
 * BRUM Admin — Bank & QR view: the bank accounts customers and riders are
 * shown, ride QR payments waiting for a bank check, and the change log.
 *
 * Every write goes through a callable (functions/src/qrPayments.ts) so it is
 * checked and lands in admin_audit_log; Firestore rules block direct writes.
 * Depends on globals from app.js: db, callAdmin, toast, escapeHtml, fmtMoney,
 * fmtTs, cache, loadRiders, riderDisplayName.
 */
(function () {
  const $ = (id) => document.getElementById(id);
  const MAX_IMAGE_BYTES = 5 * 1024 * 1024;

  let unsubs = [];
  let accounts = [];
  let payments = [];
  let unpaid = [];
  let editingId = null;
  let editingQrUrl = "";
  let pickedFile = null;
  let previewUrl = "";

  const millis = (ts) => (ts && typeof ts.toMillis === "function" ? ts.toMillis() : 0);

  function riderName(id) {
    const r = (cache.riders || []).find((x) => x.id === id);
    return r ? riderDisplayName(r) : id || "—";
  }

  /* ---- accounts ---- */

  function renderAccounts() {
    const tbody = document.querySelector("#table-payment-accounts tbody");
    tbody.innerHTML = accounts.length === 0
      ? '<tr><td colspan="6"><div class="empty-state">No bank account yet. Add one so riders and customers can see it.</div></td></tr>'
      : accounts.map((a) => {
          const qr = window.MndDom.safeUrl(a.qrImageUrl);
          const id = escapeHtml(a.id);
          return `<tr>
            <td data-label="QR">${qr
              ? `<a href="${escapeHtml(qr)}" target="_blank" rel="noopener"><img src="${escapeHtml(qr)}" alt="QR for ${escapeHtml(a.bankName)}" style="width:64px;height:64px;object-fit:contain;background:#fff;border-radius:8px" /></a>`
              : "No QR"}</td>
            <td data-label="Bank"><strong>${escapeHtml(a.bankName)}</strong><br /><small>${escapeHtml(a.branch || "—")}</small></td>
            <td data-label="Account name">${escapeHtml(a.accountName)}</td>
            <td data-label="Account number"><code>${escapeHtml(a.accountNumber)}</code></td>
            <td data-label="Status"><span class="badge ${a.active ? "badge-delivered" : "badge-cancelled"}">${a.active ? "Shown" : "Hidden"}</span></td>
            <td class="row-actions" data-label="Actions">
              <button type="button" class="btn btn-ghost btn-sm" data-account-edit="${id}">Edit</button>
              <button type="button" class="btn btn-ghost btn-sm" data-account-toggle="${id}">${a.active ? "Hide" : "Show"}</button>
              <button type="button" class="btn btn-danger btn-sm" data-account-delete="${id}">Delete</button>
            </td>
          </tr>`;
        }).join("");
  }

  function showPreview(url) {
    if (previewUrl) URL.revokeObjectURL(previewUrl);
    previewUrl = url.startsWith("blob:") ? url : "";
    const safe = window.MndDom.safeUrl(url);
    $("pay-acc-qr-preview").hidden = !safe;
    $("btn-pay-acc-qr-clear").hidden = !safe;
    if (safe) $("pay-acc-qr-preview").src = safe;
  }

  function openForm(account) {
    editingId = account ? account.id : null;
    editingQrUrl = (account && account.qrImageUrl) || "";
    pickedFile = null;
    $("pay-acc-form-title").textContent = account ? "Edit bank account" : "Add bank account";
    $("pay-acc-bank").value = account ? account.bankName || "" : "";
    $("pay-acc-name").value = account ? account.accountName || "" : "";
    $("pay-acc-number").value = account ? account.accountNumber || "" : "";
    $("pay-acc-branch").value = account ? account.branch || "" : "";
    $("pay-acc-order").value = String(account ? account.sortOrder || 0 : accounts.length);
    $("pay-acc-active").checked = account ? account.active === true : true;
    $("pay-acc-qr").value = "";
    showPreview(editingQrUrl);
    $("form-payment-account").hidden = false;
    $("pay-acc-bank").focus();
  }

  function closeForm() {
    $("form-payment-account").hidden = true;
    showPreview("");
    editingId = null;
    pickedFile = null;
  }

  function pickQr(ev) {
    const file = ev.target.files && ev.target.files[0];
    if (!file) return;
    if (!/^image\/(png|jpeg|webp)$/.test(file.type) || file.size > MAX_IMAGE_BYTES) {
      toast("Choose a PNG, JPG or WebP image under 5 MB.", "error");
      ev.target.value = "";
      return;
    }
    pickedFile = file;
    showPreview(URL.createObjectURL(file));
  }

  async function uploadQr(file) {
    const ext = { "image/png": "png", "image/jpeg": "jpg", "image/webp": "webp" }[file.type];
    const random = crypto.getRandomValues(new Uint32Array(1))[0].toString(36);
    const ref = firebase.storage().ref(`payment_qr/${Date.now()}_${random}.${ext}`);
    await ref.put(file, { contentType: file.type });
    return { ref, url: await ref.getDownloadURL() };
  }

  async function saveAccount(ev) {
    ev.preventDefault();
    const btn = $("btn-pay-acc-save");
    btn.disabled = true;
    let uploaded = null;
    try {
      if (pickedFile) uploaded = await uploadQr(pickedFile);
      await callAdmin("adminSavePaymentAccount", {
        accountId: editingId || undefined,
        bankName: $("pay-acc-bank").value,
        accountName: $("pay-acc-name").value,
        accountNumber: $("pay-acc-number").value,
        branch: $("pay-acc-branch").value,
        sortOrder: Number($("pay-acc-order").value) || 0,
        active: $("pay-acc-active").checked,
        qrImageUrl: uploaded ? uploaded.url : editingQrUrl,
      });
      toast("Bank account saved.", "success");
      closeForm();
      loadLog();
    } catch (e) {
      if (uploaded) uploaded.ref.delete().catch(() => {});
      toast(e.message || "Could not save the account.", "error");
    } finally {
      btn.disabled = false;
    }
  }

  async function toggleAccount(a, btn) {
    btn.disabled = true;
    try {
      await callAdmin("adminSavePaymentAccount", {
        accountId: a.id,
        bankName: a.bankName,
        accountName: a.accountName,
        accountNumber: a.accountNumber,
        branch: a.branch,
        sortOrder: a.sortOrder,
        qrImageUrl: a.qrImageUrl,
        active: !a.active,
      });
      toast(a.active ? "Account hidden from the apps." : "Account shown in the apps.", "success");
      loadLog();
    } catch (e) {
      btn.disabled = false;
      toast(e.message, "error");
    }
  }

  async function deleteAccount(a, btn) {
    if (!confirm(`Delete ${a.bankName} ${a.accountNumber}? Riders and customers will stop seeing it.`)) return;
    btn.disabled = true;
    try {
      await callAdmin("adminDeletePaymentAccount", { accountId: a.id });
      if (editingId === a.id) closeForm();
      toast("Bank account deleted.", "success");
      loadLog();
    } catch (e) {
      btn.disabled = false;
      toast(e.message, "error");
    }
  }

  function onAccountClick(ev) {
    const btn = ev.target.closest("button");
    if (!btn) return;
    const d = btn.dataset;
    const a = accounts.find((x) => x.id === (d.accountEdit || d.accountToggle || d.accountDelete));
    if (!a) return;
    if (d.accountEdit) openForm(a);
    else if (d.accountToggle) toggleAccount(a, btn);
    else deleteAccount(a, btn);
  }

  /* ---- ride QR payments ---- */

  const STATUS = {
    submitted: ["badge-pending", "To check"],
    approved: ["badge-delivered", "Approved"],
    rejected: ["badge-cancelled", "Rejected"],
    cancelled: ["badge-out", "Paid in cash"],
  };

  function renderPayments() {
    const filter = $("filter-qr-payments").value;
    const list = payments
      .filter((p) => !filter || p.status === filter)
      // Oldest waiting payment first: that rider has waited longest.
      .sort((a, b) => (filter === "submitted" ? 1 : -1) * (millis(a.submittedAt) - millis(b.submittedAt)));
    const tbody = document.querySelector("#table-qr-payments tbody");
    tbody.innerHTML = list.length === 0
      ? `<tr><td colspan="7"><div class="empty-state">${filter === "submitted" ? "No QR payments to check." : "No QR payments yet."}</div></td></tr>`
      : list.map((p) => {
          const id = escapeHtml(p.id);
          const [cls, label] = STATUS[p.status] || ["badge-out", p.status];
          const dup = (p.duplicateTripIds || []).length
            ? `<br /><span class="badge badge-cancelled">Same reference used on ${p.duplicateTripIds.length} other ride(s)</span>`
            : "";
          const note = p.rejectReason || p.lastRejectReason;
          return `<tr>
            <td data-label="Ride"><strong>${escapeHtml(p.tripNumber || p.id)}</strong></td>
            <td data-label="Rider">${escapeHtml(riderName(p.riderId))}</td>
            <td data-label="Amount"><strong>${escapeHtml(fmtMoney(p.amountLkr))}</strong></td>
            <td data-label="Reference">${escapeHtml(p.reference || "—")}${dup}</td>
            <td data-label="Sent">${escapeHtml(fmtTs(p.submittedAt))}</td>
            <td data-label="Status"><span class="badge ${cls}">${escapeHtml(label)}</span>${note ? `<br /><small>${p.status === "submitted" ? "Rejected before: " : ""}${escapeHtml(note)}</small>` : ""}</td>
            <td class="row-actions" data-label="Actions">
              ${p.slipPath ? `<button type="button" class="btn btn-ghost btn-sm" data-qr-slip="${id}">View slip</button>` : ""}
              ${p.status === "submitted" ? `<button type="button" class="btn btn-primary btn-sm" data-qr-approve="${id}">Approve</button>
              <button type="button" class="btn btn-ghost btn-sm" data-qr-reject="${id}">Reject</button>` : ""}
            </td>
          </tr>`;
        }).join("");
  }

  async function viewSlip(p) {
    // Opened before the await, or the browser blocks it as a popup.
    const tab = window.open("", "_blank");
    if (tab) tab.opener = null;
    try {
      const url = await firebase.storage().ref(p.slipPath).getDownloadURL();
      if (tab) tab.location.href = url;
      else window.location.assign(url);
    } catch (e) {
      console.error(e);
      if (tab) tab.close();
      toast("Could not open the slip photo.", "error");
    }
  }

  async function review(p, approve, btn) {
    const label = `${fmtMoney(p.amountLkr)} for ${p.tripNumber || "this ride"}`;
    const payload = { tripId: p.id };
    if (approve) {
      if (!confirm(`Did ${label} arrive in the bank account?\nThe rider's share goes to their wallet.`)) return;
    } else {
      const reason = prompt("Why is it rejected? The rider and customer will see this.", "Payment not found in our bank account.");
      if (reason === null) return;
      if (!reason.trim()) {
        toast("Write why it is rejected.", "error");
        return;
      }
      payload.reason = reason.trim();
    }
    btn.disabled = true;
    try {
      await callAdmin(approve ? "adminApproveRideQrPayment" : "adminRejectRideQrPayment", payload);
      toast(approve ? "Payment approved." : "Payment rejected.", "success");
    } catch (e) {
      btn.disabled = false;
      toast(e.message, "error");
    }
  }

  function onPaymentClick(ev) {
    const btn = ev.target.closest("button");
    if (!btn) return;
    const d = btn.dataset;
    const p = payments.find((x) => x.id === (d.qrSlip || d.qrApprove || d.qrReject));
    if (!p) return;
    if (d.qrSlip) viewSlip(p);
    else review(p, Boolean(d.qrApprove), btn);
  }

  /* ---- rides the customer didn't pay for ---- */

  function renderUnpaid() {
    const tbody = document.querySelector("#table-unpaid-rides tbody");
    tbody.innerHTML = unpaid.length === 0
      ? '<tr><td colspan="6"><div class="empty-state">No unpaid rides reported.</div></td></tr>'
      : unpaid.map((a) => `<tr>
          <td data-label="Ride"><strong>${escapeHtml(a.tripNumber || a.tripId)}</strong></td>
          <td data-label="Rider">${escapeHtml(riderName(a.riderId))}</td>
          <td data-label="Customer phone">${escapeHtml(a.customerPhone || "—")}</td>
          <td data-label="Fare"><strong>${escapeHtml(fmtMoney(a.fareLkr))}</strong></td>
          <td data-label="Reported">${escapeHtml(fmtTs(a.createdAt))}</td>
          <td class="row-actions" data-label="Actions"><button type="button" class="btn btn-ghost btn-sm" data-unpaid-done="${escapeHtml(a.id)}">Mark handled</button></td>
        </tr>`).join("");
  }

  async function onUnpaidClick(ev) {
    const btn = ev.target.closest("button[data-unpaid-done]");
    if (!btn) return;
    if (!confirm("Remove this from the list? The ride itself stays unpaid.")) return;
    btn.disabled = true;
    try {
      await db.collection("admin_alerts").doc(btn.dataset.unpaidDone).update({
        status: "handled",
        read: true,
        handledBy: firebase.auth().currentUser.uid,
        handledAt: firebase.firestore.FieldValue.serverTimestamp(),
      });
      toast("Marked as handled.", "success");
    } catch (e) {
      btn.disabled = false;
      toast(e.message, "error");
    }
  }

  /* ---- PayHere switch ---- */

  async function togglePayHere(ev) {
    const box = ev.target;
    const enabled = box.checked;
    const ask = enabled
      ? "Show \"Pay online\" to customers when they book a ride? Only do this once PayHere has approved your account."
      : "Hide \"Pay online\" from customers?";
    if (!confirm(ask)) {
      box.checked = !enabled;
      return;
    }
    box.disabled = true;
    try {
      await callAdmin("adminSetRidePayHere", { enabled });
      toast(enabled ? "Pay online is now shown." : "Pay online is now hidden.", "success");
      loadLog();
    } catch (e) {
      box.checked = !enabled;
      toast(e.message, "error");
    } finally {
      box.disabled = false;
    }
  }

  /* ---- change log ---- */

  const ACTIONS = {
    payment_account_added: "Added",
    payment_account_updated: "Changed",
    payment_account_deleted: "Deleted",
    ride_payhere_toggled: "Pay online",
  };
  const FIELDS = {
    bankName: "Bank",
    accountName: "Account name",
    accountNumber: "Account number",
    branch: "Branch",
    qrImageUrl: "QR image",
    active: "Shown",
    sortOrder: "Order",
    ridePayHereEnabled: "Pay online",
  };

  function changeText(e) {
    const before = e.before || {};
    const after = e.after || {};
    const show = (k, v) => {
      if (k === "qrImageUrl") return v ? "set" : "none";
      if (typeof v === "boolean") return v ? "Yes" : "No";
      return v === undefined || v === "" ? "—" : String(v);
    };
    return Object.keys(FIELDS)
      .filter((k) => (k in before || k in after) && before[k] !== after[k])
      .map((k) => {
        if (k === "qrImageUrl" && before[k] && after[k]) return "QR image: replaced";
        return `${FIELDS[k]}: ${show(k, before[k])} → ${show(k, after[k])}`;
      })
      .join("\n") || "No change";
  }

  async function loadLog() {
    const host = $("payment-accounts-log");
    try {
      const col = db.collection("admin_audit_log");
      const [acc, cfg] = await Promise.all([
        col.where("targetType", "==", "payment_account").get(),
        col.where("targetId", "==", "payments").get(),
      ]);
      const rows = [...acc.docs, ...cfg.docs]
        .map((d) => d.data())
        .filter((e) => ACTIONS[e.action])
        .sort((a, b) => millis(b.createdAt) - millis(a.createdAt))
        .slice(0, 30);
      const uids = [...new Set(rows.map((r) => r.actorUid))];
      const names = Object.fromEntries(await Promise.all(uids.map(async (uid) => {
        const data = (await db.collection("customers").doc(uid).get()).data() || {};
        return [uid, data.displayName || data.name || data.email || uid];
      })));
      host.innerHTML = rows.length === 0
        ? '<p class="panel-sub">No changes yet.</p>'
        : `<div class="table-wrap table-responsive"><table><thead><tr><th>When</th><th>Who</th><th>What</th><th>Details</th></tr></thead><tbody>${rows.map((e) => `<tr>
            <td data-label="When">${escapeHtml(fmtTs(e.createdAt))}</td>
            <td data-label="Who">${escapeHtml(names[e.actorUid])}</td>
            <td data-label="What">${escapeHtml(ACTIONS[e.action])}</td>
            <td data-label="Details" style="white-space:pre-line">${escapeHtml(changeText(e))}</td></tr>`).join("")}</tbody></table></div>`;
    } catch (e) {
      console.error(e);
      host.innerHTML = '<p class="panel-sub">Could not load the change log.</p>';
    }
  }

  /* ---- lifecycle ---- */

  let wired = false;
  function wire() {
    if (wired) return;
    wired = true;
    $("btn-pay-acc-add").addEventListener("click", () => openForm(null));
    $("btn-pay-acc-cancel").addEventListener("click", closeForm);
    $("form-payment-account").addEventListener("submit", saveAccount);
    $("pay-acc-qr").addEventListener("change", pickQr);
    $("btn-pay-acc-qr-clear").addEventListener("click", () => {
      pickedFile = null;
      editingQrUrl = "";
      $("pay-acc-qr").value = "";
      showPreview("");
    });
    $("table-payment-accounts").addEventListener("click", onAccountClick);
    $("table-qr-payments").addEventListener("click", onPaymentClick);
    $("filter-qr-payments").addEventListener("change", renderPayments);
    $("table-unpaid-rides").addEventListener("click", onUnpaidClick);
    $("ride-payhere-enabled").addEventListener("change", togglePayHere);
  }

  window.stopBankQrListeners = function () {
    unsubs.forEach((u) => u());
    unsubs = [];
  };

  window.startBankQrListeners = async function () {
    wire();
    window.stopBankQrListeners();
    if (!cache.riders || cache.riders.length === 0) await loadRiders();
    const failed = (what) => (e) => {
      console.error(e);
      toast(`Could not load ${what}.`, "error");
    };
    const pending = new Map();
    const recent = new Map();
    const merge = (target) => (snap) => {
      target.clear();
      snap.docs.forEach((d) => target.set(d.id, { id: d.id, ...d.data() }));
      // Waiting ones have their own query so an old one never drops off the end.
      payments = [...new Map([...recent, ...pending]).values()];
      renderPayments();
    };
    const qr = db.collection("qr_payments");
    unsubs = [
      db.collection("payment_accounts").onSnapshot((snap) => {
        accounts = snap.docs.map((d) => ({ id: d.id, ...d.data() }))
          .sort((a, b) => (a.sortOrder || 0) - (b.sortOrder || 0) || millis(a.createdAt) - millis(b.createdAt));
        renderAccounts();
      }, failed("bank accounts")),
      qr.orderBy("submittedAt", "desc").limit(100).onSnapshot(merge(recent), failed("QR payments")),
      qr.where("status", "==", "submitted").onSnapshot(merge(pending), failed("QR payments")),
      db.collection("admin_alerts").where("type", "==", "ride_not_paid").where("status", "==", "open").onSnapshot((snap) => {
        unpaid = snap.docs.map((d) => ({ id: d.id, ...d.data() }))
          .sort((a, b) => millis(b.createdAt) - millis(a.createdAt));
        renderUnpaid();
      }, failed("unpaid rides")),
      db.collection("platform_config").doc("payments").onSnapshot((snap) => {
        $("ride-payhere-enabled").checked = snap.exists && snap.data().ridePayHereEnabled === true;
      }, failed("the pay online setting")),
    ];
    loadLog();
  };
})();
