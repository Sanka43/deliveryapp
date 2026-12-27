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

  /// Map marker for rider.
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
