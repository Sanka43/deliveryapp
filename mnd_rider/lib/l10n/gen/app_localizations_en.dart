// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageSettingTitle => 'Language';

  @override
  String get languageFollowPhone => 'Phone language';

  @override
  String get languagePickerTitle => 'Choose your language';

  @override
  String get languagePickerSubtitle => 'You can change this later in Settings.';

  @override
  String get continueButton => 'Continue';

  @override
  String get skipButton => 'Skip';

  @override
  String get offerNewDelivery => 'NEW DELIVERY';

  @override
  String get offerNewRide => 'NEW RIDE OFFER';

  @override
  String get offerFeeAfterTrip => 'Fee after trip';

  @override
  String get offerCollectDeliveryOnly =>
      'Collect delivery only · paid products';

  @override
  String get offerCollectProductsAndDelivery => 'Collect products + delivery';

  @override
  String get deliveryFee => 'Delivery fee';

  @override
  String get rejectButton => 'Reject';

  @override
  String get acceptButton => 'Accept';

  @override
  String get pickupLabel => 'PICKUP';

  @override
  String get dropoffLabel => 'DROPOFF';

  @override
  String get paidOnline => 'Paid online';

  @override
  String get qrPayment => 'QR payment';

  @override
  String get cashOnTrip => 'Cash on trip';

  @override
  String get offerExpired => 'Offer expired — another rider may take it.';

  @override
  String get couldNotAcceptOrder => 'Could not accept order';

  @override
  String distanceKm(String km) {
    return '$km km';
  }
}
