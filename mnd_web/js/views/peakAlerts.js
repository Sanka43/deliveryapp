/**
 * BRUM Admin — Peak alerts view: config (platform_config/peak_alerts),
 * send stats + 30-min conversion (getPeakAlertStats callable) and manual
 * area broadcast (sendManualPeakAlert callable, audited server-side).
 *
 * Depends on globals from app.js: db, callAdmin, toast, escapeHtml.
 * Defaults/ranges mirror functions/src/peakAlertsLogic.ts readPeakConfig;
 * the server clamps out-of-range values back to defaults anyway.
 */
(function () {
  const FIELDS = [
    { key: "threshold", label: "Demand ÷ supply threshold", def: 2, min: 0.1, max: 100, step: 0.1 },
    { key: "minDemand", label: "Min demand per cell", def: 3, min: 1, max: 1000, step: 1, int: true },
    { key: "radiusKm", label: "Alert radius (km)", def: 5, min: 0.5, max: 50, step: 0.5 },
    { key: "cooldownMin", label: "Cooldown per rider (min)", def: 45, min: 0, max: 1440, step: 1 },
    { key: "dailyCap", label: "Max alerts per rider / day", def: 4, min: 0, max: 50, step: 1, int: true },
    { key: "quietStartHour", label: "Quiet hours start (0–23, Colombo)", def: 23, min: 0, max: 23, step: 1, int: true },
    { key: "quietEndHour", label: "Quiet hours end (0–23, Colombo)", def: 6, min: 0, max: 23, step: 1, int: true },
    { key: "windowMin", label: "Demand window (min)", def: 15, min: 1, max: 180, step: 1 },
  ];
  const ref = () => db.collection("platform_config").doc("peak_alerts");
  const $ = (id) => document.getElementById(id);

  function renderForm(data) {
    const host = $("peak-config-fields");
    host.innerHTML = FIELDS.map((f) => {
      const v = data[f.key] !== undefined && data[f.key] !== null ? data[f.key] : f.def;
      return `<label class="field"><span>${escapeHtml(f.label)} <small style="opacity:.6">(default ${f.def})</small></span>
        <input type="number" id="peak-cfg-${f.key}" value="${escapeHtml(String(v))}" min="${f.min}" max="${f.max}" step="${f.step}" required /></label>`;
    }).join("");
    $("peak-cfg-enabled").checked = data.enabled !== false;
  }

  async function loadConfig() {
    try {
      const snap = await ref().get();
      renderForm(snap.exists ? snap.data() : {});
    } catch (e) {
      console.error(e);
      toast("Could not load peak alert settings.", "error");
    }
  }

  async function saveConfig(ev) {
    ev.preventDefault();
    const out = { enabled: $("peak-cfg-enabled").checked };
    for (const f of FIELDS) {
      const raw = $(`peak-cfg-${f.key}`).value.trim();
      const n = Number(raw);
      if (raw === "" || !Number.isFinite(n) || n < f.min || n > f.max || (f.int && !Number.isInteger(n))) {
        toast(`${f.label}: enter ${f.int ? "a whole number" : "a number"} between ${f.min} and ${f.max}.`, "error");
        $(`peak-cfg-${f.key}`).focus();
        return;
      }
      out[f.key] = n;
    }
    try {
      await ref().set({ ...out, updatedAt: firebase.firestore.FieldValue.serverTimestamp() }, { merge: true });
      toast("Peak alert settings saved.", "success");
    } catch (e) {
      console.error(e);
      toast("Save failed — admin access required.", "error");
    }
  }

  const pct = (r) => (r === null || r === undefined ? "—" : `${Math.round(r * 100)}%`);

  async function loadStats() {
    const host = $("peak-stats");
    host.innerHTML = `<p class="panel-sub">Loading…</p>`;
    try {
      const s = await callAdmin("getPeakAlertStats", {});
      const tile = (title, b) => `<div class="panel" style="flex:1 1 220px;margin:0">
        <div class="panel-sub" style="margin:0">${title}</div>
        <div style="font-size:1.8rem;font-weight:800">${b.sent}</div>
        <div class="panel-sub" style="margin:0">alerts · ${b.uniqueRiders} riders · ${b.manual} manual</div>
        <div style="margin-top:6px"><strong>${b.converted}</strong> went online ≤ ${s.conversionWindowMin} min (${pct(b.conversionRate)})</div></div>`;
      const rows = s.daily.map((d) => `<tr><td>${escapeHtml(d.dayKey)}</td><td>${d.sent}</td><td>${d.converted}</td><td>${pct(d.sent ? d.converted / d.sent : null)}</td></tr>`).join("");
      host.innerHTML = `<div style="display:flex;gap:12px;flex-wrap:wrap">${tile("Today", s.today)}${tile("Last 7 days", s.last7d)}</div>
        <div class="table-wrap" style="margin-top:12px"><table><thead><tr><th>Day (Colombo)</th><th>Sent</th><th>Went online</th><th>Conversion</th></tr></thead><tbody>${rows}</tbody></table></div>`;
    } catch (e) {
      host.innerHTML = `<p class="panel-sub">${escapeHtml(e.message || "Could not load stats.")}</p>`;
    }
  }

  async function sendBroadcast(ev) {
    ev.preventDefault();
    const lat = Number($("peak-bc-lat").value);
    const lng = Number($("peak-bc-lng").value);
    if (!Number.isFinite(lat) || !Number.isFinite(lng) || !lat || !lng) {
      toast("Enter the area's latitude and longitude.", "error");
      return;
    }
    const payload = {
      lat, lng,
      radiusKm: $("peak-bc-radius").value.trim() || undefined,
      label: $("peak-bc-label").value.trim() || undefined,
      title: $("peak-bc-title").value.trim() || undefined,
      body: $("peak-bc-body").value.trim() || undefined,
    };
    if (!confirm("Send a peak alert push to eligible offline riders near this area?")) return;
    const btn = $("btn-peak-bc-send");
    btn.disabled = true;
    try {
      const r = await callAdmin("sendManualPeakAlert", payload);
      toast(`Sent to ${r.sent} rider(s)${r.failed ? `, ${r.failed} failed` : ""}.`, r.sent ? "success" : "info");
      loadStats();
    } catch (e) {
      toast(e.message || "Broadcast failed.", "error");
    } finally {
      btn.disabled = false;
    }
  }

  let wired = false;
  window.loadPeakAlerts = async function () {
    if (!wired) {
      wired = true;
      $("form-peak-config").addEventListener("submit", saveConfig);
      $("form-peak-broadcast").addEventListener("submit", sendBroadcast);
      $("btn-peak-stats-refresh").addEventListener("click", loadStats);
    }
    await Promise.all([loadConfig(), loadStats()]);
  };
})();
