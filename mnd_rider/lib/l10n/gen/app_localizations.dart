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

  /// Generic cancel button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// Generic retry button.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgainButton;

  /// Money status: pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// Money status: paid out.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// Bank (payout method / bank name label).
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get bankLabel;

  /// Bank account number field.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get accountNumberLabel;

  /// Amount input label.
  ///
  /// In en, this message translates to:
  /// **'Amount (LKR)'**
  String get amountLkrLabel;

  /// Validation: amount missing.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get enterAmountError;

  /// Cash collected for the shop (products).
  ///
  /// In en, this message translates to:
  /// **'Shop money'**
  String get shopMoney;

  /// Wallet load error.
  ///
  /// In en, this message translates to:
  /// **'Could not load wallet. Pull to refresh or try again.'**
  String get earningsWalletLoadError;

  /// Earnings page title.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get earningsTitle;

  /// Tooltip for the ledger button.
  ///
  /// In en, this message translates to:
  /// **'Transactions & ledger'**
  String get earningsLedgerTooltip;

  /// Wallet not yet credited for completed trips.
  ///
  /// In en, this message translates to:
  /// **'Completed trips are showing here, but the wallet has not been credited yet. If this lasts more than a few minutes, contact support with the order number.'**
  String get earningsCreditMismatch;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get earningsPerformance;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Recent trips & deliveries'**
  String get earningsRecentTrips;

  /// Empty state.
  ///
  /// In en, this message translates to:
  /// **'No completed deliveries or rides in this period.'**
  String get earningsNoTripsInPeriod;

  /// Earnings period tab.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get periodDaily;

  /// Earnings period tab.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get periodWeekly;

  /// Earnings period tab.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get periodMonthly;

  /// Badge: BRUM takes no fee.
  ///
  /// In en, this message translates to:
  /// **'0% Fee'**
  String get zeroFeeBadge;

  /// Stat label.
  ///
  /// In en, this message translates to:
  /// **'Completed trips'**
  String get completedTripsLabel;

  /// Stat label: average earning per trip.
  ///
  /// In en, this message translates to:
  /// **'Avg per trip'**
  String get avgPerTripLabel;

  /// Withdrawal status.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get withdrawalApproved;

  /// Withdrawal status: rejected, money returned to wallet.
  ///
  /// In en, this message translates to:
  /// **'Rejected — refunded'**
  String get withdrawalRejectedRefunded;

  /// Load error.
  ///
  /// In en, this message translates to:
  /// **'Could not load withdrawal requests.'**
  String get withdrawalsLoadError;

  /// Section heading for withdrawals.
  ///
  /// In en, this message translates to:
  /// **'Payout requests'**
  String get payoutRequestsTitle;

  /// Page title.
  ///
  /// In en, this message translates to:
  /// **'Transaction history'**
  String get transactionHistoryTitle;

  /// Load error.
  ///
  /// In en, this message translates to:
  /// **'Could not load transactions.'**
  String get transactionsLoadError;

  /// Empty state title.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get transactionsEmptyTitle;

  /// Empty state body.
  ///
  /// In en, this message translates to:
  /// **'Complete deliveries to earn.'**
  String get transactionsEmptyBody;

  /// Transaction status.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusFailed;

  /// Transaction status.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// Transaction status.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// Transaction status.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// Snackbar after handover request.
  ///
  /// In en, this message translates to:
  /// **'Requested. Waiting for Admin to confirm the cash arrived.'**
  String get handoverRequestedSnack;

  /// Load error.
  ///
  /// In en, this message translates to:
  /// **'Could not load your cash in hand.'**
  String get cashInHandLoadError;

  /// Heading for the amount owed to BRUM.
  ///
  /// In en, this message translates to:
  /// **'You owe BRUM'**
  String get youOweBrum;

  /// Cash over limit: jobs paused.
  ///
  /// In en, this message translates to:
  /// **'Over the limit. No new rides or deliveries until Admin confirms your handover.'**
  String get cashOverLimitHeld;

  /// Cash currently held by rider.
  ///
  /// In en, this message translates to:
  /// **'Cash in hand {amount}.'**
  String cashInHandAmount(String amount);

  /// Cash held with limit warning.
  ///
  /// In en, this message translates to:
  /// **'Cash in hand {amount}. New jobs pause once you go over a limit.'**
  String cashInHandAmountWithLimit(String amount);

  /// Handover button with amount.
  ///
  /// In en, this message translates to:
  /// **'Handover Cash · {amount}'**
  String handoverCashButtonAmount(String amount);

  /// Handover button.
  ///
  /// In en, this message translates to:
  /// **'Handover Cash'**
  String get handoverCashButton;

  /// Cash breakdown label.
  ///
  /// In en, this message translates to:
  /// **'Food deliveries'**
  String get foodDeliveriesLabel;

  /// Cash breakdown label.
  ///
  /// In en, this message translates to:
  /// **'Rides'**
  String get ridesLabel;

  /// Credit badge.
  ///
  /// In en, this message translates to:
  /// **'+{amount} credit'**
  String creditBadge(String amount);

  /// Credit from over-deposit.
  ///
  /// In en, this message translates to:
  /// **'You have {amount} credit from an earlier over-deposit — it\'ll count against what you owe next.'**
  String creditFromOverDeposit(String amount);

  /// Pending handover.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Admin to confirm {amount}.'**
  String waitingAdminConfirmAmount(String amount);

  /// Handover dialog heading.
  ///
  /// In en, this message translates to:
  /// **'Amount you\'re bringing'**
  String get handoverAmountHeading;

  /// Partial handover hint with minimum.
  ///
  /// In en, this message translates to:
  /// **'Lower this if you can\'t hand over the full amount right now — the rest stays outstanding for next time. Must be at least {amount} to cover your oldest job.'**
  String handoverLowerHintMin(String amount);

  /// Partial handover hint.
  ///
  /// In en, this message translates to:
  /// **'Lower this if you can\'t hand over the full amount right now — the rest stays outstanding for next time.'**
  String get handoverLowerHint;

  /// Validation: below minimum.
  ///
  /// In en, this message translates to:
  /// **'Enter at least {amount} to cover your oldest job'**
  String handoverMinError(String amount);

  /// Overpayment credited.
  ///
  /// In en, this message translates to:
  /// **'Bringing more than you owe (e.g. rounding up for a bank deposit machine that only takes round hundreds)? The extra {amount} is credited toward what you owe next time.'**
  String handoverOverpayNote(String amount);

  /// Heading above BRUM bank accounts.
  ///
  /// In en, this message translates to:
  /// **'Or deposit it to BRUM'**
  String get depositToBrum;

  /// Photo picker label.
  ///
  /// In en, this message translates to:
  /// **'Reference photo (optional)'**
  String get referencePhotoOptional;

  /// Photo picker hint.
  ///
  /// In en, this message translates to:
  /// **'e.g. bank deposit slip'**
  String get referencePhotoHint;

  /// Note in handover dialog.
  ///
  /// In en, this message translates to:
  /// **'This stays outstanding until Admin confirms they received it.'**
  String get handoverOutstandingNote;

  /// Submit handover.
  ///
  /// In en, this message translates to:
  /// **'Request confirm'**
  String get requestConfirmButton;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Hand over cash?'**
  String get handoverDialogTitle;

  /// Dialog subtitle.
  ///
  /// In en, this message translates to:
  /// **'Tells Admin you\'re bringing this in'**
  String get handoverDialogSubtitle;

  /// Rider share label.
  ///
  /// In en, this message translates to:
  /// **'You keep'**
  String get youKeepLabel;

  /// Banner title.
  ///
  /// In en, this message translates to:
  /// **'Jobs paused · Handover needed'**
  String get jobsPausedHandoverTitle;

  /// Banner body with amount.
  ///
  /// In en, this message translates to:
  /// **'Hand {amount} to admin to resume rides.'**
  String handToAdminAmount(String amount);

  /// Banner body.
  ///
  /// In en, this message translates to:
  /// **'Hand collected cash to admin to resume rides.'**
  String get handToAdminGeneric;

  /// Banner title.
  ///
  /// In en, this message translates to:
  /// **'Jobs paused · Payment not confirmed'**
  String get jobsPausedPaymentTitle;

  /// Banner body.
  ///
  /// In en, this message translates to:
  /// **'Tap to confirm the payment of your last ride.'**
  String get tapToConfirmLastRidePayment;

  /// Chart heading.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get last7Days;

  /// Chart bar tooltip.
  ///
  /// In en, this message translates to:
  /// **'{day}\n{amount}\n{trips} trips'**
  String chartTooltip(String day, String amount, String trips);

  /// Stat label.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// Stat label.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeekLabel;

  /// Stat label.
  ///
  /// In en, this message translates to:
  /// **'Avg / trip'**
  String get avgPerTripShort;

  /// Week-over-week growth.
  ///
  /// In en, this message translates to:
  /// **'WoW growth'**
  String get wowGrowth;

  /// Stat caption.
  ///
  /// In en, this message translates to:
  /// **'vs last week'**
  String get vsLastWeek;

  /// Wallet stat.
  ///
  /// In en, this message translates to:
  /// **'Lifetime earned'**
  String get lifetimeEarned;

  /// Wallet stat.
  ///
  /// In en, this message translates to:
  /// **'Pending payout'**
  String get pendingPayout;

  /// Wallet button.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get withdrawButton;

  /// Wallet button.
  ///
  /// In en, this message translates to:
  /// **'Ledger'**
  String get ledgerButton;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal request submitted.'**
  String get withdrawalSubmitted;

  /// Sheet title.
  ///
  /// In en, this message translates to:
  /// **'Request withdrawal'**
  String get requestWithdrawalTitle;

  /// Available balance and minimum.
  ///
  /// In en, this message translates to:
  /// **'Available: {available} · Min {min}'**
  String withdrawAvailableMin(String available, String min);

  /// Payout method: mobile wallet.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get mobileLabel;

  /// Validation: below minimum withdrawal.
  ///
  /// In en, this message translates to:
  /// **'Minimum {amount}'**
  String withdrawMinError(String amount);

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Exceeds available balance'**
  String get exceedsBalanceError;

  /// Payout mobile number field.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileNumberLabel;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Enter payout details'**
  String get enterPayoutDetailsError;

  /// Submit withdrawal.
  ///
  /// In en, this message translates to:
  /// **'Submit request'**
  String get submitRequestButton;

  /// QR validation.
  ///
  /// In en, this message translates to:
  /// **'Type the reference number or take a photo of the payment.'**
  String get qrReferenceOrPhotoError;

  /// QR validation.
  ///
  /// In en, this message translates to:
  /// **'That reference number is too short.'**
  String get qrReferenceTooShort;

  /// Amount label.
  ///
  /// In en, this message translates to:
  /// **'Customer pays'**
  String get customerPays;

  /// Load error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the QR. Check your connection.'**
  String get qrLoadError;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'After the customer pays'**
  String get afterCustomerPays;

  /// Instructions.
  ///
  /// In en, this message translates to:
  /// **'Type the reference number from the customer\'s bank app, or take a photo of it.'**
  String get qrReferenceInstructions;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Reference number'**
  String get referenceNumberLabel;

  /// Photo label.
  ///
  /// In en, this message translates to:
  /// **'Payment photo'**
  String get paymentPhotoLabel;

  /// Photo hint.
  ///
  /// In en, this message translates to:
  /// **'The customer\'s payment screen or slip'**
  String get paymentPhotoHint;

  /// Submit QR payment.
  ///
  /// In en, this message translates to:
  /// **'Send for checking'**
  String get sendForChecking;

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'BRUM checks the bank account, then adds your share to your wallet. You can take other rides meanwhile.'**
  String get qrCheckingNote;

  /// No QR configured.
  ///
  /// In en, this message translates to:
  /// **'BRUM has no QR set up yet. Collect cash for this ride.'**
  String get qrNotSetUp;

  /// QR image error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the QR.\nCheck your connection.'**
  String get qrLoadErrorShort;

  /// Load error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the bank details. Check your connection.'**
  String get bankDetailsLoadError;

  /// Empty state.
  ///
  /// In en, this message translates to:
  /// **'Bank details are not available yet. Contact BRUM.'**
  String get bankDetailsUnavailable;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Account number copied.'**
  String get accountNumberCopied;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get accountNameLabel;

  /// Copy button.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyButton;

  /// Bank branch label.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get branchLabel;

  /// Trip phase pill.
  ///
  /// In en, this message translates to:
  /// **'To store'**
  String get phaseToStore;

  /// Trip phase pill.
  ///
  /// In en, this message translates to:
  /// **'At store'**
  String get phaseAtStore;

  /// Trip phase pill.
  ///
  /// In en, this message translates to:
  /// **'Delivering'**
  String get phaseDelivering;

  /// Trip phase pill.
  ///
  /// In en, this message translates to:
  /// **'At customer'**
  String get phaseAtCustomer;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Could not open Google Maps'**
  String get couldNotOpenMaps;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Shop phone not available'**
  String get shopPhoneUnavailable;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Could not open phone dialer'**
  String get couldNotOpenDialer;

  /// Collect line: products amount.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get productsLabel;

  /// Collect line: delivery fee.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get deliveryLabel;

  /// Collect line: service charge.
  ///
  /// In en, this message translates to:
  /// **'Service charge'**
  String get serviceChargeLabel;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Collect from customer'**
  String get collectFromCustomer;

  /// Trip distance and delivery fee.
  ///
  /// In en, this message translates to:
  /// **'Trip {km} km · Delivery {fee}'**
  String tripKmDeliveryFee(String km, String fee);

  /// What to collect.
  ///
  /// In en, this message translates to:
  /// **'Products {amount} + delivery'**
  String collectProductsPlusDelivery(String amount);

  /// What to collect.
  ///
  /// In en, this message translates to:
  /// **'Products {amount} + delivery + service charge'**
  String collectProductsPlusDeliveryService(String amount);

  /// What to collect.
  ///
  /// In en, this message translates to:
  /// **'Products already paid — delivery only'**
  String get productsPaidDeliveryOnly;

  /// What to collect.
  ///
  /// In en, this message translates to:
  /// **'Products already paid — delivery + service charge'**
  String get productsPaidDeliveryService;

  /// Service charge note.
  ///
  /// In en, this message translates to:
  /// **'Includes service charge {amount}'**
  String includesServiceCharge(String amount);

  /// Guest delivery code prompt.
  ///
  /// In en, this message translates to:
  /// **'Ask the customer for their 4-digit code from SMS'**
  String get askCustomerSmsCode;

  /// Confirm delivery button.
  ///
  /// In en, this message translates to:
  /// **'Confirm delivered'**
  String get confirmDelivered;

  /// Customer label.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerLabel;

  /// Back button.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backButton;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Refresh order status'**
  String get refreshOrderStatus;

  /// Geofence warning.
  ///
  /// In en, this message translates to:
  /// **'You do not appear to be at the drop-off yet.'**
  String get notAtDropoffYet;

  /// Delivery dialog hint.
  ///
  /// In en, this message translates to:
  /// **'Cash confirmed. Hand over the order to finish.'**
  String get cashConfirmedHandOver;

  /// Delivery dialog hint.
  ///
  /// In en, this message translates to:
  /// **'Confirm the cash first, then mark the order delivered.'**
  String get confirmCashFirst;

  /// Delivery dialog hint.
  ///
  /// In en, this message translates to:
  /// **'Confirm you have handed the order to the customer.'**
  String get confirmHandedToCustomer;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Mark delivered?'**
  String get markDeliveredTitle;

  /// Dialog subtitle.
  ///
  /// In en, this message translates to:
  /// **'Paid online — no cash to collect'**
  String get paidOnlineNoCash;

  /// Dialog subtitle.
  ///
  /// In en, this message translates to:
  /// **'Collect the cash, then hand over'**
  String get collectCashThenHandOver;

  /// Section label.
  ///
  /// In en, this message translates to:
  /// **'COLLECT FROM CUSTOMER'**
  String get collectFromCustomerCaps;

  /// No cash note.
  ///
  /// In en, this message translates to:
  /// **'Already paid online. Do not collect any cash.'**
  String get alreadyPaidDoNotCollect;

  /// No cash note.
  ///
  /// In en, this message translates to:
  /// **'Nothing to collect for this order.'**
  String get nothingToCollect;

  /// Cash confirmed state.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get paymentReceived;

  /// Confirm cash button.
  ///
  /// In en, this message translates to:
  /// **'Confirm {amount} received'**
  String confirmAmountReceived(String amount);

  /// Map marker title.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youMarker;

  /// Map stop marker.
  ///
  /// In en, this message translates to:
  /// **'Stop {n}'**
  String stopNumber(String n);

  /// Trip phase.
  ///
  /// In en, this message translates to:
  /// **'To customer'**
  String get phaseToCustomer;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Call shop'**
  String get callShopTooltip;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Navigate to store'**
  String get navigateToStoreTooltip;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Open Maps'**
  String get openMapsTooltip;

  /// Live trip distance and fee.
  ///
  /// In en, this message translates to:
  /// **'Trip {km} km · Fee {fee}'**
  String tripKmFee(String km, String fee);

  /// Fee line.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee · products paid'**
  String get deliveryFeeProductsPaid;

  /// Delivery fee line.
  ///
  /// In en, this message translates to:
  /// **'Delivery {amount}'**
  String deliveryAmount(String amount);

  /// Cash to collect.
  ///
  /// In en, this message translates to:
  /// **'Collect {amount}'**
  String collectAmount(String amount);

  /// No cash.
  ///
  /// In en, this message translates to:
  /// **'Paid online — nothing to collect'**
  String get paidOnlineNothingToCollect;

  /// Step label.
  ///
  /// In en, this message translates to:
  /// **'1 · STORE'**
  String get stepStore;

  /// Step label.
  ///
  /// In en, this message translates to:
  /// **'2 · CUSTOMER'**
  String get stepCustomer;

  /// Slide action: order picked up.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get pickedUpButton;

  /// Slide action: delivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get deliveredButton;

  /// Fallback stop label.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopGeneric;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'To pickup'**
  String get phaseToPickup;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'At pickup'**
  String get phaseAtPickup;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'To stop 1'**
  String get phaseToStop1;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'At stop 1'**
  String get phaseAtStop1;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'To stop 2'**
  String get phaseToStop2;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'At stop 2'**
  String get phaseAtStop2;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'On trip'**
  String get phaseOnTrip;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'At dropoff'**
  String get phaseAtDropoff;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Enter Start PIN'**
  String get enterStartPinTitle;

  /// Dialog message.
  ///
  /// In en, this message translates to:
  /// **'Ask the customer for the 4-digit Start PIN shown in their BRUM app.'**
  String get enterStartPinMessage;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Start trip'**
  String get startTripButton;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Could not get your current location. Try again.'**
  String get locationUnavailableRetry;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Could not complete trip.'**
  String get couldNotCompleteTrip;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Enter drop-off PIN'**
  String get enterDropoffPinTitle;

  /// Dialog message.
  ///
  /// In en, this message translates to:
  /// **'You\'re away from the pinned drop-off. Ask the passenger for the PIN shown on their ride screen to complete this ride.'**
  String get enterDropoffPinMessage;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Complete ride'**
  String get completeRideButton;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Sent. BRUM is checking the payment.'**
  String get qrSentChecking;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Cancel this ride?'**
  String get cancelRideTitle;

  /// Dialog message.
  ///
  /// In en, this message translates to:
  /// **'The passenger will be notified and the trip will end.'**
  String get cancelRideMessage;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Cancel ride'**
  String get cancelRideButton;

  /// Dialog keep button.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keepButton;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'This ride was cancelled'**
  String get rideWasCancelled;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'The passenger cancelled this ride. Nothing more to do here.'**
  String get passengerCancelledRide;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Back to rides'**
  String get backToRides;

  /// App bar.
  ///
  /// In en, this message translates to:
  /// **'Ride details'**
  String get rideDetailsTitle;

  /// Waiting status.
  ///
  /// In en, this message translates to:
  /// **'Waiting at stop {n}'**
  String waitingAtStopN(String n);

  /// Waiting status.
  ///
  /// In en, this message translates to:
  /// **'Mid-ride wait'**
  String get midRideWait;

  /// Ride phase.
  ///
  /// In en, this message translates to:
  /// **'To dropoff'**
  String get phaseToDropoff;

  /// CTA.
  ///
  /// In en, this message translates to:
  /// **'Continue from stop {n}'**
  String continueFromStopN(String n);

  /// CTA.
  ///
  /// In en, this message translates to:
  /// **'Resume trip'**
  String get resumeTrip;

  /// CTA.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get arrivedButton;

  /// CTA.
  ///
  /// In en, this message translates to:
  /// **'Arrived at stop 1'**
  String get arrivedAtStop1;

  /// CTA.
  ///
  /// In en, this message translates to:
  /// **'Arrived at stop 2'**
  String get arrivedAtStop2;

  /// CTA.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get completeButton;

  /// Pickup title.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickupTitle;

  /// Dropoff title.
  ///
  /// In en, this message translates to:
  /// **'Dropoff'**
  String get dropoffTitle;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Call passenger'**
  String get callPassenger;

  /// Payment note.
  ///
  /// In en, this message translates to:
  /// **'Online payment — collected after the ride, no cash now'**
  String get onlinePaymentAfterRide;

  /// Payment note.
  ///
  /// In en, this message translates to:
  /// **'Passenger pays {amount} by QR at the end'**
  String passengerPaysQrAtEnd(String amount);

  /// Payment note.
  ///
  /// In en, this message translates to:
  /// **'Collect {amount} cash from passenger'**
  String collectCashFromPassenger(String amount);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Wait / Pause trip'**
  String get waitPauseTrip;

  /// Waiting card.
  ///
  /// In en, this message translates to:
  /// **'Waiting at stop'**
  String get waitingAtStop;

  /// Waiting card.
  ///
  /// In en, this message translates to:
  /// **'Waiting timer active'**
  String get waitingTimerActive;

  /// Waiting card.
  ///
  /// In en, this message translates to:
  /// **'Mid-ride waiting recorded'**
  String get midRideWaitingRecorded;

  /// PIN lockout.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong PINs. Try again in 2 minutes.'**
  String get tooManyWrongPins;

  /// Wrong PIN.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Ask the passenger to check their BRUM app.'**
  String get wrongPin;

  /// PIN field title.
  ///
  /// In en, this message translates to:
  /// **'Enter the 4-digit Start PIN'**
  String get enterStartPinPrompt;

  /// PIN help.
  ///
  /// In en, this message translates to:
  /// **'Ask the passenger for the PIN in their BRUM app. The trip starts when it matches.'**
  String get startPinHelp;

  /// Ride status.
  ///
  /// In en, this message translates to:
  /// **'Looking for rider'**
  String get rideStatusSearching;

  /// Ride status.
  ///
  /// In en, this message translates to:
  /// **'Head to pickup'**
  String get rideStatusHeadToPickup;

  /// Ride status.
  ///
  /// In en, this message translates to:
  /// **'Arrived at pickup'**
  String get rideStatusArrived;

  /// Ride status.
  ///
  /// In en, this message translates to:
  /// **'Trip in progress'**
  String get rideStatusInProgress;

  /// Section title.
  ///
  /// In en, this message translates to:
  /// **'Passenger rides'**
  String get passengerRidesTitle;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'QR payment rejected'**
  String get qrPaymentRejected;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'Confirm payment'**
  String get confirmPaymentStatus;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'QR payment being checked'**
  String get qrPaymentBeingChecked;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'Not paid · reported'**
  String get notPaidReported;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'No passenger rides for your vehicle right now.'**
  String get noPassengerRides;

  /// Disabled CTA.
  ///
  /// In en, this message translates to:
  /// **'Busy on another job'**
  String get busyOnAnotherJob;

  /// CTA.
  ///
  /// In en, this message translates to:
  /// **'Accept Ride'**
  String get acceptRide;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Ride accepted.'**
  String get rideAccepted;

  /// Vehicle and distance chip.
  ///
  /// In en, this message translates to:
  /// **'{vehicle} · {km} km'**
  String vehicleDistanceChip(String vehicle, String km);

  /// Payment chip.
  ///
  /// In en, this message translates to:
  /// **'Collect cash'**
  String get collectCash;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'EST. FARE'**
  String get estFareCaps;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Did you get cash in hand?'**
  String get cashInHandTitle;

  /// Dialog message.
  ///
  /// In en, this message translates to:
  /// **'If the customer paid by QR, do not press this. The QR payment will be cancelled and this money will count as cash you hold for BRUM.'**
  String get cashInHandMessage;

  /// Confirm.
  ///
  /// In en, this message translates to:
  /// **'Yes, I have the cash'**
  String get yesIHaveCash;

  /// Dialog cancel.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get goBackButton;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Customer didn\'t pay?'**
  String get customerDidntPayTitle;

  /// Dialog message.
  ///
  /// In en, this message translates to:
  /// **'BRUM will be told and you can take new jobs. Nothing is added to your wallet unless the customer pays later.'**
  String get customerDidntPayMessage;

  /// Confirm report unpaid.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportButton;

  /// Sheet title.
  ///
  /// In en, this message translates to:
  /// **'Ride completed'**
  String get rideCompletedTitle;

  /// Fare note.
  ///
  /// In en, this message translates to:
  /// **'Includes {amount} for the longer drop-off'**
  String includesLongerDropoff(String amount);

  /// Fare note.
  ///
  /// In en, this message translates to:
  /// **'Includes {amount} for {mins, plural, =1{1 min} other{{mins} mins}} waiting'**
  String includesWaiting(String amount, int mins);

  /// Distance.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String kmValue(String km);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneButton;

  /// Paid banner.
  ///
  /// In en, this message translates to:
  /// **'{amount} QR payment confirmed'**
  String amountQrConfirmed(String amount);

  /// Paid banner.
  ///
  /// In en, this message translates to:
  /// **'{amount} cash payment confirmed'**
  String amountCashConfirmed(String amount);

  /// Paid banner.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid online'**
  String amountPaidOnline(String amount);

  /// QR wait.
  ///
  /// In en, this message translates to:
  /// **'BRUM is checking the QR payment. This screen changes by itself when it is confirmed, and then you can take new jobs.'**
  String get qrCheckingWait;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get cashReceived;

  /// Notice.
  ///
  /// In en, this message translates to:
  /// **'This payment was refunded.'**
  String get paymentRefunded;

  /// Notice.
  ///
  /// In en, this message translates to:
  /// **'You reported that the customer didn\'t pay. BRUM will follow up.'**
  String get reportedUnpaid;

  /// Notice.
  ///
  /// In en, this message translates to:
  /// **'QR payment rejected: {reason}'**
  String qrRejectedWithReason(String reason);

  /// Notice.
  ///
  /// In en, this message translates to:
  /// **'Payment not confirmed yet.'**
  String get paymentNotConfirmedYet;

  /// Notice.
  ///
  /// In en, this message translates to:
  /// **'Customer pays online now. No cash to collect.'**
  String get customerPaysOnlineNow;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Customer didn\'t pay'**
  String get customerDidntPay;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'{plan} activated with wallet balance!'**
  String planActivatedWithWallet(String plan);

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Bank slip submitted! Admin will verify and activate your subscription.'**
  String get bankSlipSubmitted;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Payment still pending in PayHere. Complete the payment in the browser.'**
  String get payherePending;

  /// Success title.
  ///
  /// In en, this message translates to:
  /// **'Subscription Activated!'**
  String get subscriptionActivated;

  /// Success body.
  ///
  /// In en, this message translates to:
  /// **'Your {plan} is now active ({remaining}). You can go online and accept unlimited rides and deliveries with 0% commission cuts!'**
  String subscriptionActiveBody(String plan, String remaining);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Go Online & Start Riding'**
  String get goOnlineStartRiding;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Return to Dashboard'**
  String get returnToDashboard;

  /// Page title.
  ///
  /// In en, this message translates to:
  /// **'Rider Subscriptions'**
  String get riderSubscriptionsTitle;

  /// Retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryButton;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'No plans available at the moment.'**
  String get noPlansAvailable;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Status'**
  String get refreshStatusTooltip;

  /// Buy button.
  ///
  /// In en, this message translates to:
  /// **'Get {plan} — {price}'**
  String getPlanForPrice(String plan, String price);

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'Encrypted PayHere Checkout · 0% Platform Commission'**
  String get payhereCheckoutNote;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Payment in Progress'**
  String get paymentInProgress;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Cancel wait'**
  String get cancelWaitTooltip;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'Complete your payment in PayHere. Once finished, your subscription will activate automatically.'**
  String get completePayherePayment;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Check Status'**
  String get checkStatusButton;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Bank Transfer Under Review'**
  String get bankTransferUnderReview;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'Your deposit slip for {plan} ({amount}) is awaiting Admin approval.'**
  String depositSlipAwaiting(String plan, String amount);

  /// Fallback plan name.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscriptionWord;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'0% COMMISSION'**
  String get zeroCommissionCaps;

  /// Headline.
  ///
  /// In en, this message translates to:
  /// **'Keep 100% of every fare'**
  String get keepEveryFare;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'Zero platform cuts on rides and deliveries.'**
  String get zeroPlatformCuts;

  /// Perk.
  ///
  /// In en, this message translates to:
  /// **'0% Cut'**
  String get zeroCut;

  /// Perk.
  ///
  /// In en, this message translates to:
  /// **'Unlimited Jobs'**
  String get unlimitedJobs;

  /// Perk.
  ///
  /// In en, this message translates to:
  /// **'Instant'**
  String get instantPerk;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Select a Plan'**
  String get selectAPlan;

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'All plans include 0% cut'**
  String get allPlansZeroCut;

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'Your 3-Day Free Trial is currently active ({remaining}). You can choose a new plan once your trial ends.'**
  String trialActiveNote(String remaining);

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'Your {plan} is currently active ({remaining}). You can choose a new plan once it expires.'**
  String planActiveNote(String plan, String remaining);

  /// Plan title.
  ///
  /// In en, this message translates to:
  /// **'3-Day Free Trial'**
  String get freeTrial3Day;

  /// Plan subtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlimited rides & 0% commission'**
  String get unlimitedRidesZeroCommission;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Expiring Soon'**
  String get expiringSoon;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeBadge;

  /// Countdown unit.
  ///
  /// In en, this message translates to:
  /// **'DAYS'**
  String get countdownDays;

  /// Countdown unit.
  ///
  /// In en, this message translates to:
  /// **'HOURS'**
  String get countdownHours;

  /// Countdown unit.
  ///
  /// In en, this message translates to:
  /// **'MINS'**
  String get countdownMins;

  /// Countdown unit.
  ///
  /// In en, this message translates to:
  /// **'SECS'**
  String get countdownSecs;

  /// Expiry.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String validUntil(String date);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Extend'**
  String get extendButton;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Subscription Expired'**
  String get subscriptionExpired;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'No Active Subscription'**
  String get noActiveSubscription;

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'You are on pay per ride. A plan is optional.'**
  String get payPerRideNote;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expiredBadge;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactiveBadge;

  /// Explainer.
  ///
  /// In en, this message translates to:
  /// **'You can go online without a plan and pay BRUM a fee per job. With a 1, 7, 14 or 30-day plan you pay no fee per job.'**
  String get planOptionalExplainer;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Choose a Subscription Plan'**
  String get chooseSubscriptionPlan;

  /// Validation.
  ///
  /// In en, this message translates to:
  /// **'Please attach your bank deposit slip photo.'**
  String get attachDepositSlip;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'You must be signed in.'**
  String get mustBeSignedIn;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Bank Transfer'**
  String get bankTransferTitle;

  /// Instructions.
  ///
  /// In en, this message translates to:
  /// **'Deposit or transfer the exact amount to our bank account below, then upload the receipt slip.'**
  String get bankTransferInstructions;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'BRUM Official Account'**
  String get brumOfficialAccount;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Total Payable'**
  String get totalPayable;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Deposit Reference / Note (Optional)'**
  String get depositReferenceLabel;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Your phone number or deposit ref'**
  String get depositReferenceHint;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Upload Deposit Slip / Receipt *'**
  String get uploadDepositSlip;

  /// Photo label.
  ///
  /// In en, this message translates to:
  /// **'Deposit Receipt Slip'**
  String get depositReceiptSlip;

  /// Photo hint.
  ///
  /// In en, this message translates to:
  /// **'Photo of bank slip or CDM transfer receipt'**
  String get depositReceiptHint;

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'Admin will verify your slip and activate your subscription shortly.'**
  String get adminWillVerifySlip;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Submit Slip'**
  String get submitSlip;

  /// Fee line.
  ///
  /// In en, this message translates to:
  /// **'Plan active · no BRUM fee'**
  String get feePlanActive;

  /// Fee line.
  ///
  /// In en, this message translates to:
  /// **'BRUM fee: {rate} of the delivery fee'**
  String feeRateOfDelivery(String rate);

  /// Fee line.
  ///
  /// In en, this message translates to:
  /// **'BRUM fee: {rate} of the fare'**
  String feeRateOfFare(String rate);

  /// Fee line.
  ///
  /// In en, this message translates to:
  /// **'BRUM fee: {rate}'**
  String feeRate(String rate);

  /// Fee line.
  ///
  /// In en, this message translates to:
  /// **'you keep {amount}'**
  String feeYouKeep(String amount);

  /// Fee line, cash job.
  ///
  /// In en, this message translates to:
  /// **'Hand over {fee}{rate} to BRUM · {keep}'**
  String feeHandOver(String fee, String rate, String keep);

  /// Fee line.
  ///
  /// In en, this message translates to:
  /// **'BRUM fee {fee}{rate} · {keep}'**
  String feeCharged(String fee, String rate, String keep);

  /// Plan duration.
  ///
  /// In en, this message translates to:
  /// **'24 Hours • Unlimited jobs'**
  String get duration24h;

  /// Plan duration.
  ///
  /// In en, this message translates to:
  /// **'1 Week • Unlimited jobs'**
  String get duration1w;

  /// Plan duration.
  ///
  /// In en, this message translates to:
  /// **'2 Weeks • Unlimited jobs'**
  String get duration2w;

  /// Plan duration.
  ///
  /// In en, this message translates to:
  /// **'1 Month • Unlimited jobs'**
  String get duration1m;

  /// Plan duration.
  ///
  /// In en, this message translates to:
  /// **'{days} Days • Unlimited jobs'**
  String durationDays(String days);

  /// Savings badge.
  ///
  /// In en, this message translates to:
  /// **'SAVE {pct}%'**
  String savePercent(String pct);

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'BEST VALUE'**
  String get bestValueBadge;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'POPULAR'**
  String get popularBadge;

  /// Status badge.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE'**
  String get activeCaps;

  /// Per-day price.
  ///
  /// In en, this message translates to:
  /// **'{amount}/day'**
  String perDayPrice(String amount);

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'24h pass'**
  String get pass24h;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Choose Payment'**
  String get choosePayment;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Select how you would like to pay for your subscription.'**
  String get selectHowToPay;

  /// Option.
  ///
  /// In en, this message translates to:
  /// **'Wallet Balance'**
  String get walletBalance;

  /// Option subtitle.
  ///
  /// In en, this message translates to:
  /// **'Available: {amount} · Instant 1-tap'**
  String walletAvailableInstant(String amount);

  /// Option subtitle.
  ///
  /// In en, this message translates to:
  /// **'Insufficient balance ({amount})'**
  String walletInsufficient(String amount);

  /// Tag.
  ///
  /// In en, this message translates to:
  /// **'INSTANT'**
  String get instantTag;

  /// Option.
  ///
  /// In en, this message translates to:
  /// **'Card Payment (Online)'**
  String get cardPaymentOnline;

  /// Option subtitle.
  ///
  /// In en, this message translates to:
  /// **'Visa, Mastercard, Genie, eZ Cash · Instant'**
  String get cardPaymentSubtitle;

  /// Option.
  ///
  /// In en, this message translates to:
  /// **'Bank Transfer / CDM'**
  String get bankTransferCdm;

  /// Option subtitle.
  ///
  /// In en, this message translates to:
  /// **'Deposit to bank & upload slip · Admin verified'**
  String get bankTransferSubtitle;

  /// Tag.
  ///
  /// In en, this message translates to:
  /// **'SLIP UPLOAD'**
  String get slipUploadTag;

  /// Order status.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get statusReadyForPickup;

  /// Order status.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get statusOnTheWay;

  /// Order status.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get statusAccepted;

  /// Order status.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get statusAssigned;

  /// Tab title.
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get jobsTitle;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Delivery history'**
  String get tripHistoryTooltip;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Approval pending'**
  String get approvalPending;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'An admin must approve your profile before you can take jobs.'**
  String get adminMustApprove;

  /// Section.
  ///
  /// In en, this message translates to:
  /// **'Open deliveries'**
  String get openDeliveries;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get liveLabel;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineLabel;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get onlineLabel;

  /// Section.
  ///
  /// In en, this message translates to:
  /// **'My deliveries'**
  String get myDeliveries;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAllButton;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Could not load deliveries. Pull to refresh.'**
  String get couldNotLoadDeliveries;

  /// Filter.
  ///
  /// In en, this message translates to:
  /// **'All Jobs'**
  String get filterAllJobs;

  /// Filter.
  ///
  /// In en, this message translates to:
  /// **'Deliveries'**
  String get filterDeliveries;

  /// Filter.
  ///
  /// In en, this message translates to:
  /// **'Passenger Rides'**
  String get filterPassengerRides;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'You\'re currently offline'**
  String get youAreOffline;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'Go online from Home to receive live delivery offers.'**
  String get goOnlineForOffers;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Home →'**
  String get homeArrowButton;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE DELIVERY'**
  String get activeDeliveryCaps;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'Assigned deliveries will show here after approval.'**
  String get assignedAfterApproval;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'Accepted jobs will appear here while you deliver.'**
  String get acceptedJobsAppearHere;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'Go online from Home to claim and deliver orders.'**
  String get goOnlineToClaim;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load jobs'**
  String get couldNotLoadJobs;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'No open jobs nearby'**
  String get noOpenJobsNearby;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'Stay online — new delivery offers will show up here.'**
  String get stayOnlineForOffers;

  /// Blocked.
  ///
  /// In en, this message translates to:
  /// **'Finish current delivery first'**
  String get finishCurrentDeliveryFirst;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Claim Job'**
  String get claimJobButton;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'PAYOUT'**
  String get payoutCaps;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'PICKUP'**
  String get pickupCaps;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'DROPOFF'**
  String get dropoffCaps;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get orderDetailsTitle;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'Order not found'**
  String get orderNotFound;

  /// Banner.
  ///
  /// In en, this message translates to:
  /// **'Emergency order — customer requested a rush delivery'**
  String get emergencyOrderNote;

  /// Banner.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for {when}'**
  String scheduledForWhen(String when);

  /// Money row.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotalLabel;

  /// Money row.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discountLabel;

  /// Money row.
  ///
  /// In en, this message translates to:
  /// **'COD to collect'**
  String get codToCollect;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneLabel;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteLabel;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemsLabel;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Call shop'**
  String get callShopButton;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Call customer'**
  String get callCustomerButton;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Continue trip'**
  String get continueTripButton;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergencyBadge;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Scheduled {when}'**
  String scheduledBadge(String when);

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Trip history'**
  String get tripHistoryTitle;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'No rides yet'**
  String get noRidesYet;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'No deliveries yet'**
  String get noDeliveriesYet;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'No deliveries or rides yet'**
  String get noDeliveriesOrRidesYet;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'Completed trips and rides will show up here.'**
  String get completedTripsShowHere;

  /// Segment.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMoreButton;

  /// Row status.
  ///
  /// In en, this message translates to:
  /// **'Ride · Completed'**
  String get rideCompleted;

  /// Row status.
  ///
  /// In en, this message translates to:
  /// **'Delivery · Completed'**
  String get deliveryCompleted;

  /// Row status.
  ///
  /// In en, this message translates to:
  /// **'Ride · Cancelled'**
  String get rideCancelled;

  /// Row status.
  ///
  /// In en, this message translates to:
  /// **'Delivery · Cancelled'**
  String get deliveryCancelled;

  /// Semantics label.
  ///
  /// In en, this message translates to:
  /// **'Recenter map on your location'**
  String get recenterMapLabel;

  /// Semantics label.
  ///
  /// In en, this message translates to:
  /// **'Driver profile and status'**
  String get driverProfileStatusLabel;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'TODAY'**
  String get todayCaps;

  /// Status line.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open job nearby} other{{count} open jobs nearby}}'**
  String openJobsNearby(int count);

  /// Status line.
  ///
  /// In en, this message translates to:
  /// **'Searching for offers'**
  String get searchingForOffers;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get youAreOfflineShort;

  /// KPI pill.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get kpiDone;

  /// KPI pill.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get kpiOpen;

  /// Plan chip.
  ///
  /// In en, this message translates to:
  /// **'Trial · {remaining}'**
  String trialRemaining(String remaining);

  /// Plan chip.
  ///
  /// In en, this message translates to:
  /// **'Pay per ride'**
  String get payPerRide;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Plans →'**
  String get plansArrow;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'ONLINE · Accepting offers'**
  String get onlineAcceptingOffers;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Go Offline'**
  String get goOfflineButton;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'GO ONLINE'**
  String get goOnlineCaps;

  /// Name fallback.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get driverFallbackName;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'ACTION NEEDED'**
  String get actionNeededCaps;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'VERIFICATION IN PROGRESS'**
  String get verificationInProgressCaps;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Application not approved'**
  String get applicationNotApproved;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Waiting for admin approval'**
  String get waitingForAdminApproval;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'Contact Brum support if you think this is a mistake.'**
  String get contactSupportIfMistake;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'Hi {name} — you can go online as soon as our team verifies your documents.'**
  String pendingApprovalHi(String name);

  /// Banner.
  ///
  /// In en, this message translates to:
  /// **'Documents expired — renew now to keep taking jobs.'**
  String get documentsExpiredRenew;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get renewButton;

  /// Nav tab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Nav tab.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get navEarnings;

  /// Nav tab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'You\'re online'**
  String get youAreOnlineShort;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Ready for delivery offers'**
  String get readyForDeliveryOffers;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Go online to receive jobs'**
  String get goOnlineToReceiveJobs;

  /// Loading text.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loadingEllipsis;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'A new version of Brum Driver is available. Please update to keep using the app.'**
  String get newVersionAvailable;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Update Required'**
  String get updateRequiredTitle;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get updateNowButton;

  /// Fallback.
  ///
  /// In en, this message translates to:
  /// **'Report not available. Generate a report first.'**
  String get reportNotAvailable;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Go to reports'**
  String get goToReports;

  /// Fallback.
  ///
  /// In en, this message translates to:
  /// **'Profile not available. Open your profile first.'**
  String get profileNotAvailable;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Go to settings'**
  String get goToSettings;

  /// 404.
  ///
  /// In en, this message translates to:
  /// **'This page could not be found.'**
  String get pageNotFound;

  /// Loading.
  ///
  /// In en, this message translates to:
  /// **'Loading trip…'**
  String get loadingTrip;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'Ride not found'**
  String get rideNotFound;

  /// Loading.
  ///
  /// In en, this message translates to:
  /// **'Loading ride…'**
  String get loadingRide;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotificationsYet;

  /// Untitled notification.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateFallbackTitle;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportTitle;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Could not load this report.'**
  String get couldNotLoadReport;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export'**
  String get nothingToExport;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Preview & export PDF'**
  String get previewExportPdf;

  /// Preset.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get presetWeek;

  /// Preset.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get presetMonth;

  /// Preset.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get presetCustom;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeButton;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'No activity in this period.'**
  String get noActivityInPeriod;

  /// Stat.
  ///
  /// In en, this message translates to:
  /// **'Total earnings'**
  String get totalEarnings;

  /// Stat.
  ///
  /// In en, this message translates to:
  /// **'Total jobs'**
  String get totalJobs;

  /// Stat.
  ///
  /// In en, this message translates to:
  /// **'Cash collected'**
  String get cashCollected;

  /// Stat.
  ///
  /// In en, this message translates to:
  /// **'Owed to admin'**
  String get owedToAdmin;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'In this report'**
  String get inThisReport;

  /// Row.
  ///
  /// In en, this message translates to:
  /// **'Deliveries completed'**
  String get deliveriesCompleted;

  /// Row.
  ///
  /// In en, this message translates to:
  /// **'Rides completed'**
  String get ridesCompleted;

  /// Row.
  ///
  /// In en, this message translates to:
  /// **'Kept from cash'**
  String get keptFromCash;

  /// Row.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get withdrawnLabel;

  /// Row.
  ///
  /// In en, this message translates to:
  /// **'Pending withdrawal'**
  String get pendingWithdrawal;

  /// Row.
  ///
  /// In en, this message translates to:
  /// **'Wallet transactions'**
  String get walletTransactions;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get recentActivity;

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'+ {count} more in the full PDF'**
  String moreInFullPdf(String count);

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Report preview'**
  String get reportPreviewTitle;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get deleteAccountQuestion;

  /// Dialog body.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes your Brum Driver sign-in and compliance photos. Earnings, cash-ledger, and payout records are kept for audit purposes. This cannot be undone.'**
  String get deleteAccountConfirmBody;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// Title/button.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountTitle;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'What happens when you delete your account'**
  String get whatHappensOnDelete;

  /// Bullet.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in and profile/compliance photos (license, insurance, vehicle, revenue license) are removed.'**
  String get deleteBulletPhotos;

  /// Bullet.
  ///
  /// In en, this message translates to:
  /// **'You immediately go offline and stop receiving jobs.'**
  String get deleteBulletOffline;

  /// Bullet.
  ///
  /// In en, this message translates to:
  /// **'Earnings, cash-ledger, and payout records are kept for audit and tax purposes, as required by law.'**
  String get deleteBulletRecordsKept;

  /// Bullet.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone from the app.'**
  String get deleteBulletCannotUndo;

  /// Warning.
  ///
  /// In en, this message translates to:
  /// **'A cash handover is awaiting admin confirmation. Wait for it to be confirmed before deleting your account.'**
  String get cashHandoverAwaitingBeforeDelete;

  /// Warning.
  ///
  /// In en, this message translates to:
  /// **'You are holding {amount} owed to admin. Hand it over before deleting your account.'**
  String holdingCashBeforeDelete(String amount);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Go to transactions'**
  String get goToTransactions;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get reasonOptional;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Tell us why you\'re leaving…'**
  String get tellUsWhyLeaving;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfileTitle;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhotoLabel;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Tap to change from gallery or camera'**
  String get tapToChangePhoto;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Personal details'**
  String get personalDetails;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Mobile (verified)'**
  String get mobileVerifiedLabel;

  /// Helper.
  ///
  /// In en, this message translates to:
  /// **'Phone can only change with a new OTP sign-in.'**
  String get phoneChangeNeedsOtp;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'NIC number'**
  String get nicNumberLabel;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cityLabel;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Vehicle details'**
  String get vehicleDetails;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Vehicle number'**
  String get vehicleNumberLabel;

  /// Button busy.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get savingEllipsis;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// Loading.
  ///
  /// In en, this message translates to:
  /// **'Loading profile…'**
  String get loadingProfile;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Could not load profile. Please try again.'**
  String get couldNotLoadProfile;

  /// Docs status.
  ///
  /// In en, this message translates to:
  /// **'All valid'**
  String get docsAllValid;

  /// Docs status.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 document expired} other{{count} documents expired}}'**
  String docsExpiredCount(int count);

  /// Docs status.
  ///
  /// In en, this message translates to:
  /// **'{doc} expires in {days}d'**
  String docExpiresInDays(String doc, String days);

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Driver Hub'**
  String get driverHubTitle;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'0% commission'**
  String get zeroCommission;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Get'**
  String get getBadge;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get documentsTitle;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get actionBadge;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Valid'**
  String get validBadge;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'PDF earnings export'**
  String get pdfEarningsExport;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Past trips & orders'**
  String get pastTripsOrders;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get logBadge;

  /// Section.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread alert} other{{count} unread alerts}}'**
  String unreadAlerts(int count);

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox and alerts'**
  String get inboxAndAlerts;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Profile & vehicle'**
  String get profileAndVehicle;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactionsTitle;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Payouts and wallet ledger'**
  String get payoutsAndLedger;

  /// Section.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpSection;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get sendFeedback;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Report a problem or suggest an idea'**
  String get reportProblemOrIdea;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Could not open WhatsApp or email. Message {contact}.'**
  String couldNotOpenFeedback(String contact);

  /// Section.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesSection;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Ride preferences and alerts'**
  String get ridePrefsAndAlerts;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// Switch state.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get onLabel;

  /// Switch state.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get offLabel;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutQuestion;

  /// Dialog body.
  ///
  /// In en, this message translates to:
  /// **'You will go offline and need to sign in again.'**
  String get signOutBody;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOutButton;

  /// Empty.
  ///
  /// In en, this message translates to:
  /// **'Sign in required.'**
  String get signInRequired;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Could not load your documents.'**
  String get couldNotLoadDocuments;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'{doc} renewed — awaiting admin review.'**
  String docRenewedAwaitingReview(String doc);

  /// Row.
  ///
  /// In en, this message translates to:
  /// **'No expiry date on file'**
  String get noExpiryOnFile;

  /// Row.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String expiresOn(String date);

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'New photo'**
  String get newPhotoLabel;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Upload a clear photo of the renewed document'**
  String get uploadRenewedDocHint;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Save renewal'**
  String get saveRenewal;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Expires in {days}d'**
  String expiresInDays(String days);

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'New expiry date'**
  String get newExpiryDate;

  /// Section.
  ///
  /// In en, this message translates to:
  /// **'Driving & Pass'**
  String get drivingAndPass;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Accept passenger rides'**
  String get acceptPassengerRides;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ll see passenger ride offers'**
  String get youWillSeeRideOffers;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery jobs only'**
  String get deliveryJobsOnly;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Subscription plans'**
  String get subscriptionPlans;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your active plan or buy a new plan'**
  String get managePlanSubtitle;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Peak alerts'**
  String get peakAlerts;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Busy-area nudges while you are offline'**
  String get peakAlertsOn;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'No busy-area alerts'**
  String get peakAlertsOff;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'New delivery offers'**
  String get newDeliveryOffers;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Delivery updates'**
  String get deliveryUpdates;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Earnings alerts'**
  String get earningsAlerts;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Promotions & tips'**
  String get promotionsAndTips;

  /// Section.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSection;

  /// Rating fallback.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newRatingBadge;

  /// Badge.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verifiedBadge;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editButton;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'RATING'**
  String get ratingCaps;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get accountCaps;

  /// Tile.
  ///
  /// In en, this message translates to:
  /// **'Ride alert sound'**
  String get rideAlertSound;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewButton;

  /// Onboarding.
  ///
  /// In en, this message translates to:
  /// **'Deliver with Brum'**
  String get onboardingTitle1;

  /// Onboarding.
  ///
  /// In en, this message translates to:
  /// **'Accept nearby jobs, navigate pickups and dropoffs, and earn on every trip.'**
  String get onboardingBody1;

  /// Onboarding.
  ///
  /// In en, this message translates to:
  /// **'Track your earnings'**
  String get onboardingTitle2;

  /// Onboarding.
  ///
  /// In en, this message translates to:
  /// **'See daily, weekly, and monthly payouts in one clean dashboard.'**
  String get onboardingBody2;

  /// Onboarding.
  ///
  /// In en, this message translates to:
  /// **'Stay verified'**
  String get onboardingTitle3;

  /// Onboarding.
  ///
  /// In en, this message translates to:
  /// **'Upload your license and vehicle details once — then go online in seconds.'**
  String get onboardingBody3;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStartedButton;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextButton;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Enter the full 6-digit code'**
  String get enterFullCode;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Phone verification expired. Request a new OTP.'**
  String get verificationExpiredRequestNew;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Signed in, but session is missing. Try again.'**
  String get sessionMissing;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Phone verification expired. Go back and try again.'**
  String get verificationExpiredGoBack;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Could not resend OTP. Try again.'**
  String get couldNotResendOtp;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'OTP code resent successfully.'**
  String get otpResent;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backTooltip;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Enter OTP'**
  String get enterOtpTitle;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code to finish registration'**
  String get enterCodeToFinishRegistration;

  /// Subtitle, phone follows.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to'**
  String get enterCodeSentTo;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Verify & submit'**
  String get verifyAndSubmit;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Verify & continue'**
  String get verifyAndContinue;

  /// Timer.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String resendInSeconds(String seconds);

  /// Prompt.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get the code?'**
  String get didntGetCode;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get resendButton;

  /// Semantics.
  ///
  /// In en, this message translates to:
  /// **'OTP digit {n} of {total}'**
  String otpDigitLabel(String n, String total);

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'This number is not registered as a rider yet. Tap Register below.'**
  String get numberNotRegistered;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number to get a code'**
  String get enterPhoneForCode;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Create an account with Register below.'**
  String get createAccountWithRegister;

  /// Prompt, link follows.
  ///
  /// In en, this message translates to:
  /// **'Still not registered? '**
  String get stillNotRegistered;

  /// Prompt, link follows.
  ///
  /// In en, this message translates to:
  /// **'New rider? '**
  String get newRider;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get registerLink;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to start earning'**
  String get signInToStartEarning;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Please agree to the Terms of Service and Privacy Policy.'**
  String get agreeToTermsError;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Could not send verification code. Please try again.'**
  String get couldNotSendCode;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Verification code sent to {phone}'**
  String codeSentTo(String phone);

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Select expiry date'**
  String get selectExpiryDate;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Name, phone, NIC and city'**
  String get namePhoneNicCity;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Your full name'**
  String get yourFullName;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumberLabel;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'What work do you want to do?'**
  String get whatWorkQuestion;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'You can select both if you want to do everything.'**
  String get selectBothHint;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Clear photos help approval go faster'**
  String get clearPhotosHelp;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Clear face photo'**
  String get clearFacePhoto;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Driving license (front)'**
  String get licenseFront;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Front of license'**
  String get frontOfLicense;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Driving license (back)'**
  String get licenseBack;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Back of license'**
  String get backOfLicense;

  /// Section.
  ///
  /// In en, this message translates to:
  /// **'Vehicle & licenses'**
  String get vehicleAndLicenses;

  /// Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle, insurance and revenue license'**
  String get vehicleInsuranceRevenue;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Vehicle type'**
  String get vehicleTypeLabel;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Vehicle photos'**
  String get vehiclePhotos;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Upload front, back, left and right views'**
  String get uploadFourViews;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Vehicle — {side}'**
  String vehicleSidePhoto(String side);

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Driving license expiry date'**
  String get licenseExpiryDate;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Insurance photo'**
  String get insurancePhoto;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Insurance certificate / card'**
  String get insuranceCertHint;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Insurance expiry date'**
  String get insuranceExpiryDate;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Revenue license photo'**
  String get revenueLicensePhoto;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Revenue license document'**
  String get revenueLicenseDocHint;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Revenue license expiry date'**
  String get revenueLicenseExpiryDate;

  /// Consent prefix.
  ///
  /// In en, this message translates to:
  /// **'I agree to the '**
  String get iAgreeToThe;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// Connector.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get andConnector;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// Progress.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOfTotal(String step, String total);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Verify phone & register'**
  String get verifyPhoneAndRegister;

  /// Prompt.
  ///
  /// In en, this message translates to:
  /// **'Already registered? '**
  String get alreadyRegistered;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInLink;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Could not finish registration. Check your details and try again.'**
  String get couldNotFinishRegistration;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Registration submitted. An admin must approve your account before you can drive.'**
  String get registrationSubmitted;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Submitting registration'**
  String get submittingRegistration;

  /// Body.
  ///
  /// In en, this message translates to:
  /// **'Uploading your photos and creating your rider profile. Please wait…'**
  String get uploadingPhotosWait;

  /// Tagline.
  ///
  /// In en, this message translates to:
  /// **'Deliver nearby. Earn every trip.'**
  String get splashTagline;

  /// Loading.
  ///
  /// In en, this message translates to:
  /// **'Getting ready…'**
  String get gettingReady;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Photo access needed'**
  String get photoAccessNeeded;

  /// Dialog body.
  ///
  /// In en, this message translates to:
  /// **'Brum Driver needs permission to read photos for registration. Open Settings, tap Permissions, then allow Photos (or Files and media).'**
  String get photoPermissionBody;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Camera access needed'**
  String get cameraAccessNeeded;

  /// Dialog body.
  ///
  /// In en, this message translates to:
  /// **'Brum Driver needs camera access to capture registration documents. Open Settings, tap Permissions, then allow Camera.'**
  String get cameraPermissionBody;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettingsButton;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Photo access is required to upload documents.'**
  String get photoAccessRequired;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'Camera access is required to capture documents.'**
  String get cameraAccessRequired;

  /// Sheet title.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// Option.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// Option hint.
  ///
  /// In en, this message translates to:
  /// **'Use your camera'**
  String get useYourCamera;

  /// Option.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// Option hint.
  ///
  /// In en, this message translates to:
  /// **'Pick an existing image'**
  String get pickExistingImage;

  /// Status.
  ///
  /// In en, this message translates to:
  /// **'Photo selected'**
  String get photoSelected;

  /// Hint.
  ///
  /// In en, this message translates to:
  /// **'Tap to take photo or choose from gallery'**
  String get tapToTakeOrChoose;

  /// Money row.
  ///
  /// In en, this message translates to:
  /// **'BRUM fees'**
  String get brumFeesLabel;

  /// Status badge.
  ///
  /// In en, this message translates to:
  /// **'CASH HOLD'**
  String get cashHoldCaps;

  /// Status badge.
  ///
  /// In en, this message translates to:
  /// **'NEAR LIMIT'**
  String get nearLimitCaps;

  /// Money label.
  ///
  /// In en, this message translates to:
  /// **'TO ADMIN'**
  String get toAdminCaps;

  /// Money label.
  ///
  /// In en, this message translates to:
  /// **'YOUR KEEP'**
  String get yourKeepCaps;

  /// Money label.
  ///
  /// In en, this message translates to:
  /// **'OWED TO ADMIN'**
  String get owedToAdminCaps;

  /// Money label.
  ///
  /// In en, this message translates to:
  /// **'AVAILABLE BALANCE'**
  String get availableBalanceCaps;

  /// Money label.
  ///
  /// In en, this message translates to:
  /// **'ONLINE JOBS'**
  String get onlineJobsCaps;

  /// QR tab.
  ///
  /// In en, this message translates to:
  /// **'QR {n}'**
  String qrNumber(String n);

  /// Semantics.
  ///
  /// In en, this message translates to:
  /// **'BRUM payment QR code'**
  String get brumPaymentQrLabel;

  /// Banner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 document expiring soon — renew to avoid interruption.} other{{count} documents expiring soon — renew to avoid interruption.}}'**
  String docsExpiringSoon(int count);

  /// Semantics.
  ///
  /// In en, this message translates to:
  /// **'{label}, slide to confirm'**
  String slideToConfirmLabel(String label);

  /// Semantics.
  ///
  /// In en, this message translates to:
  /// **'Today\'s earnings, {amount}. Tap to view earnings details'**
  String todayEarningsSemantics(String amount);

  /// Peak zone name fallback.
  ///
  /// In en, this message translates to:
  /// **'a nearby area'**
  String get nearbyAreaFallback;

  /// Peak banner title.
  ///
  /// In en, this message translates to:
  /// **'Lots of orders in {area} right now'**
  String peakZoneBusy(String area);

  /// Suffix.
  ///
  /// In en, this message translates to:
  /// **' · +{count} more'**
  String moreZones(String count);

  /// Peak banner.
  ///
  /// In en, this message translates to:
  /// **'{km} km away{more}'**
  String kmAwayMore(String km, String more);

  /// Peak banner.
  ///
  /// In en, this message translates to:
  /// **'{km} km away{more} · Go online'**
  String kmAwayMoreGoOnline(String km, String more);

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'New delivery request'**
  String get pushTitleNewDelivery;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled'**
  String get pushTitleOrderCancelled;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'Delivery completed'**
  String get pushTitleDeliveryCompleted;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'Earnings update'**
  String get pushTitleEarnings;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'Ride update'**
  String get pushTitleRideUpdate;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'Document expiring soon'**
  String get pushTitleDocExpiring;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'Document expired'**
  String get pushTitleDocExpired;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'Wallet update'**
  String get pushTitleWallet;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'Busy area nearby'**
  String get pushTitlePeak;

  /// Push title.
  ///
  /// In en, this message translates to:
  /// **'New ride request'**
  String get pushTitleNewRide;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'A new job is available. Open the app to accept.'**
  String get pushBodyNewDelivery;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'Order {orderId} was cancelled.'**
  String pushBodyOrderCancelledId(String orderId);

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'An order was cancelled.'**
  String get pushBodyOrderCancelled;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'Great job! Delivery marked complete.'**
  String get pushBodyDeliveryCompleted;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'You earned {amount}.'**
  String pushBodyEarned(String amount);

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'Check your earnings in the app.'**
  String get pushBodyEarningsCheck;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'Open the app for ride details.'**
  String get pushBodyRideUpdate;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'One of your documents is expiring soon. Renew it to keep taking jobs.'**
  String get pushBodyDocExpiring;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'A document has expired. Renew it now — you can\'t go online until it\'s updated.'**
  String get pushBodyDocExpired;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'Open the app to see your wallet.'**
  String get pushBodyWallet;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'Lots of orders near you. Go online!'**
  String get pushBodyPeak;

  /// Push body part.
  ///
  /// In en, this message translates to:
  /// **'Pickup: {place}'**
  String pushPickupLine(String place);

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'A passenger is waiting. Open the app to accept.'**
  String get pushBodyNewRide;

  /// Push body.
  ///
  /// In en, this message translates to:
  /// **'You have a new notification.'**
  String get pushBodyUnknown;

  /// Foreground service notification.
  ///
  /// In en, this message translates to:
  /// **'Brum Driver — active delivery'**
  String get fgsTripTitle;

  /// Foreground service notification.
  ///
  /// In en, this message translates to:
  /// **'Sharing your location for live tracking'**
  String get fgsTripText;

  /// Foreground service notification.
  ///
  /// In en, this message translates to:
  /// **'Brum Driver — online'**
  String get fgsIdleTitle;

  /// Foreground service notification.
  ///
  /// In en, this message translates to:
  /// **'Waiting for delivery offers nearby'**
  String get fgsIdleText;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'This phone number is not valid.'**
  String get authErrInvalidPhone;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Invalid or expired OTP. Try again.'**
  String get authErrInvalidOtp;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Still not registered'**
  String get authErrNotRegistered;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'This number is already registered. Sign in instead.'**
  String get authErrAlreadyRegistered;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Phone verification expired. Request a new OTP.'**
  String get authErrVerificationExpired;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait and try again.'**
  String get authErrTooManyAttempts;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Could not send verification SMS. Try again.'**
  String get authErrSmsSendFailed;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Authentication failed.'**
  String get authErrAuthFailed;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Could not upload photos. Try again or contact support.'**
  String get authErrUploadDenied;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Photo upload was cancelled. Check your connection and try again.'**
  String get authErrUploadCancelled;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Upload timed out. Use Wi‑Fi and try again.'**
  String get authErrUploadTimeout;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Could not upload photos. Please try again.'**
  String get authErrUploadFailed;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Verified phone does not match the number you entered.'**
  String get authErrPhoneMismatch;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Verify your phone with OTP before registering.'**
  String get authErrPhoneNotVerified;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Another phone session is active. Sign out, then try again.'**
  String get authErrSessionMismatch;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Phone verification timed out. Check your connection and try again.'**
  String get authErrVerificationTimeout;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Request a new OTP and try again.'**
  String get authErrSignInFailed;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Sign-in is temporarily unavailable. Try again later.'**
  String get authErrSignInUnavailable;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Could not save your rider profile. Sign in again and retry.'**
  String get authErrProfileSaveDenied;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Could not save your rider profile. Please try again.'**
  String get authErrProfileSaveFailed;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Could not start phone verification. Try again.'**
  String get authErrOtpStartFailed;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Could not complete phone sign-in. Try again.'**
  String get authErrOtpCompleteFailed;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Your registration details were lost — this can happen if the app restarts while you are entering the OTP code. Please fill in your details and photos again.'**
  String get authErrRegistrationDetailsLost;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Enter your full name (at least 2 characters).'**
  String get valFullNameShort;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number (e.g. 771234567 or 0771234567).'**
  String get valPhoneInvalidRegister;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number (e.g. 771234567).'**
  String get valPhoneInvalidLogin;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get valOtpCodeInvalid;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid NIC (9 digits + V or 12 digits).'**
  String get valNicInvalid;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Select your vehicle type.'**
  String get valVehicleTypeMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid vehicle number.'**
  String get valVehicleNumberInvalid;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Enter your city.'**
  String get valCityMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Select at least one job type you want to receive.'**
  String get valServiceTypesMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a profile photo.'**
  String get valProfilePhotoMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a photo of the front of your driving license.'**
  String get valLicenseFrontMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a photo of the back of your driving license.'**
  String get valLicenseBackMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a front photo.'**
  String get valVehiclePhotoFront;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a back photo.'**
  String get valVehiclePhotoBack;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a left side photo.'**
  String get valVehiclePhotoLeft;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a right side photo.'**
  String get valVehiclePhotoRight;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Select license expiry date.'**
  String get valLicenseExpiryMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'License must not be expired.'**
  String get valLicenseExpired;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a photo of your insurance.'**
  String get valInsurancePhotoMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Select insurance expiry date.'**
  String get valInsuranceExpiryMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Insurance must not be expired.'**
  String get valInsuranceExpired;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Add a photo of your revenue license.'**
  String get valRevenuePhotoMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Select revenue license expiry date.'**
  String get valRevenueExpiryMissing;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Revenue license must not be expired.'**
  String get valRevenueExpired;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get vehicleSideFront;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get vehicleSideBack;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Left side'**
  String get vehicleSideLeft;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Right side'**
  String get vehicleSideRight;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Clear front view of your vehicle'**
  String get vehicleSideFrontHint;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Clear rear view of your vehicle'**
  String get vehicleSideBackHint;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Clear left-side view'**
  String get vehicleSideLeftHint;

  /// Auth/registration error (T5b).
  ///
  /// In en, this message translates to:
  /// **'Clear right-side view'**
  String get vehicleSideRightHint;

  /// Caption under a delivery count stat tile. (T5b).
  ///
  /// In en, this message translates to:
  /// **'deliveries'**
  String get statCaptionDeliveries;

  /// Caption under an earnings stat tile. (T5b).
  ///
  /// In en, this message translates to:
  /// **'earnings'**
  String get statCaptionEarnings;

  /// Item count on an order card (count >= 1). (T5b).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String orderItemsSummary(int count);

  /// Shown on an order card when the item list is empty (T5b).
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderItemsFallback;

  /// Compliance document name. (T5b).
  ///
  /// In en, this message translates to:
  /// **'Driving license'**
  String get docKindDrivingLicense;

  /// Compliance document name. (T5b).
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get docKindInsurance;

  /// Compliance document name (vehicle revenue licence). (T5b).
  ///
  /// In en, this message translates to:
  /// **'Revenue license'**
  String get docKindRevenueLicense;

  /// Heading of the passenger details card on ride navigation. (Phase 1).
  ///
  /// In en, this message translates to:
  /// **'Passenger'**
  String get customerCardTitle;

  /// Shown when the passenger name is unknown. (Phase 1).
  ///
  /// In en, this message translates to:
  /// **'Passenger'**
  String get customerCardFallbackName;

  /// Label before the pickup address on the passenger card. (Phase 1).
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get customerCardPickup;

  /// Label before the drop-off address on the passenger card. (Phase 1).
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get customerCardDrop;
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
