import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_si.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('si'),
    Locale('ta'),
  ];

  /// Settings tile and picker title for the app language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSettingTitle;

  /// Option that follows the phone's language setting.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get languageFollowPhone;

  /// Heading on the first-run language screen.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languagePickerTitle;

  /// Helper text under the first-run language heading.
  ///
  /// In en, this message translates to:
  /// **'You can change this later in Settings.'**
  String get languagePickerSubtitle;

  /// Primary button that confirms a choice.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// Button that skips an optional step.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipButton;

  /// Badge on a delivery offer card.
  ///
  /// In en, this message translates to:
  /// **'NEW DELIVERY'**
  String get offerNewDelivery;

  /// Badge on a ride offer card.
  ///
  /// In en, this message translates to:
  /// **'NEW RIDE OFFER'**
  String get offerNewRide;

  /// Shown instead of the fee when it is set after the trip.
  ///
  /// In en, this message translates to:
  /// **'Fee after trip'**
  String get offerFeeAfterTrip;

  /// Cash to collect: products already paid.
  ///
  /// In en, this message translates to:
  /// **'Collect delivery only · paid products'**
  String get offerCollectDeliveryOnly;

  /// Cash to collect: products and delivery fee.
  ///
  /// In en, this message translates to:
  /// **'Collect products + delivery'**
  String get offerCollectProductsAndDelivery;

  /// Glossary #16.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee'**
  String get deliveryFee;

  /// Reject an offer. Glossary #2.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get rejectButton;

  /// Accept an offer. Glossary #1.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptButton;

  /// Route leg label. Glossary #4.
  ///
  /// In en, this message translates to:
  /// **'PICKUP'**
  String get pickupLabel;

  /// Route leg label. Glossary #5.
  ///
  /// In en, this message translates to:
  /// **'DROPOFF'**
  String get dropoffLabel;

  /// Ride payment method.
  ///
  /// In en, this message translates to:
  /// **'Paid online'**
  String get paidOnline;

  /// Ride payment method.
  ///
  /// In en, this message translates to:
  /// **'QR payment'**
  String get qrPayment;

  /// Ride payment method.
  ///
  /// In en, this message translates to:
  /// **'Cash on trip'**
  String get cashOnTrip;

  /// Snackbar when an offer times out.
  ///
  /// In en, this message translates to:
  /// **'Offer expired — another rider may take it.'**
  String get offerExpired;

  /// Accept failed.
  ///
  /// In en, this message translates to:
  /// **'Could not accept order'**
  String get couldNotAcceptOrder;

  /// Distance; km is pre-formatted.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String distanceKm(String km);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'si', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'si':
      return AppLocalizationsSi();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
