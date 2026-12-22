/**
 * Pure helpers that turn Google reverse-geocode results into a label a
 * customer can read ("Lower Street, Badulla") instead of a Plus Code
 * ("X3P4+XXW, Badulla"). The Plus Code is only returned when Google has
 * nothing else for the point.
 */

const PLUS_CODE = /^[23456789CFGHJMPQRVWX]{2,8}\+[23456789CFGHJMPQRVWX]{0,3}$/i;

/** True for a bare Open Location Code token such as `X3P4+XXW`. */
export function isPlusCode(value: string): boolean {
  return PLUS_CODE.test(value.trim());
}

/** True when a label leads with a Plus Code ("X3P4+XXW Badulla", "X3P4+XXW, ..."). */
export function startsWithPlusCode(label: string): boolean {
  const first = label.trim().split(/[\s,]+/)[0] ?? "";
  return isPlusCode(first);
}

/** Removes Plus Code tokens and the country suffix from a formatted address. */
export function stripPlusCodes(label: string): string {
  return label
    .split(",")
    .map((part) => part.trim().split(/\s+/).filter((t) => !isPlusCode(t)).join(" "))
    .filter((part) => part.length > 0 && part.toLowerCase() !== "sri lanka")
    .join(", ");
}

export interface GeocodeComponent {
  long_name?: string;
  short_name?: string;
  types?: string[];
}

export interface GeocodeResult {
  formatted_address?: string;
  types?: string[];
  address_components?: GeocodeComponent[];
  geometry?: {location?: {lat?: number; lng?: number}};
}

const STREET_TYPES = ["route", "premise", "point_of_interest", "establishment", "street_address"];
const AREA_TYPES = [
  "neighborhood",
  "sublocality_level_1",
  "sublocality",
  "locality",
  "postal_town",
  "administrative_area_level_2",
];

function component(results: GeocodeResult[], types: string[]): string {
  for (const type of types) {
    for (const r of results) {
      for (const c of r.address_components ?? []) {
        const name = (c.long_name ?? "").trim();
        if ((c.types ?? []).includes(type) && name && !isPlusCode(name) &&
          name.toLowerCase() !== "unnamed road") {
          return name;
        }
      }
    }
  }
  return "";
}

export interface ReadableAddress {
  label: string;
  /** street | area | plus_code | none */
  source: "street" | "area" | "plus_code" | "none";
  plusCode: string | null;
}

/**
 * Picks the best readable label: the first non-Plus-Code formatted address,
 * else street/area names built from address components, else the Plus Code.
 */
export function pickReadableAddress(
  results: GeocodeResult[],
  globalPlusCode?: string | null,
): ReadableAddress {
  let plusCode: string | null = globalPlusCode?.trim() || null;
  for (const r of results) {
    const f = (r.formatted_address ?? "").trim();
    if (!plusCode && (r.types ?? []).includes("plus_code") && f) {
      plusCode = f.split(/[\s,]+/)[0] ?? null;
    }
  }

  for (const r of results) {
    const f = (r.formatted_address ?? "").trim();
    if (!f || (r.types ?? []).includes("plus_code") || startsWithPlusCode(f)) continue;
    const cleaned = stripPlusCodes(f);
    if (cleaned) {
      const isStreet = (r.types ?? []).some((t) => STREET_TYPES.includes(t));
      return {label: cleaned, source: isStreet ? "street" : "area", plusCode};
    }
  }

  const street = component(results, ["route", "premise", "point_of_interest"]);
  const area = component(results, AREA_TYPES);
  if (street || area) {
    const parts = street && area && street !== area ? [street, area] : [street || area];
    return {label: parts.join(", "), source: street ? "street" : "area", plusCode};
  }

  // Last resort: a Plus Code with whatever locality follows it.
  for (const r of results) {
    const cleaned = stripPlusCodes(r.formatted_address ?? "");
    if (cleaned) return {label: cleaned, source: "area", plusCode};
  }
  if (plusCode) return {label: plusCode, source: "plus_code", plusCode};
  return {label: "", source: "none", plusCode: null};
}
