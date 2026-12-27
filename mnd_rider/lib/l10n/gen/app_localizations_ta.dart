// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get languageSettingTitle => 'மொழி';

  @override
  String get languageFollowPhone => 'தொலைபேசி மொழி';

  @override
  String get languagePickerTitle => 'உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get languagePickerSubtitle => 'இதை பின்னர் Settings இல் மாற்றலாம்.';

  @override
  String get continueButton => 'தொடரவும்';

  @override
  String get skipButton => 'தவிர்';

  @override
  String get offerNewDelivery => 'புதிய ஆர்டர்';

  @override
  String get offerNewRide => 'புதிய சவாரி கோரிக்கை';

  @override
  String get offerFeeAfterTrip => 'கட்டணம் பயணத்துக்குப் பின்';

  @override
  String get offerCollectDeliveryOnly =>
      'டெலிவரி கட்டணம் மட்டும் வசூலிக்கவும் · பொருட்கள் செலுத்தப்பட்டது';

  @override
  String get offerCollectProductsAndDelivery =>
      'பொருட்கள் + டெலிவரி கட்டணம் வசூலிக்கவும்';

  @override
  String get deliveryFee => 'டெலிவரி கட்டணம்';

  @override
  String get rejectButton => 'நிராகரிக்கவும்';

  @override
  String get acceptButton => 'ஏற்கவும்';

  @override
  String get pickupLabel => 'பெறும் இடம்';

  @override
  String get dropoffLabel => 'ஒப்படைக்கும் இடம்';

  @override
  String get paidOnline => 'ஆன்லைனில் செலுத்தப்பட்டது';

  @override
  String get qrPayment => 'QR கட்டணம்';

  @override
  String get cashOnTrip => 'பயணத்தில் பணம்';

  @override
  String get offerExpired => 'கோரிக்கை காலாவதியானது — வேறு ரைடர் எடுக்கலாம்.';

  @override
  String get couldNotAcceptOrder => 'ஆர்டரை ஏற்க முடியவில்லை';

  @override
  String distanceKm(String km) {
    return '$km கி.மீ.';
  }
}
