/**
 * BRUM Admin — zero-dependency SVG chart engine (Bento Light & Dark edition).
 *
 * CSP-safe (no CDN scripts, inline SVG only), themed via CSS custom properties,
 * with <title>/<desc> and visually-hidden .sr-only data tables for screen readers.
 */
(function (global) {
  function esc(s) {
    return global.MndDom ? global.MndDom.esc(s) : String(s == null ? "" : s);
  }

  function smoothPath(coords) {
    if (coords.length === 0) return "";
    if (coords.length === 1) return `M ${coords[0].x.toFixed(1)} ${coords[0].y.toFixed(1)}`;
    let d = `M ${coords[0].x.toFixed(1)} ${coords[0].y.toFixed(1)}`;
    for (let i = 0; i < coords.length - 1; i++) {
      const p0 = coords[i === 0 ? 0 : i - 1];
      const p1 = coords[i];
      const p2 = coords[i + 1];
      const p3 = coords[i + 2 < coords.length ? i + 2 : i + 1];
      const cp1x = p1.x + (p2.x - p0.x) / 6;
      const cp1y = p1.y + (p2.y - p0.y) / 6;
      const cp2x = p2.x - (p3.x - p1.x) / 6;
      const cp2y = p2.y - (p3.y - p1.y) / 6;
      d += ` C ${cp1x.toFixed(1)} ${cp1y.toFixed(1)}, ${cp2x.toFixed(1)} ${cp2y.toFixed(1)}, ${p2.x.toFixed(1)} ${p2.y.toFixed(1)}`;
    }
    return d;
  }

  function compactNum(v) {
    const n = Number(v) || 0;
    const abs = Math.abs(n);
    if (abs >= 1_000_000) return `${(n / 1_000_000).toFixed(1)}M`;
    if (abs >= 1_000) return `${(n / 1_000).toFixed(1)}k`;
    return String(Math.round(n));
  }

  function renderLineChart(el, points, opts) {
    if (!el) return;
    opts = opts || {};
    const width = opts.width || 560;
    const height = opts.height || 180;
    const padding = { top: 16, right: 16, bottom: 28, left: 8 };
    const innerW = width - padding.left - padding.right;
    const innerH = height - padding.top - padding.bottom;

    if (!points || points.length === 0) {
      el.innerHTML = '<p class="u-text-muted u-text-sm">No data yet.</p>';
      return;
    }

    const values = points.map((p) => Number(p.value) || 0);
    const maxV = Math.max(1, ...values);
    const stepX = points.length > 1 ? innerW / (points.length - 1) : 0;
    const coords = points.map((p, i) => ({
      x: padding.left + i * stepX,
      y: padding.top + innerH - ((Number(p.value) || 0) / maxV) * innerH,
      label: p.label,
      value: Number(p.value) || 0,
    }));

    const strokeColor = opts.color || "var(--cyan)";
    const pathD = smoothPath(coords);
    const floorY = (padding.top + innerH).toFixed(1);
    const areaD = `${pathD} L ${coords[coords.length - 1].x.toFixed(1)} ${floorY} L ${coords[0].x.toFixed(1)} ${floorY} Z`;

    const gridLines = opts.hideGrid
      ? ""
      : [0.5, 1]
          .map((f) => {
            const y = (padding.top + innerH * f).toFixed(1);
            return `<line x1="${padding.left}" y1="${y}" x2="${width - padding.right}" y2="${y}" stroke="var(--border)" stroke-width="1"/>`;
          })
          .join("");

    const lastIdx = coords.length - 1;
    const dots = coords
      .map((c, i) =>
        i === lastIdx
          ? `<circle cx="${c.x.toFixed(1)}" cy="${c.y.toFixed(1)}" r="7" fill="${strokeColor}" opacity="0.22"></circle>
             <circle cx="${c.x.toFixed(1)}" cy="${c.y.toFixed(1)}" r="4" fill="${strokeColor}" stroke="var(--surface)" stroke-width="2"><title>${esc(c.label)}: ${esc(String(c.value))}</title></circle>`
          : `<circle cx="${c.x.toFixed(1)}" cy="${c.y.toFixed(1)}" r="2.2" fill="var(--surface)" stroke="${strokeColor}" stroke-width="1.5"><title>${esc(c.label)}: ${esc(String(c.value))}</title></circle>`
      )
      .join("");

    const showEvery = coords.length > 10 ? Math.ceil(coords.length / 8) : 1;
    const xLabels = opts.hideLabels
      ? ""
      : coords
          .filter((_, i) => i % showEvery === 0 || i === coords.length - 1)
          .map(
            (c, i, arr) =>
              `<text x="${c.x.toFixed(1)}" y="${height - 8}" font-size="10" fill="var(--muted-2)" text-anchor="${i === 0 ? "start" : i === arr.length - 1 ? "end" : "middle"}">${esc(c.label)}</text>`
          )
          .join("");

    const titleId = (opts.id || "chart") + "-title";
    const descId = (opts.id || "chart") + "-desc";
    const gradId = titleId + "-fill";
    const tableRows = points.map((p) => `<tr><td>${esc(p.label)}</td><td>${esc(String(p.value))}</td></tr>`).join("");

    el.innerHTML = `
      <svg viewBox="0 0 ${width} ${height}" role="img" aria-labelledby="${titleId} ${descId}" style="width:100%;height:auto;display:block">
        <title id="${titleId}">${esc(opts.title || "Trend chart")}</title>
        <desc id="${descId}">${esc(opts.desc || "")}</desc>
        <defs>
          <linearGradient id="${gradId}" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stop-color="${strokeColor}" stop-opacity="0.26"></stop>
            <stop offset="100%" stop-color="${strokeColor}" stop-opacity="0"></stop>
          </linearGradient>
        </defs>
        ${gridLines}
        <path d="${areaD}" fill="url(#${gradId})" stroke="none"></path>
        <path d="${pathD}" fill="none" stroke="${strokeColor}" stroke-width="2.5" stroke-linecap="round"></path>
        ${dots}
        ${xLabels}
      </svg>
      <table class="sr-only">
        <caption>${esc(opts.title || "Trend chart")} — data table</caption>
        <thead><tr><th>${esc(opts.xLabel || "Label")}</th><th>${esc(opts.yLabel || "Value")}</th></tr></thead>
        <tbody>${tableRows}</tbody>
      </table>
    `;
  }

  function renderMultiLineChart(el, series, opts) {
    if (!el) return;
    opts = opts || {};
    const fmt = typeof opts.valueFormatter === "function" ? opts.valueFormatter : (v) => String(v);
    const width = opts.width || 560;
    const height = opts.height || 175;
    const padding = { top: 18, right: 16, bottom: 26, left: 10 };
    const innerW = width - padding.left - padding.right;
    const innerH = height - padding.top - padding.bottom;

    const pointCount = (series[0] && series[0].points && series[0].points.length) || 0;
    if (!series.length || pointCount === 0) {
      el.innerHTML = '<p class="u-text-muted u-text-sm">No data yet.</p>';
      return;
    }

    const allValues = series.reduce((acc, s) => acc.concat(s.points.map((p) => Number(p.value) || 0)), []);
    const maxV = Math.max(1, ...allValues);
    const stepX = pointCount > 1 ? innerW / (pointCount - 1) : 0;

    const gridLines = [0.25, 0.5, 0.75, 1]
      .map((f) => {
        const y = (padding.top + innerH * f).toFixed(1);
        return `<line x1="${padding.left}" y1="${y}" x2="${width - padding.right}" y2="${y}" stroke="var(--border)" stroke-width="1"/>`;
      })
      .join("");

    const titleId = (opts.id || "chart") + "-title";
    const descId = (opts.id || "chart") + "-desc";
    const defs = [];

    // Highlight index (defaults to peak of first series)
    let peakIdx = pointCount - 1;
    let peakVal = -1;
    series[0].points.forEach((p, idx) => {
      const v = Number(p.value) || 0;
      if (v >= peakVal) {
        peakVal = v;
        peakIdx = idx;
      }
    });

    const seriesSvg = series
      .map((s, si) => {
        const color = s.color || (si === 0 ? "var(--cyan)" : "var(--indigo)");
        const coords = s.points.map((p, i) => ({
          x: padding.left + i * stepX,
          y: padding.top + innerH - ((Number(p.value) || 0) / maxV) * innerH,
          label: p.label,
          value: Number(p.value) || 0,
        }));
        const pathD = smoothPath(coords);
        const lastIdx = coords.length - 1;
        const dots = coords
          .map((c, i) => {
            if (i === peakIdx && si === 0) {
              return `<circle cx="${c.x.toFixed(1)}" cy="${c.y.toFixed(1)}" r="7" fill="${color}" opacity="0.22"></circle>
                      <circle cx="${c.x.toFixed(1)}" cy="${c.y.toFixed(1)}" r="4" fill="#fff" stroke="${color}" stroke-width="2.5"><title>${esc(s.name)} · ${esc(c.label)}: ${esc(fmt(c.value))}</title></circle>`;
            }
            return `<circle cx="${c.x.toFixed(1)}" cy="${c.y.toFixed(1)}" r="2" fill="${color}" opacity="0.75"><title>${esc(s.name)} · ${esc(c.label)}: ${esc(fmt(c.value))}</title></circle>`;
          })
          .join("");
        let areaPath = "";
        if (si === 0) {
          const gradId = `${titleId}-fill-${si}`;
          const floorY = (padding.top + innerH).toFixed(1);
          const areaD = `${pathD} L ${coords[lastIdx].x.toFixed(1)} ${floorY} L ${coords[0].x.toFixed(1)} ${floorY} Z`;
          defs.push(
            `<linearGradient id="${gradId}" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="${color}" stop-opacity="0.24"></stop><stop offset="100%" stop-color="${color}" stop-opacity="0"></stop></linearGradient>`
          );
          areaPath = `<path d="${areaD}" fill="url(#${gradId})" stroke="none"></path>`;
        }
        return `${areaPath}<path d="${pathD}" fill="none" stroke="${color}" stroke-width="2.4" stroke-linecap="round"></path>${dots}`;
      })
      .join("");

    const showEvery = pointCount > 10 ? Math.ceil(pointCount / 7) : 1;
    const xLabels = series[0].points
      .map((p, i) => ({ x: padding.left + i * stepX, label: p.label, i }))
      .filter((c) => c.i % showEvery === 0 || c.i === pointCount - 1)
      .map((c) => {
        const isPeak = c.i === peakIdx;
        return `<text x="${c.x.toFixed(1)}" y="${height - 6}" font-size="9.5" font-weight="${isPeak ? "700" : "500"}" fill="${isPeak ? "var(--cyan-strong)" : "var(--muted-2)"}" text-anchor="middle">${esc(c.label)}</text>`;
      })
      .join("");

    const tableRows = series
      .map((s) => s.points.map((p) => `<tr><td>${esc(s.name)}</td><td>${esc(p.label)}</td><td>${esc(fmt(p.value))}</td></tr>`).join(""))
      .join("");

    const legend =
      opts.showLegend === false
        ? ""
        : `<div class="chart-legend">${series
            .map(
              (s) =>
                `<span class="chart-legend__item"><span class="chart-legend__swatch" style="background:${s.color || "var(--cyan)"}"></span>${esc(s.name)}</span>`
            )
            .join("")}</div>`;

    el.innerHTML = `
      <svg viewBox="0 0 ${width} ${height}" role="img" aria-labelledby="${titleId} ${descId}" style="width:100%;height:auto;display:block">
        <title id="${titleId}">${esc(opts.title || "Trend chart")}</title>
        <desc id="${descId}">${esc(opts.desc || "")}</desc>
        <defs>${defs.join("")}</defs>
        ${gridLines}
        ${seriesSvg}
        ${xLabels}
      </svg>
      ${legend}
      <table class="sr-only">
        <caption>${esc(opts.title || "Trend chart")} — data table</caption>
        <thead><tr><th>Series</th><th>${esc(opts.xLabel || "Label")}</th><th>${esc(opts.yLabel || "Value")}</th></tr></thead>
        <tbody>${tableRows}</tbody>
      </table>
    `;
  }

  /**
   * Peak-highlighted rounded vertical bar chart (matches image "Inflow" card).
   * points: [{ label: string, value: number }, ...]
   */
  function renderBarChart(el, points, opts) {
    if (!el) return;
    opts = opts || {};
    const fmt = typeof opts.valueFormatter === "function" ? opts.valueFormatter : compactNum;
    const width = opts.width || 560;
    const height = opts.height || 170;
    const padding = { top: 26, right: 12, bottom: 28, left: 36 };
    const innerW = width - padding.left - padding.right;
    const innerH = height - padding.top - padding.bottom;

    if (!points || points.length === 0) {
      el.innerHTML = '<p class="u-text-muted u-text-sm">No data yet.</p>';
      return;
    }

    const values = points.map((p) => Number(p.value) || 0);
    const maxV = Math.max(1, ...values);
    let peakIdx = opts.highlightIndex != null ? opts.highlightIndex : 0;
    if (opts.highlightIndex == null) {
      let best = -1;
      values.forEach((v, i) => {
        if (v >= best) {
          best = v;
          peakIdx = i;
        }
      });
    }

    const titleId = (opts.id || "bar") + "-title";
    const descId = (opts.id || "bar") + "-desc";
    const gradId = titleId + "-cyan-grad";

    const yTicks = [0, 0.5, 1]
      .map((f) => {
        const y = padding.top + innerH - f * innerH;
        const val = compactNum(maxV * f);
        return `
          <line x1="${padding.left}" y1="${y.toFixed(1)}" x2="${width - padding.right}" y2="${y.toFixed(1)}" stroke="var(--border)" stroke-width="1"/>
          <text x="${padding.left - 6}" y="${(y + 3).toFixed(1)}" font-size="9" fill="var(--muted-2)" text-anchor="end">${esc(val)}</text>
        `;
      })
      .join("");

    const slotW = innerW / points.length;
    const barW = Math.min(26, Math.max(8, slotW * 0.54));
    const bars = points
      .map((p, i) => {
        const v = Number(p.value) || 0;
        const barH = Math.max(v > 0 ? 6 : 2, (v / maxV) * innerH);
        const x = padding.left + i * slotW + (slotW - barW) / 2;
        const y = padding.top + innerH - barH;
        const isPeak = i === peakIdx;
        const fill = isPeak ? `url(#${gradId})` : "var(--bar-muted)";
        const rx = Math.min(7, barW / 2);

        const peakTag = isPeak
          ? `<text x="${(x + barW / 2).toFixed(1)}" y="${Math.max(12, y - 7).toFixed(1)}" font-size="10" font-weight="700" fill="var(--text)" text-anchor="middle">${esc(fmt(v))}</text>`
          : "";

        const showLabel = points.length <= 14 || i % Math.ceil(points.length / 10) === 0 || isPeak;
        const labelBg = isPeak
          ? `<rect x="${(x - 4).toFixed(1)}" y="${height - 20}" width="${(barW + 8).toFixed(1)}" height="15" rx="6" fill="var(--cyan-soft)"/>`
          : "";
        const xLabel = showLabel
          ? `${labelBg}<text x="${(x + barW / 2).toFixed(1)}" y="${height - 9}" font-size="9" font-weight="${isPeak ? "700" : "500"}" fill="${isPeak ? "var(--cyan-strong)" : "var(--muted-2)"}" text-anchor="middle">${esc(p.label)}</text>`
          : "";

        return `
          <g>
            <rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${barW.toFixed(1)}" height="${barH.toFixed(1)}" rx="${rx}" fill="${fill}" ${isPeak ? `filter="drop-shadow(0 4px 10px var(--cyan-glow))"` : ""}>
              <title>${esc(p.label)}: ${esc(fmt(v))}</title>
            </rect>
            ${peakTag}
            ${xLabel}
          </g>
        `;
      })
      .join("");

    const tableRows = points.map((p) => `<tr><td>${esc(p.label)}</td><td>${esc(fmt(p.value))}</td></tr>`).join("");

    el.innerHTML = `
      <svg viewBox="0 0 ${width} ${height}" role="img" aria-labelledby="${titleId} ${descId}" style="width:100%;height:auto;display:block">
        <title id="${titleId}">${esc(opts.title || "Bar chart")}</title>
        <desc id="${descId}">${esc(opts.desc || "")}</desc>
        <defs>
          <linearGradient id="${gradId}" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stop-color="var(--cyan-strong)"></stop>
            <stop offset="100%" stop-color="var(--cyan)"></stop>
          </linearGradient>
        </defs>
        ${yTicks}
        ${bars}
      </svg>
      <table class="sr-only">
        <caption>${esc(opts.title || "Bar chart")} — data table</caption>
        <thead><tr><th>${esc(opts.xLabel || "Period")}</th><th>${esc(opts.yLabel || "Value")}</th></tr></thead>
        <tbody>${tableRows}</tbody>
      </table>
    `;
  }

  /**
   * Circular ring gauge (e.g. Hero card "68%" ring).
   */
  function renderRadialGauge(el, percent, opts) {
    if (!el) return;
    opts = opts || {};
    const size = opts.size || 62;
    const stroke = opts.stroke || 6;
    const clamped = Math.max(0, Math.min(100, Number(percent) || 0));
    const r = (size - stroke) / 2;
    const circ = 2 * Math.PI * r;
    const dashOffset = circ * (1 - clamped / 100);
    const titleId = (opts.id || "gauge") + "-title";

    el.innerHTML = `
      <svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" role="img" aria-labelledby="${titleId}" style="display:block">
        <title id="${titleId}">${esc(opts.label || "Progress")}: ${clamped}%</title>
        <circle cx="${size / 2}" cy="${size / 2}" r="${r}" fill="none" stroke="rgba(255,255,255,0.14)" stroke-width="${stroke}"/>
        <circle cx="${size / 2}" cy="${size / 2}" r="${r}" fill="none" stroke="var(--cyan)" stroke-width="${stroke}" stroke-linecap="round"
          stroke-dasharray="${circ.toFixed(2)}" stroke-dashoffset="${dashOffset.toFixed(2)}"
          transform="rotate(-90 ${size / 2} ${size / 2})"
          style="filter: drop-shadow(0 0 6px var(--cyan-glow))"/>
        <text x="50%" y="52%" dominant-baseline="middle" text-anchor="middle" font-size="13" font-weight="700" fill="#ffffff">${Math.round(clamped)}%</text>
      </svg>
    `;
  }

  /**
   * Multi-segment Donut chart with center total (matches Budget & Costs cards).
   * segments: [{ label, value, color }]
   */
  function renderDonutChart(el, segments, opts) {
    if (!el) return;
    opts = opts || {};
    const size = opts.size || 152;
    const thickness = opts.thickness || 20;
    const cx = size / 2;
    const cy = size / 2;
    const r = (size - thickness) / 2;
    const circ = 2 * Math.PI * r;

    const valid = (segments || []).filter((s) => (Number(s.value) || 0) > 0);
    const total = valid.reduce((s, x) => s + (Number(x.value) || 0), 0);
    const titleId = (opts.id || "donut") + "-title";

    let arcs = "";
    if (total <= 0) {
      arcs = `<circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="var(--surface-2)" stroke-width="${thickness}"/>`;
    } else {
      let acc = 0;
      const gap = valid.length > 1 ? 2.5 : 0;
      arcs = valid
        .map((seg) => {
          const val = Number(seg.value) || 0;
          const len = Math.max(1, (val / total) * circ - gap);
          const offset = -acc;
          acc += (val / total) * circ;
          return `<circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="${seg.color}" stroke-width="${thickness}"
            stroke-dasharray="${len.toFixed(2)} ${circ.toFixed(2)}" stroke-dashoffset="${offset.toFixed(2)}"
            transform="rotate(-90 ${cx} ${cy})"><title>${esc(seg.label)}: ${esc(String(val))}</title></circle>`;
        })
        .join("");
    }

    const centerVal = opts.centerValue != null ? opts.centerValue : compactNum(total);
    const centerSub = opts.centerLabel || "Total";

    el.innerHTML = `
      <svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" role="img" aria-labelledby="${titleId}" style="display:block;margin:0 auto">
        <title id="${titleId}">${esc(opts.title || "Breakdown")}</title>
        ${arcs}
        <text x="50%" y="47%" dominant-baseline="middle" text-anchor="middle" font-size="${opts.centerFontSize || 17}" font-weight="800" fill="var(--text)">${esc(String(centerVal))}</text>
        <text x="50%" y="62%" dominant-baseline="middle" text-anchor="middle" font-size="10.5" font-weight="600" fill="var(--muted)">${esc(centerSub)}</text>
      </svg>
    `;
  }

  /**
   * 5-axis (or N-axis) Radar / Spider chart (matches "Structure" card).
   * axes: [{ label, value, max }]
   */
  function renderRadarChart(el, axes, opts) {
    if (!el) return;
    opts = opts || {};
    const size = opts.size || 210;
    const cx = size / 2;
    const cy = size / 2;
    const radius = size * 0.31;
    const items = axes && axes.length >= 3 ? axes : [];
    if (!items.length) {
      el.innerHTML = '<p class="u-text-muted u-text-sm">No data yet.</p>';
      return;
    }

    const n = items.length;
    const angleFor = (i) => -Math.PI / 2 + (i * 2 * Math.PI) / n;

    const rings = [0.25, 0.5, 0.75, 1]
      .map((f) => {
        const pts = items
          .map((_, i) => {
            const a = angleFor(i);
            return `${(cx + Math.cos(a) * radius * f).toFixed(1)},${(cy + Math.sin(a) * radius * f).toFixed(1)}`;
          })
          .join(" ");
        return `<polygon points="${pts}" fill="none" stroke="var(--border-strong)" stroke-width="0.9"/>`;
      })
      .join("");

    const spokes = items
      .map((_, i) => {
        const a = angleFor(i);
        return `<line x1="${cx}" y1="${cy}" x2="${(cx + Math.cos(a) * radius).toFixed(1)}" y2="${(cy + Math.sin(a) * radius).toFixed(1)}" stroke="var(--border)" stroke-width="0.9"/>`;
      })
      .join("");

    const polyCoords = items.map((item, i) => {
      const a = angleFor(i);
      const ratio = Math.max(0.12, Math.min(1, (Number(item.value) || 0) / Math.max(1, Number(item.max) || 1)));
      return {
        x: cx + Math.cos(a) * radius * ratio,
        y: cy + Math.sin(a) * radius * ratio,
        label: item.label,
        value: item.value,
      };
    });

    const polyPts = polyCoords.map((p) => `${p.x.toFixed(1)},${p.y.toFixed(1)}`).join(" ");
    const dots = polyCoords
      .map(
        (p) =>
          `<circle cx="${p.x.toFixed(1)}" cy="${p.y.toFixed(1)}" r="3.2" fill="#fff" stroke="var(--cyan-strong)" stroke-width="2"><title>${esc(p.label)}: ${esc(String(p.value))}</title></circle>`
      )
      .join("");

    const labels = items
      .map((item, i) => {
        const a = angleFor(i);
        const lx = cx + Math.cos(a) * (radius + 18);
        const ly = cy + Math.sin(a) * (radius + 15);
        const anchor = Math.abs(Math.cos(a)) < 0.2 ? "middle" : Math.cos(a) > 0 ? "start" : "end";
        return `<text x="${lx.toFixed(1)}" y="${(ly + 3).toFixed(1)}" font-size="9.5" font-weight="600" fill="var(--muted)" text-anchor="${anchor}">${esc(item.label)}</text>`;
      })
      .join("");

    const titleId = (opts.id || "radar") + "-title";
    el.innerHTML = `
      <svg viewBox="0 0 ${size} ${size}" role="img" aria-labelledby="${titleId}" style="width:100%;max-width:225px;height:auto;display:block;margin:0 auto">
        <title id="${titleId}">${esc(opts.title || "Structure radar")}</title>
        ${rings}
        ${spokes}
        <polygon points="${polyPts}" fill="var(--cyan-soft)" stroke="var(--cyan)" stroke-width="2" stroke-linejoin="round"/>
        ${dots}
        ${labels}
      </svg>
    `;
  }

  /**
   * Grouped vertical bars (matches "Annual Plans" card).
   * groups: [{ label: "Prev", bars: [{ value, highlight }] }, ...]
   */
  function renderGroupedBarChart(el, groups, opts) {
    if (!el) return;
    opts = opts || {};
    const fmt = typeof opts.valueFormatter === "function" ? opts.valueFormatter : compactNum;
    const width = opts.width || 290;
    const height = opts.height || 135;
    const padding = { top: 22, right: 12, bottom: 26, left: 12 };
    const innerW = width - padding.left - padding.right;
    const innerH = height - padding.top - padding.bottom;

    if (!groups || !groups.length) {
      el.innerHTML = '<p class="u-text-muted u-text-sm">No data yet.</p>';
      return;
    }

    const allVals = groups.flatMap((g) => (g.bars || []).map((b) => Number(b.value) || 0));
    const maxV = Math.max(1, ...allVals);
    const slotW = innerW / groups.length;
    const titleId = (opts.id || "grouped") + "-title";

    const content = groups
      .map((g, gi) => {
        const bars = g.bars || [];
        const bw = Math.min(18, Math.max(10, (slotW * 0.56) / Math.max(1, bars.length)));
        const gap = 4;
        const totalGroupW = bars.length * bw + Math.max(0, bars.length - 1) * gap;
        const startX = padding.left + gi * slotW + (slotW - totalGroupW) / 2;

        const rects = bars
          .map((b, bi) => {
            const v = Number(b.value) || 0;
            const bh = Math.max(v > 0 ? 5 : 2, (v / maxV) * innerH);
            const x = startX + bi * (bw + gap);
            const y = padding.top + innerH - bh;
            const fill = b.highlight ? "var(--cyan)" : "var(--indigo)";
            const opacity = b.highlight ? "1" : bi === 0 ? "0.45" : "0.85";
            const topTag = b.highlight && opts.peakLabel
              ? `<text x="${(x + bw / 2).toFixed(1)}" y="${Math.max(12, y - 6).toFixed(1)}" font-size="9.5" font-weight="700" fill="var(--text)" text-anchor="middle">${esc(opts.peakLabel)}</text>`
              : "";
            return `
              <rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${bw.toFixed(1)}" height="${bh.toFixed(1)}" rx="5" fill="${fill}" opacity="${opacity}">
                <title>${esc(g.label)} · ${esc(b.name || "")}: ${esc(fmt(v))}</title>
              </rect>
              ${topTag}
            `;
          })
          .join("");

        const isActive = g.active;
        const lbl = `<text x="${(padding.left + gi * slotW + slotW / 2).toFixed(1)}" y="${height - 8}" font-size="10" font-weight="${isActive ? "700" : "500"}" fill="${isActive ? "var(--cyan-strong)" : "var(--muted)"}" text-anchor="middle">${esc(g.label)}</text>`;
        return rects + lbl;
      })
      .join("");

    el.innerHTML = `
      <svg viewBox="0 0 ${width} ${height}" role="img" aria-labelledby="${titleId}" style="width:100%;height:auto;display:block">
        <title id="${titleId}">${esc(opts.title || "Comparison chart")}</title>
        <line x1="${padding.left}" y1="${padding.top + innerH}" x2="${width - padding.right}" y2="${padding.top + innerH}" stroke="var(--border)" stroke-width="1"/>
        ${content}
      </svg>
    `;
  }

  global.MndCharts = {
    renderLineChart,
    renderMultiLineChart,
    renderBarChart,
    renderRadialGauge,
    renderDonutChart,
    renderRadarChart,
    renderGroupedBarChart,
  };
})(window);
