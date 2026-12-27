/**
 * Rider-facing push / inbox text in English, Sinhala and Tamil.
 *
 * Pure module: no Firestore. Callers pick the locale from the rider doc they
 * already load (`pickLocale`) and render with `riderText`. Customer and shop
 * pushes stay English and do not use this.
 *
 * si / ta are a machine draft (status "draft" in the export) until the
 * translation review (T8) signs them off.
 */

export type RiderLocale = "en" | "si" | "ta";
export const RIDER_LOCALES: readonly RiderLocale[] = ["en", "si", "ta"];

export type TranslationStatus = "draft" | "reviewed";

interface Entry {en: string; si: string; ta: string; status: TranslationStatus}

export const RIDER_MESSAGES = {
  // Ride / delivery offers
  "ride_request.title": {
    en: "New Ride Request",
    si: "නව ගමන් ඉල්ලීමක්",
    ta: "புதிய சவாரி கோரிக்கை",
    status: "draft",
  },
  "ride_request.body_fare": {
    en: "Pickup: {pickup} · {fare}",
    si: "පිකප්: {pickup} · {fare}",
    ta: "பிக்கப்: {pickup} · {fare}",
    status: "draft",
  },
  "ride_request.body_generic": {
    en: "New {vehicle} ride nearby. Tap to view.",
    si: "ළඟින් නව {vehicle} ගමනක්. බලන්න ඔබන්න.",
    ta: "அருகில் புதிய {vehicle} சவாரி. பார்க்க தட்டவும்.",
    status: "draft",
  },
  "ride_request.body_passenger": {
    en: "New passenger ride nearby. Tap to view.",
    si: "ළඟින් නව මගී ගමනක්. බලන්න ඔබන්න.",
    ta: "அருகில் புதிய பயணிகள் சவாரி. பார்க்க தட்டவும்.",
    status: "draft",
  },
  "delivery_request.title": {
    en: "New Delivery Request",
    si: "නව බෙදාහැරීමේ ඉල්ලීමක්",
    ta: "புதிய டெலிவரி கோரிக்கை",
    status: "draft",
  },
  "delivery_request.body_store": {
    en: "Pickup at {store} nearby. Tap to view.",
    si: "ළඟ ඇති {store} වෙතින් පිකප්. බලන්න ඔබන්න.",
    ta: "அருகிலுள்ள {store} இல் பிக்கப். பார்க்க தட்டவும்.",
    status: "draft",
  },
  "delivery_request.body_generic": {
    en: "New delivery nearby. Tap to view.",
    si: "ළඟින් නව බෙදාහැරීමක්. බලන්න ඔබන්න.",
    ta: "அருகில் புதிய டெலிவரி. பார்க்க தட்டவும்.",
    status: "draft",
  },

  // Ride status
  "ride_cancelled.title": {
    en: "Ride cancelled",
    si: "ගමන අවලංගු කළා",
    ta: "சவாரி ரத்து செய்யப்பட்டது",
    status: "draft",
  },
  "ride_cancelled.body": {
    en: "A passenger ride was cancelled.",
    si: "මගී ගමනක් අවලංගු කළා.",
    ta: "ஒரு பயணிகள் சவாரி ரத்து செய்யப்பட்டது.",
    status: "draft",
  },
  "ride_completed.title": {
    en: "Ride completed",
    si: "ගමන අවසන්",
    ta: "சவாரி முடிந்தது",
    status: "draft",
  },
  "ride_completed.body_confirm_payment": {
    en: "Confirm the payment to finish this ride and get new jobs.",
    si: "මෙම ගමන අවසන් කර නව jobs ලබා ගැනීමට ගෙවීම තහවුරු කරන්න.",
    ta: "இந்த சவாரியை முடித்து புதிய வேலைகளைப் பெற கட்டணத்தை உறுதிப்படுத்தவும்.",
    status: "draft",
  },
  "ride_completed.body": {
    en: "Trip finished — earnings will appear in your wallet.",
    si: "ගමන අවසන් — ඉපැයීම් ඔබේ wallet එකේ පෙන්වයි.",
    ta: "பயணம் முடிந்தது — வருமானம் உங்கள் wallet இல் தோன்றும்.",
    status: "draft",
  },

  // Delivery status
  "order_cancelled.title": {
    en: "Order cancelled",
    si: "ඇණවුම අවලංගු කළා",
    ta: "ஆர்டர் ரத்து செய்யப்பட்டது",
    status: "draft",
  },
  "order_cancelled.body": {
    en: "Delivery {ref} was cancelled.",
    si: "{ref} බෙදාහැරීම අවලංගු කළා.",
    ta: "டெலிவரி {ref} ரத்து செய்யப்பட்டது.",
    status: "draft",
  },
  "delivery_completed.title": {
    en: "Delivery completed",
    si: "බෙදාහැරීම අවසන්",
    ta: "டெலிவரி முடிந்தது",
    status: "draft",
  },
  "delivery_completed.body": {
    en: "Order {ref} delivered.",
    si: "{ref} ඇණවුම බෙදා හැරියා.",
    ta: "ஆர்டர் {ref} டெலிவரி செய்யப்பட்டது.",
    status: "draft",
  },
  "delivery_completed.body_fee": {
    en: "Order {ref} delivered · {fee}.",
    si: "{ref} ඇණවුම බෙදා හැරියා · {fee}.",
    ta: "ஆர்டர் {ref} டெலிவரி செய்யப்பட்டது · {fee}.",
    status: "draft",
  },

  // Withdrawals
  "withdrawal_paid.title": {
    en: "Withdrawal paid",
    si: "මුදල් ආපසු ගැනීම ගෙව්වා",
    ta: "பணம் எடுப்பு செலுத்தப்பட்டது",
    status: "draft",
  },
  "withdrawal_paid.body": {
    en: "Your withdrawal of {amount} was paid.",
    si: "ඔබේ {amount} මුදල් ආපසු ගැනීම ගෙව්වා.",
    ta: "உங்கள் {amount} பணம் எடுப்பு செலுத்தப்பட்டது.",
    status: "draft",
  },
  "withdrawal_rejected.title": {
    en: "Withdrawal rejected",
    si: "මුදල් ආපසු ගැනීම ප්‍රතික්ෂේප කළා",
    ta: "பணம் எடுப்பு நிராகரிக்கப்பட்டது",
    status: "draft",
  },
  "withdrawal_rejected.body": {
    en: "Your withdrawal of {amount} was rejected and returned to your balance.",
    si: "ඔබේ {amount} මුදල් ආපසු ගැනීම ප්‍රතික්ෂේප කර ශේෂයට නැවත එකතු කළා.",
    ta: "உங்கள் {amount} பணம் எடுப்பு நிராகரிக்கப்பட்டு உங்கள் இருப்புக்குத் திருப்பப்பட்டது.",
    status: "draft",
  },

  // Cash limits / settlement
  "cash_hold.title": {
    en: "Cash limit reached",
    si: "මුදල් සීමාව ඉක්මවා ඇත",
    ta: "பண வரம்பை எட்டியது",
    status: "draft",
  },
  "cash_hold.body_shop": {
    en: "You are holding {shop} of shop money, over the {shopLimit} limit. Hand it over to admin to start receiving jobs again.",
    si: "ඔබ ළඟ කඩ මුදල් {shop} ක් ඇත, එය {shopLimit} සීමාවට වඩා වැඩිය. නැවත jobs ලැබීමට එය admin වෙත භාර දෙන්න.",
    ta: "உங்களிடம் கடை பணம் {shop} உள்ளது, இது {shopLimit} வரம்பை மீறுகிறது. மீண்டும் வேலைகளைப் பெற அதை admin இடம் ஒப்படைக்கவும்.",
    status: "draft",
  },
  "cash_hold.body_brum": {
    en: "You owe {brum} in BRUM fees, over the {brumLimit} limit. Hand it over to admin to start receiving jobs again.",
    si: "ඔබ BRUM ගාස්තු {brum} ක් ගෙවිය යුතුය, එය {brumLimit} සීමාවට වඩා වැඩිය. නැවත jobs ලැබීමට එය admin වෙත භාර දෙන්න.",
    ta: "நீங்கள் BRUM கட்டணமாக {brum} செலுத்த வேண்டும், இது {brumLimit} வரம்பை மீறுகிறது. மீண்டும் வேலைகளைப் பெற அதை admin இடம் ஒப்படைக்கவும்.",
    status: "draft",
  },
  "cash_hold.body_both": {
    en: "You owe {brum} in BRUM fees and {shop} of shop money, over both limits. Hand it over to admin to start receiving jobs again.",
    si: "ඔබ BRUM ගාස්තු {brum} ක් සහ කඩ මුදල් {shop} ක් ගෙවිය යුතුය, සීමා දෙකම ඉක්මවා ඇත. නැවත jobs ලැබීමට එය admin වෙත භාර දෙන්න.",
    ta: "நீங்கள் BRUM கட்டணமாக {brum} மற்றும் கடை பணம் {shop} செலுத்த வேண்டும், இரண்டு வரம்புகளையும் மீறுகிறது. மீண்டும் வேலைகளைப் பெற அதை admin இடம் ஒப்படைக்கவும்.",
    status: "draft",
  },
  "cash_settled.title": {
    en: "Cash settled",
    si: "මුදල් පියවා ඇත",
    ta: "பணம் தீர்க்கப்பட்டது",
    status: "draft",
  },
  "cash_settled.body": {
    en: "Admin received {amount}. You can accept rides again.",
    si: "Admin හට {amount} ලැබුණා. ඔබට නැවත ගමන් භාර ගත හැක.",
    ta: "Admin {amount} பெற்றார். நீங்கள் மீண்டும் சவாரிகளை ஏற்கலாம்.",
    status: "draft",
  },
  "cash_settled.body_still_held": {
    en: "Admin received {amount}. You are still over the cash limit — hand over the rest to start receiving jobs again.",
    si: "Admin හට {amount} ලැබුණා. ඔබ තවමත් මුදල් සීමාව ඉක්මවා ඇත — නැවත jobs ලැබීමට ඉතිරිය භාර දෙන්න.",
    ta: "Admin {amount} பெற்றார். நீங்கள் இன்னும் பண வரம்பை மீறியுள்ளீர்கள் — மீண்டும் வேலைகளைப் பெற மீதியை ஒப்படைக்கவும்.",
    status: "draft",
  },
  "cash_settled.body_credit": {
    en: "Admin received {amount}. You can accept rides again. The extra {credit} is credited toward what you owe next time.",
    si: "Admin හට {amount} ලැබුණා. ඔබට නැවත ගමන් භාර ගත හැක. අතිරේක {credit} ඊළඟ වර ගෙවිය යුතු මුදලට බැර කළා.",
    ta: "Admin {amount} பெற்றார். நீங்கள் மீண்டும் சவாரிகளை ஏற்கலாம். கூடுதல் {credit} அடுத்த முறை செலுத்த வேண்டியதில் வரவு வைக்கப்பட்டது.",
    status: "draft",
  },
  "cash_settled.body_still_held_credit": {
    en: "Admin received {amount}. You are still over the cash limit — hand over the rest to start receiving jobs again. The extra {credit} is credited toward what you owe next time.",
    si: "Admin හට {amount} ලැබුණා. ඔබ තවමත් මුදල් සීමාව ඉක්මවා ඇත — නැවත jobs ලැබීමට ඉතිරිය භාර දෙන්න. අතිරේක {credit} ඊළඟ වර ගෙවිය යුතු මුදලට බැර කළා.",
    ta: "Admin {amount} பெற்றார். நீங்கள் இன்னும் பண வரம்பை மீறியுள்ளீர்கள் — மீண்டும் வேலைகளைப் பெற மீதியை ஒப்படைக்கவும். கூடுதல் {credit} அடுத்த முறை செலுத்த வேண்டியதில் வரவு வைக்கப்பட்டது.",
    status: "draft",
  },
  "cash_rejected.title": {
    en: "Handover not confirmed",
    si: "භාරදීම තහවුරු කළේ නැත",
    ta: "ஒப்படைப்பு உறுதிப்படுத்தப்படவில்லை",
    status: "draft",
  },
  "cash_rejected.body": {
    en: "Admin did not confirm your {amount} handover.",
    si: "ඔබේ {amount} භාරදීම Admin තහවුරු කළේ නැත.",
    ta: "உங்கள் {amount} ஒப்படைப்பை Admin உறுதிப்படுத்தவில்லை.",
    status: "draft",
  },
  "cash_rejected.body_reason": {
    en: "Admin did not confirm your {amount} handover: {reason}",
    si: "ඔබේ {amount} භාරදීම Admin තහවුරු කළේ නැත: {reason}",
    ta: "உங்கள் {amount} ஒப்படைப்பை Admin உறுதிப்படுத்தவில்லை: {reason}",
    status: "draft",
  },

  // QR payments
  "qr_approved.title": {
    en: "QR payment confirmed",
    si: "QR ගෙවීම තහවුරුයි",
    ta: "QR கட்டணம் உறுதிப்படுத்தப்பட்டது",
    status: "draft",
  },
  "qr_approved.body": {
    en: "{amount} for {trip} reached BRUM. Your share is in your wallet.",
    si: "{trip} සඳහා {amount} BRUM වෙත ලැබුණා. ඔබේ කොටස wallet එකේ ඇත.",
    ta: "{trip} க்கான {amount} BRUM ஐ அடைந்தது. உங்கள் பங்கு உங்கள் wallet இல் உள்ளது.",
    status: "draft",
  },
  "qr_rejected.title": {
    en: "QR payment not confirmed",
    si: "QR ගෙවීම තහවුරු කළේ නැත",
    ta: "QR கட்டணம் உறுதிப்படுத்தப்படவில்லை",
    status: "draft",
  },
  "qr_rejected.body": {
    en: "{amount} for {trip}: {reason}",
    si: "{trip} සඳහා {amount}: {reason}",
    ta: "{trip} க்கான {amount}: {reason}",
    status: "draft",
  },
  "qr.your_ride": {
    en: "your ride",
    si: "ඔබේ ගමන",
    ta: "உங்கள் சவாரி",
    status: "draft",
  },

  // Subscription plans
  "plan_active.title": {
    en: "Subscription Activated!",
    si: "සැලැස්ම සක්‍රියයි!",
    ta: "சந்தா செயல்படுத்தப்பட்டது!",
    status: "draft",
  },
  "plan_active_wallet.body": {
    en: "Your {plan} is now active using your wallet balance. You can go online now!",
    si: "ඔබේ wallet ශේෂයෙන් {plan} දැන් සක්‍රියයි. ඔබට දැන් online යා හැක!",
    ta: "உங்கள் wallet இருப்பைப் பயன்படுத்தி {plan} இப்போது செயலில் உள்ளது. நீங்கள் இப்போது online ஆகலாம்!",
    status: "draft",
  },
  "plan_slip.title": {
    en: "Bank Slip Received",
    si: "බැංකු රිසිට්පත ලැබුණා",
    ta: "வங்கி சீட்டு பெறப்பட்டது",
    status: "draft",
  },
  "plan_slip.body": {
    en: "Your deposit slip for {plan} ({amount}) is under review by Admin.",
    si: "{plan} ({amount}) සඳහා ඔබේ තැන්පතු රිසිට්පත Admin විසින් පරීක්ෂා කරමින් පවතී.",
    ta: "{plan} ({amount}) க்கான உங்கள் வைப்புச் சீட்டு Admin ஆல் பரிசீலிக்கப்படுகிறது.",
    status: "draft",
  },
  "plan_approved.title": {
    en: "Subscription Approved!",
    si: "සැලැස්ම අනුමතයි!",
    ta: "சந்தா அங்கீகரிக்கப்பட்டது!",
    status: "draft",
  },
  "plan_approved.body": {
    en: "Your bank deposit for {plan} was verified and approved by Admin. Your plan is now active!",
    si: "{plan} සඳහා ඔබේ බැංකු තැන්පතුව Admin විසින් තහවුරු කර අනුමත කළා. ඔබේ සැලැස්ම දැන් සක්‍රියයි!",
    ta: "{plan} க்கான உங்கள் வங்கி வைப்பு Admin ஆல் சரிபார்க்கப்பட்டு அங்கீகரிக்கப்பட்டது. உங்கள் திட்டம் இப்போது செயலில் உள்ளது!",
    status: "draft",
  },
  "plan_rejected.title": {
    en: "Subscription Rejected",
    si: "සැලැස්ම ප්‍රතික්ෂේපයි",
    ta: "சந்தா நிராகரிக்கப்பட்டது",
    status: "draft",
  },
  "plan_rejected.body": {
    en: "Your bank transfer for {plan} could not be approved. Please check your slip and try again.",
    si: "{plan} සඳහා ඔබේ බැංකු මාරුව අනුමත කළ නොහැකි විය. කරුණාකර රිසිට්පත පරීක්ෂා කර නැවත උත්සාහ කරන්න.",
    ta: "{plan} க்கான உங்கள் வங்கி பரிமாற்றத்தை அங்கீகரிக்க முடியவில்லை. உங்கள் சீட்டைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.",
    status: "draft",
  },
  "plan_rejected.body_reason": {
    en: "Your bank transfer for {plan} could not be approved. Reason: {reason}",
    si: "{plan} සඳහා ඔබේ බැංකු මාරුව අනුමත කළ නොහැකි විය. හේතුව: {reason}",
    ta: "{plan} க்கான உங்கள் வங்கி பரிமாற்றத்தை அங்கீகரிக்க முடியவில்லை. காரணம்: {reason}",
    status: "draft",
  },

  // Documents
  "doc_expiring.title": {
    en: "Document expiring soon",
    si: "ලේඛනය ඉක්මනින් කල් ඉකුත් වේ",
    ta: "ஆவணம் விரைவில் காலாவதியாகிறது",
    status: "draft",
  },
  "doc_expiring.body_one": {
    en: "Your {doc} expires in 1 day. Renew it in the app to keep taking jobs.",
    si: "ඔබේ {doc} දින 1 කින් කල් ඉකුත් වේ. දිගටම jobs ගැනීමට app එකෙන් අලුත් කරන්න.",
    ta: "உங்கள் {doc} 1 நாளில் காலாவதியாகிறது. தொடர்ந்து வேலைகளைப் பெற app இல் புதுப்பிக்கவும்.",
    status: "draft",
  },
  "doc_expiring.body_other": {
    en: "Your {doc} expires in {days} days. Renew it in the app to keep taking jobs.",
    si: "ඔබේ {doc} දින {days} කින් කල් ඉකුත් වේ. දිගටම jobs ගැනීමට app එකෙන් අලුත් කරන්න.",
    ta: "உங்கள் {doc} {days} நாட்களில் காலாவதியாகிறது. தொடர்ந்து வேலைகளைப் பெற app இல் புதுப்பிக்கவும்.",
    status: "draft",
  },
  "doc_expired.title": {
    en: "Document expired",
    si: "ලේඛනය කල් ඉකුත් වී ඇත",
    ta: "ஆவணம் காலாவதியானது",
    status: "draft",
  },
  "doc_expired.body": {
    en: "{docs} expired. Renew it now — you can't go online until it's updated.",
    si: "{docs} කල් ඉකුත් වී ඇත. දැන්ම අලුත් කරන්න — යාවත්කාලීන කරන තුරු online යා නොහැක.",
    ta: "{docs} காலாவதியானது. இப்போதே புதுப்பிக்கவும் — புதுப்பிக்கும் வரை online ஆக முடியாது.",
    status: "draft",
  },
  "doc.license": {
    en: "Driving license",
    si: "රියදුරු බලපත්‍රය",
    ta: "ஓட்டுநர் உரிமம்",
    status: "draft",
  },
  "doc.insurance": {
    en: "Insurance",
    si: "රක්ෂණය",
    ta: "காப்பீடு",
    status: "draft",
  },
  "doc.revenueLicense": {
    en: "Revenue license",
    si: "ආදායම් බලපත්‍රය",
    ta: "வருவாய் உரிமம்",
    status: "draft",
  },

  // Peak alerts
  "peak.title": {
    en: "🔥 Lots of orders in {area} right now!",
    si: "🔥 {area} එකේ දැන් orders ගොඩක්!",
    ta: "🔥 {area} இல் இப்போது நிறைய ஆர்டர்கள்!",
    status: "draft",
  },
  "peak.body": {
    en: "Go online — jobs are coming in nearby right now.",
    si: "Online වෙන්න — දැන් ළඟින්ම jobs ලැබෙනවා.",
    ta: "Online ஆகுங்கள் — இப்போது அருகில் வேலைகள் வருகின்றன.",
    status: "draft",
  },
  "peak.area_default": {
    en: "your area",
    si: "ඔයාට ළඟ area",
    ta: "உங்கள் பகுதி",
    status: "draft",
  },
} satisfies Record<string, Entry>;

export type RiderKey = keyof typeof RIDER_MESSAGES;
export type RiderVars = Record<string, string | number>;

/** Normalises `si`, `si_LK`, `SI-lk` …; anything else, or no doc, is `en`. */
export function pickLocale(doc: unknown): RiderLocale {
  const raw = doc && typeof doc === "object" ?
    (doc as Record<string, unknown>).locale : undefined;
  if (typeof raw !== "string") return "en";
  const lang = raw.trim().toLowerCase().split(/[-_]/)[0];
  return lang === "si" || lang === "ta" ? lang : "en";
}

/** Same in all three languages: `Rs. 1,250`. */
export function formatRs(amountLkr: number): string {
  const n = Number.isFinite(amountLkr) ? Math.round(amountLkr) : 0;
  return `Rs. ${n.toLocaleString("en-US")}`;
}

/** Sri Lanka time, `2026-12-27 13:40`, same in all three languages. */
export function formatColomboDateTime(ms: number): string {
  const d = new Date(ms + 5.5 * 60 * 60 * 1000);
  const p = (x: number) => String(x).padStart(2, "0");
  return `${d.getUTCFullYear()}-${p(d.getUTCMonth() + 1)}-${p(d.getUTCDate())} ` +
    `${p(d.getUTCHours())}:${p(d.getUTCMinutes())}`;
}

export function placeholders(text: string): string[] {
  return [...text.matchAll(/\{(\w+)\}/g)].map((m) => m[1]).sort();
}

/** Unknown locales fall back to English; a missing var stays as `{name}`. */
export function riderText(
  key: RiderKey,
  locale: unknown,
  vars: RiderVars = {},
): string {
  const entry: Entry = RIDER_MESSAGES[key];
  const loc = RIDER_LOCALES.includes(locale as RiderLocale) ?
    locale as RiderLocale : "en";
  const template = entry[loc] || entry.en;
  return template.replace(/\{(\w+)\}/g, (whole, name: string) =>
    Object.prototype.hasOwnProperty.call(vars, name) ? String(vars[name]) : whole);
}

export interface RiderMsg {
  title: RiderKey;
  body: RiderKey;
  vars?: RiderVars;
  /** Vars that are catalog keys themselves, rendered in the same locale. */
  keyVars?: Record<string, RiderKey | RiderKey[]>;
}

export function renderRiderMsg(
  msg: RiderMsg,
  locale: unknown,
): {title: string; body: string} {
  const vars: RiderVars = {...(msg.vars ?? {})};
  for (const [name, keys] of Object.entries(msg.keyVars ?? {})) {
    vars[name] = (Array.isArray(keys) ? keys : [keys])
      .map((k) => riderText(k, locale)).join(", ");
  }
  return {
    title: riderText(msg.title, locale, vars),
    body: riderText(msg.body, locale, vars),
  };
}

/** Quill's sheet format for T8: key, en, si, ta, status. */
export function exportRiderMessagesCsv(): string {
  const cell = (s: string) => /[",\n]/.test(s) ? `"${s.replace(/"/g, "\"\"")}"` : s;
  const rows = [["key", "en", "si", "ta", "status"]];
  for (const [key, e] of Object.entries(RIDER_MESSAGES) as Array<[string, Entry]>) {
    rows.push([key, e.en, e.si, e.ta, e.status]);
  }
  return rows.map((r) => r.map(cell).join(",")).join("\n") + "\n";
}
