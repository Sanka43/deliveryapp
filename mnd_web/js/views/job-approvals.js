/**
 * BRUM Admin — Job post approvals (pending-approval queue only).
 *
 * Cut out of js/app.js verbatim (Phase 2 file-split). The other two
 * panels in the Job approvals view — Published jobs, Reported jobs —
 * are unrelated tables (renderPublishedJobs/renderJobReports) and stay
 * in app.js; only the pending-approval card-list moved.
 *
 * Depends on globals exposed by app.js: cache, escapeHtml, fmtTs,
 * approveJob, rejectJob.
 */
(function () {
  function renderJobApprovals() {
    const list = document.getElementById("job-approvals-list");
    if (!list) return;
    const pending = cache.jobs.filter((j) => String(j.status || "").toLowerCase() === "pending");
    list.innerHTML =
      pending.length === 0
        ? `<div class="empty-state">No job posts waiting for approval.</div>`
        : pending
            .map((j) => {
              const title = j.title || "—";
              const laborCount = j.availableLaborCount != null ? j.availableLaborCount : 1;
              const posterType = String(j.posterType || "user").toLowerCase() === "shop" ? "Shop" : "User";
              const imgHtml = j.imageUrl
                ? `<div style="margin-bottom:8px;"><img src="${escapeHtml(safeUrl(j.imageUrl))}" alt="Job flyer" style="max-height:120px; border-radius:6px; object-fit:cover; width:100%;" onerror="this.style.display='none'" /></div>`
                : "";
              const logoHtml = j.logoUrl
                ? `<img src="${escapeHtml(safeUrl(j.logoUrl))}" alt="Logo" style="width:20px; height:20px; border-radius:50%; vertical-align:middle; margin-right:4px; object-fit:cover; display:inline-block;" onerror="this.style.display='none'" />`
                : "";

              return `<div class="data-card">
        ${imgHtml}
        <div class="data-card__header">
          <span class="data-card__title">${escapeHtml(title)}</span>
          <span class="status-chip" style="background: var(--warning-soft); color: var(--warning)">Pending</span>
        </div>
        <div class="data-card__meta"><strong>${escapeHtml(posterType)}:</strong> ${logoHtml}${escapeHtml(j.companyName || "Employer")} · <strong>Type:</strong> ${escapeHtml(j.type || j.category || "—")}</div>
        <div class="data-card__meta"><strong>Openings:</strong> ${escapeHtml(laborCount)} worker(s) needed · <strong>Pay:</strong> ${escapeHtml(j.salary || "Negotiable")}</div>
        <div class="data-card__meta"><strong>Location:</strong> ${escapeHtml(j.location || "—")} · Posted ${escapeHtml(fmtTs(j.createdAt))}</div>
        ${j.description ? `<div class="data-card__meta" style="margin-top:4px; font-size:12px; color:var(--text-muted);">${escapeHtml(j.description)}</div>` : ""}
        <div class="data-card__actions" style="margin-top:10px;">
          <button type="button" class="btn btn-primary btn-sm u-w-auto" data-approve-job="${escapeHtml(j.id)}" aria-label="Approve job ${escapeHtml(title)}">Approve</button>
          <button type="button" class="btn btn-ghost btn-sm u-w-auto" data-reject-job="${escapeHtml(j.id)}" aria-label="Reject job ${escapeHtml(title)}">Reject</button>
        </div>
      </div>`;
            })
            .join("");
    list.querySelectorAll("[data-approve-job]").forEach((btn) => {
      btn.addEventListener("click", () => approveJob(btn.getAttribute("data-approve-job")));
    });
    list.querySelectorAll("[data-reject-job]").forEach((btn) => {
      btn.addEventListener("click", () => rejectJob(btn.getAttribute("data-reject-job")));
    });
  }

  window.renderJobApprovals = renderJobApprovals;
})();
