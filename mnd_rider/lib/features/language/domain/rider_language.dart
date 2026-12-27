import 'dart:ui';

/// Languages the rider app ships. Codes match `riders/{uid}.locale`.
enum RiderLanguage {
  en('en', 'English'),
  si('si', 'සිංහල'),
  ta('ta', 'தமிழ்');

  const RiderLanguage(this.code, this.nativeName);

  final String code;

  /// Shown in its own script so a rider can find it whatever the UI language.
  final String nativeName;

  Locale get locale => Locale(code);

  static RiderLanguage? fromCode(String? code) {
    for (final RiderLanguage l in RiderLanguage.values) {
      if (l.code == code) return l;
    }
    return null;
  }
}

/// Saved choice wins; otherwise the first phone locale that is si/ta; else en.
RiderLanguage resolveRiderLanguage(String? savedCode, List<Locale> phoneLocales) {
  final RiderLanguage? saved = RiderLanguage.fromCode(savedCode);
  if (saved != null) return saved;
  for (final Locale l in phoneLocales) {
    if (l.languageCode == 'si') return RiderLanguage.si;
    if (l.languageCode == 'ta') return RiderLanguage.ta;
  }
  return RiderLanguage.en;
}
