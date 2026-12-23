/** Max length of the customer's note to the driver (matches the app's 200-char cap). */
export const DRIVER_NOTE_MAX = 200;

/** Trims the driver note and caps it at DRIVER_NOTE_MAX characters (code points). */
export function sanitizeDriverNote(raw: unknown): string {
  if (typeof raw !== "string") return "";
  return Array.from(raw.trim()).slice(0, DRIVER_NOTE_MAX).join("").trim();
}
