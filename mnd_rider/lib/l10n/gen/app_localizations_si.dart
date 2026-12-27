// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Sinhala Sinhalese (`si`).
class AppLocalizationsSi extends AppLocalizations {
  AppLocalizationsSi([String locale = 'si']) : super(locale);

  @override
  String get languageSettingTitle => 'භාෂාව';

  @override
  String get languageFollowPhone => 'දුරකථනයේ භාෂාව';

  @override
  String get languagePickerTitle => 'ඔබේ භාෂාව තෝරන්න';

  @override
  String get languagePickerSubtitle => 'මෙය පසුව Settings තුළින් වෙනස් කළ හැක.';

  @override
  String get continueButton => 'ඉදිරියට';

  @override
  String get skipButton => 'මඟ හරින්න';

  @override
  String get offerNewDelivery => 'නව ඇණවුමක්';

  @override
  String get offerNewRide => 'නව ගමන් ඉල්ලීමක්';

  @override
  String get offerFeeAfterTrip => 'ගාස්තුව ගමනෙන් පසු';

  @override
  String get offerCollectDeliveryOnly =>
      'බෙදාහැරීමේ ගාස්තුව පමණක් අයකර ගන්න · භාණ්ඩ ගෙවා ඇත';

  @override
  String get offerCollectProductsAndDelivery =>
      'භාණ්ඩ + බෙදාහැරීමේ ගාස්තුව අයකර ගන්න';

  @override
  String get deliveryFee => 'බෙදාහැරීමේ ගාස්තුව';

  @override
  String get rejectButton => 'ප්‍රතික්ෂේප කරන්න';

  @override
  String get acceptButton => 'පිළිගන්න';

  @override
  String get pickupLabel => 'රැගෙන යන ස්ථානය';

  @override
  String get dropoffLabel => 'බාර දෙන ස්ථානය';

  @override
  String get paidOnline => 'ඔන්ලයින් ගෙවා ඇත';

  @override
  String get qrPayment => 'QR ගෙවීම';

  @override
  String get cashOnTrip => 'ගමනේදී මුදලින් ගෙවීම';

  @override
  String get offerExpired =>
      'ඉල්ලීම කල් ඉකුත් විය — වෙනත් රයිඩර් කෙනෙක් එය ගන්නට පුළුවන්.';

  @override
  String get couldNotAcceptOrder => 'ඇණවුම පිළිගැනීමට නොහැකි විය';

  @override
  String distanceKm(String km) {
    return 'කි.මී. $km';
  }
}
