/**
 * BRUM Admin — Support views (customer + vendor chat).
 *
 * Cut out of js/app.js verbatim (safe-views modularization). No behavior change.
 * The listener/active-thread state moved here with the code that owns it.
 *
 * Depends on globals exposed by app.js: db, auth, cache, COL, FS_GET_SERVER,
 * escapeHtml, fmtDateTime, tsMillis, toast.
 */
(function () {
  let supportThreadsUnsub = null;
  let supportMessagesUnsub = null;
  let activeSupportThreadId = null;
  let vendorSupportThreadsUnsub = null;
  let vendorSupportMessagesUnsub = null;
  let activeVendorSupportThreadId = null;

  /**
   * Customer <-> support chat. One thread per customer (doc id = customer
   * uid) at support_threads/{customerId}, with a messages subcollection.
   * Aggregate fields (lastMessage*, unreadByStaff/unreadByCustomer, status,
   * customer snapshot) are owned by the onSupportMessageCreated Cloud
   * Function (functions/src/supportChat.ts) — this page only ever appends a
   * `senderType: "staff"` message doc and toggles `status`; it never writes
   * the aggregate fields directly, so it can't drift from what the function
   * computes.
   */
  function countUnreadSupportThreads() {
    return cache.supportThreads.filter((t) => Number(t.unreadByStaff || 0) > 0).length;
  }

  function updatePendingSupportNavBadge() {
    const n = countUnreadSupportThreads();
    const navBadge = document.getElementById("nav-pending-support");
    if (navBadge) {
      if (n > 0) {
        navBadge.textContent = String(n);
        navBadge.hidden = false;
      } else {
        navBadge.hidden = true;
      }
    }
  }

  async function loadSupportThreads() {
    if (!db) return;
    try {
      const snap = await db
        .collection(COL.supportThreads)
        .orderBy("lastMessageAt", "desc")
        .limit(200)
        .get(FS_GET_SERVER);
      cache.supportThreads = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    } catch (_) {
      const snap = await db.collection(COL.supportThreads).limit(200).get(FS_GET_SERVER);
      cache.supportThreads = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      cache.supportThreads.sort((a, b) => tsMillis(b.lastMessageAt) - tsMillis(a.lastMessageAt));
    }
    updatePendingSupportNavBadge();
  }

  /** Resolves once the first snapshot has rendered, then keeps listening live. */
  function startSupportThreadsListener() {
    stopSupportThreadsListener();
    return new Promise((resolve) => {
      let settled = false;
      supportThreadsUnsub = db
        .collection(COL.supportThreads)
        .orderBy("lastMessageAt", "desc")
        .limit(200)
        .onSnapshot(
          (snap) => {
            cache.supportThreads = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
            updatePendingSupportNavBadge();
            renderSupportThreads();
            if (!settled) {
              settled = true;
              resolve();
            }
          },
          (err) => {
            toast(err.message || String(err), "error");
            if (!settled) {
              settled = true;
              resolve();
            }
          }
        );
    });
  }

  function stopSupportThreadsListener() {
    if (typeof supportThreadsUnsub === "function") {
      try {
        supportThreadsUnsub();
      } catch (_) {}
    }
    supportThreadsUnsub = null;
  }

  function stopSupportMessagesListener() {
    if (typeof supportMessagesUnsub === "function") {
      try {
        supportMessagesUnsub();
      } catch (_) {}
    }
    supportMessagesUnsub = null;
  }

  function stopSupportListeners() {
    stopSupportThreadsListener();
    stopSupportMessagesListener();
    activeSupportThreadId = null;
  }

  function supportThreadDisplayName(t) {
    return String(t.customerName || "").trim() || "Customer";
  }

  function activeSupportThread() {
    return cache.supportThreads.find((t) => t.id === activeSupportThreadId) || null;
  }

  function renderSupportThreads() {
    const wrap = document.getElementById("support-thread-list");
    if (!wrap) return;
    const q = (document.getElementById("filter-support-threads")?.value || "").trim().toLowerCase();
    let threads = cache.supportThreads.slice();
    if (q) {
      threads = threads.filter((t) => {
        const hay = `${supportThreadDisplayName(t)} ${t.customerPhone || ""} ${t.lastMessageText || ""}`.toLowerCase();
        return hay.includes(q);
      });
    }
    if (threads.length === 0) {
      wrap.innerHTML = `<div class="empty-state">No support conversations yet.</div>`;
      return;
    }
    wrap.innerHTML = threads
      .map((t) => {
        const unread = Number(t.unreadByStaff || 0) > 0;
        const active = t.id === activeSupportThreadId;
        const preview = escapeHtml(String(t.lastMessageText || "").slice(0, 80));
        const closed = String(t.status || "open") === "closed";
        return `
          <button type="button" class="support-thread-item${active ? " active" : ""}${unread ? " unread" : ""}" data-thread-id="${t.id}">
            <div class="support-thread-item-top">
              <span class="support-thread-name">${escapeHtml(supportThreadDisplayName(t))}</span>
              <span class="support-thread-time">${fmtDateTime(t.lastMessageAt)}</span>
            </div>
            <div class="support-thread-item-bottom">
              <span class="support-thread-preview">${preview || "&nbsp;"}</span>
              ${unread ? '<span class="support-unread-dot"></span>' : ""}
            </div>
            ${closed ? '<span class="badge badge-cancelled">Closed</span>' : ""}
          </button>`;
      })
      .join("");
  }

  function renderSupportConversationHeader() {
    const header = document.getElementById("support-conversation-header");
    if (!header) return;
    const t = activeSupportThread();
    if (!t) {
      header.innerHTML = "";
      return;
    }
    const closed = String(t.status || "open") === "closed";
    header.innerHTML = `
      <div>
        <strong>${escapeHtml(supportThreadDisplayName(t))}</strong>
        <div class="support-conversation-sub">${escapeHtml(t.customerPhone || "—")}</div>
      </div>
      <button type="button" id="btn-toggle-support-thread-status" class="btn btn-ghost btn-sm" style="width: auto">
        ${closed ? "Reopen" : "Mark closed"}
      </button>`;
    document.getElementById("btn-toggle-support-thread-status")?.addEventListener("click", () => {
      toggleActiveSupportThreadStatus().catch((e) => toast(e.message || String(e), "error"));
    });
  }

  async function toggleActiveSupportThreadStatus() {
    const t = activeSupportThread();
    if (!t) return;
    const nextStatus = String(t.status || "open") === "closed" ? "open" : "closed";
    await db.collection(COL.supportThreads).doc(t.id).update({ status: nextStatus });
    toast(nextStatus === "closed" ? "Conversation closed." : "Conversation reopened.", "success");
  }

  function renderSupportMessages(messages) {
    const list = document.getElementById("support-messages");
    if (!list) return;
    if (messages.length === 0) {
      list.innerHTML = `<div class="empty-state">No messages yet.</div>`;
      return;
    }
    list.innerHTML = messages
      .map((m) => {
        const fromStaff = String(m.senderType || "") === "staff";
        return `
          <div class="support-bubble-row ${fromStaff ? "from-staff" : "from-customer"}">
            <div class="support-bubble">${escapeHtml(m.text || "")}</div>
            <div class="support-bubble-time">${fmtDateTime(m.createdAt)}</div>
          </div>`;
      })
      .join("");
    list.scrollTop = list.scrollHeight;
  }

  function openSupportThread(customerId) {
    if (!customerId || customerId === activeSupportThreadId) return;
    activeSupportThreadId = customerId;
    stopSupportMessagesListener();
    renderSupportThreads();
    renderSupportConversationHeader();
    const list = document.getElementById("support-messages");
    if (list) list.innerHTML = `<div class="empty-state">Loading messages…</div>`;

    supportMessagesUnsub = db
      .collection(COL.supportThreads)
      .doc(customerId)
      .collection("messages")
      .orderBy("createdAt")
      .limitToLast(200)
      .onSnapshot(
        (snap) => {
          const messages = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
          renderSupportMessages(messages);
        },
        (err) => toast(err.message || String(err), "error")
      );

    db.collection(COL.supportThreads)
      .doc(customerId)
      .update({ unreadByStaff: 0 })
      .catch(() => {});
  }

  async function sendActiveSupportReply() {
    const input = document.getElementById("support-reply-input");
    if (!input || !activeSupportThreadId) return;
    const text = input.value.trim();
    if (!text) return;
    input.value = "";
    input.disabled = true;
    try {
      await db
        .collection(COL.supportThreads)
        .doc(activeSupportThreadId)
        .collection("messages")
        .add({
          senderId: auth.currentUser ? auth.currentUser.uid : "support",
          senderType: "staff",
          text,
          createdAt: firebase.firestore.FieldValue.serverTimestamp(),
        });
    } catch (e) {
      input.value = text;
      toast(e.message || String(e), "error");
    } finally {
      input.disabled = false;
      input.focus();
    }
  }

  /**
   * Vendor <-> support chat. Same shape as the customer support chat above,
   * one thread per shop (doc id = vendor doc id) at
   * vendor_support_threads/{vendorId}, with a messages subcollection.
   * Aggregate fields are owned by onVendorSupportMessageCreated
   * (functions/src/supportChat.ts) — this panel only ever appends a
   * `senderType: "staff"` message doc and toggles `status`.
   */
  function countUnreadVendorSupportThreads() {
    return cache.vendorSupportThreads.filter((t) => Number(t.unreadByStaff || 0) > 0).length;
  }

  function updatePendingVendorSupportNavBadge() {
    const n = countUnreadVendorSupportThreads();
    const navBadge = document.getElementById("nav-pending-vendor-support");
    if (navBadge) {
      if (n > 0) {
        navBadge.textContent = String(n);
        navBadge.hidden = false;
      } else {
        navBadge.hidden = true;
      }
    }
  }

  /** Resolves once the first snapshot has rendered, then keeps listening live. */
  function startVendorSupportThreadsListener() {
    stopVendorSupportThreadsListener();
    return new Promise((resolve) => {
      let settled = false;
      vendorSupportThreadsUnsub = db
        .collection(COL.vendorSupportThreads)
        .orderBy("lastMessageAt", "desc")
        .limit(200)
        .onSnapshot(
          (snap) => {
            cache.vendorSupportThreads = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
            updatePendingVendorSupportNavBadge();
            renderVendorSupportThreads();
            if (!settled) {
              settled = true;
              resolve();
            }
          },
          (err) => {
            toast(err.message || String(err), "error");
            if (!settled) {
              settled = true;
              resolve();
            }
          }
        );
    });
  }

  function stopVendorSupportThreadsListener() {
    if (typeof vendorSupportThreadsUnsub === "function") {
      try {
        vendorSupportThreadsUnsub();
      } catch (_) {}
    }
    vendorSupportThreadsUnsub = null;
  }

  function stopVendorSupportMessagesListener() {
    if (typeof vendorSupportMessagesUnsub === "function") {
      try {
        vendorSupportMessagesUnsub();
      } catch (_) {}
    }
    vendorSupportMessagesUnsub = null;
  }

  function stopVendorSupportListeners() {
    stopVendorSupportThreadsListener();
    stopVendorSupportMessagesListener();
    activeVendorSupportThreadId = null;
  }

  function vendorSupportThreadDisplayName(t) {
    return String(t.vendorName || "").trim() || "Shop";
  }

  function activeVendorSupportThread() {
    return cache.vendorSupportThreads.find((t) => t.id === activeVendorSupportThreadId) || null;
  }

  function renderVendorSupportThreads() {
    const wrap = document.getElementById("vendor-support-thread-list");
    if (!wrap) return;
    const q = (document.getElementById("filter-vendor-support-threads")?.value || "").trim().toLowerCase();
    let threads = cache.vendorSupportThreads.slice();
    if (q) {
      threads = threads.filter((t) => {
        const hay = `${vendorSupportThreadDisplayName(t)} ${t.vendorPhone || ""} ${t.lastMessageText || ""}`.toLowerCase();
        return hay.includes(q);
      });
    }
    if (threads.length === 0) {
      wrap.innerHTML = `<div class="empty-state">No vendor conversations yet.</div>`;
      return;
    }
    wrap.innerHTML = threads
      .map((t) => {
        const unread = Number(t.unreadByStaff || 0) > 0;
        const active = t.id === activeVendorSupportThreadId;
        const preview = escapeHtml(String(t.lastMessageText || "").slice(0, 80));
        const closed = String(t.status || "open") === "closed";
        return `
          <button type="button" class="support-thread-item${active ? " active" : ""}${unread ? " unread" : ""}" data-vendor-thread-id="${t.id}">
            <div class="support-thread-item-top">
              <span class="support-thread-name">${escapeHtml(vendorSupportThreadDisplayName(t))}</span>
              <span class="support-thread-time">${fmtDateTime(t.lastMessageAt)}</span>
            </div>
            <div class="support-thread-item-bottom">
              <span class="support-thread-preview">${preview || "&nbsp;"}</span>
              ${unread ? '<span class="support-unread-dot"></span>' : ""}
            </div>
            ${closed ? '<span class="badge badge-cancelled">Closed</span>' : ""}
          </button>`;
      })
      .join("");
  }

  function renderVendorSupportConversationHeader() {
    const header = document.getElementById("vendor-support-conversation-header");
    if (!header) return;
    const t = activeVendorSupportThread();
    if (!t) {
      header.innerHTML = "";
      return;
    }
    const closed = String(t.status || "open") === "closed";
    header.innerHTML = `
      <div>
        <strong>${escapeHtml(vendorSupportThreadDisplayName(t))}</strong>
        <div class="support-conversation-sub">${escapeHtml(t.vendorPhone || "—")}</div>
      </div>
      <button type="button" id="btn-toggle-vendor-support-thread-status" class="btn btn-ghost btn-sm" style="width: auto">
        ${closed ? "Reopen" : "Mark closed"}
      </button>`;
    document.getElementById("btn-toggle-vendor-support-thread-status")?.addEventListener("click", () => {
      toggleActiveVendorSupportThreadStatus().catch((e) => toast(e.message || String(e), "error"));
    });
  }

  async function toggleActiveVendorSupportThreadStatus() {
    const t = activeVendorSupportThread();
    if (!t) return;
    const nextStatus = String(t.status || "open") === "closed" ? "open" : "closed";
    await db.collection(COL.vendorSupportThreads).doc(t.id).update({ status: nextStatus });
    toast(nextStatus === "closed" ? "Conversation closed." : "Conversation reopened.", "success");
  }

  function renderVendorSupportMessages(messages) {
    const list = document.getElementById("vendor-support-messages");
    if (!list) return;
    if (messages.length === 0) {
      list.innerHTML = `<div class="empty-state">No messages yet.</div>`;
      return;
    }
    list.innerHTML = messages
      .map((m) => {
        const fromStaff = String(m.senderType || "") === "staff";
        return `
          <div class="support-bubble-row ${fromStaff ? "from-staff" : "from-customer"}">
            <div class="support-bubble">${escapeHtml(m.text || "")}</div>
            <div class="support-bubble-time">${fmtDateTime(m.createdAt)}</div>
          </div>`;
      })
      .join("");
    list.scrollTop = list.scrollHeight;
  }

  function openVendorSupportThread(vendorId) {
    if (!vendorId || vendorId === activeVendorSupportThreadId) return;
    activeVendorSupportThreadId = vendorId;
    stopVendorSupportMessagesListener();
    renderVendorSupportThreads();
    renderVendorSupportConversationHeader();
    const list = document.getElementById("vendor-support-messages");
    if (list) list.innerHTML = `<div class="empty-state">Loading messages…</div>`;

    vendorSupportMessagesUnsub = db
      .collection(COL.vendorSupportThreads)
      .doc(vendorId)
      .collection("messages")
      .orderBy("createdAt")
      .limitToLast(200)
      .onSnapshot(
        (snap) => {
          const messages = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
          renderVendorSupportMessages(messages);
        },
        (err) => toast(err.message || String(err), "error")
      );

    db.collection(COL.vendorSupportThreads)
      .doc(vendorId)
      .update({ unreadByStaff: 0 })
      .catch(() => {});
  }

  async function sendActiveVendorSupportReply() {
    const input = document.getElementById("vendor-support-reply-input");
    if (!input || !activeVendorSupportThreadId) return;
    const text = input.value.trim();
    if (!text) return;
    input.value = "";
    input.disabled = true;
    try {
      await db
        .collection(COL.vendorSupportThreads)
        .doc(activeVendorSupportThreadId)
        .collection("messages")
        .add({
          senderId: auth.currentUser ? auth.currentUser.uid : "support",
          senderType: "staff",
          text,
          createdAt: firebase.firestore.FieldValue.serverTimestamp(),
        });
    } catch (e) {
      input.value = text;
      toast(e.message || String(e), "error");
    } finally {
      input.disabled = false;
      input.focus();
    }
  }

  window.countUnreadSupportThreads = countUnreadSupportThreads;
  window.updatePendingSupportNavBadge = updatePendingSupportNavBadge;
  window.startSupportThreadsListener = startSupportThreadsListener;
  window.stopSupportListeners = stopSupportListeners;
  window.renderSupportThreads = renderSupportThreads;
  window.openSupportThread = openSupportThread;
  window.sendActiveSupportReply = sendActiveSupportReply;
  window.countUnreadVendorSupportThreads = countUnreadVendorSupportThreads;
  window.updatePendingVendorSupportNavBadge = updatePendingVendorSupportNavBadge;
  window.startVendorSupportThreadsListener = startVendorSupportThreadsListener;
  window.stopVendorSupportListeners = stopVendorSupportListeners;
  window.renderVendorSupportThreads = renderVendorSupportThreads;
  window.openVendorSupportThread = openVendorSupportThread;
  window.sendActiveVendorSupportReply = sendActiveVendorSupportReply;
})();
