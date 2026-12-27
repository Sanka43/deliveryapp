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

  @override
  String get cancelButton => 'Cancel';

  @override
  String get tryAgainButton => 'Try again';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusPaid => 'Paid';

  @override
  String get bankLabel => 'Bank';

  @override
  String get accountNumberLabel => 'Account number';

  @override
  String get amountLkrLabel => 'Amount (LKR)';

  @override
  String get enterAmountError => 'Enter an amount';

  @override
  String get shopMoney => 'Shop money';

  @override
  String get earningsWalletLoadError =>
      'Could not load wallet. Pull to refresh or try again.';

  @override
  String get earningsTitle => 'Earnings';

  @override
  String get earningsLedgerTooltip => 'Transactions & ledger';

  @override
  String get earningsCreditMismatch =>
      'Completed trips are showing here, but the wallet has not been credited yet. If this lasts more than a few minutes, contact support with the order number.';

  @override
  String get earningsPerformance => 'Performance';

  @override
  String get earningsRecentTrips => 'Recent trips & deliveries';

  @override
  String get earningsNoTripsInPeriod =>
      'No completed deliveries or rides in this period.';

  @override
  String get periodDaily => 'Daily';

  @override
  String get periodWeekly => 'Weekly';

  @override
  String get periodMonthly => 'Monthly';

  @override
  String get zeroFeeBadge => '0% Fee';

  @override
  String get completedTripsLabel => 'Completed trips';

  @override
  String get avgPerTripLabel => 'Avg per trip';

  @override
  String get withdrawalApproved => 'Approved';

  @override
  String get withdrawalRejectedRefunded => 'Rejected — refunded';

  @override
  String get withdrawalsLoadError => 'Could not load withdrawal requests.';

  @override
  String get payoutRequestsTitle => 'Payout requests';

  @override
  String get transactionHistoryTitle => 'Transaction history';

  @override
  String get transactionsLoadError => 'Could not load transactions.';

  @override
  String get transactionsEmptyTitle => 'No transactions yet';

  @override
  String get transactionsEmptyBody => 'Complete deliveries to earn.';

  @override
  String get statusFailed => 'Failed';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get handoverRequestedSnack =>
      'Requested. Waiting for Admin to confirm the cash arrived.';

  @override
  String get cashInHandLoadError => 'Could not load your cash in hand.';

  @override
  String get youOweBrum => 'You owe BRUM';

  @override
  String get cashOverLimitHeld =>
      'Over the limit. No new rides or deliveries until Admin confirms your handover.';

  @override
  String cashInHandAmount(String amount) {
    return 'Cash in hand $amount.';
  }

  @override
  String cashInHandAmountWithLimit(String amount) {
    return 'Cash in hand $amount. New jobs pause once you go over a limit.';
  }

  @override
  String handoverCashButtonAmount(String amount) {
    return 'Handover Cash · $amount';
  }

  @override
  String get handoverCashButton => 'Handover Cash';

  @override
  String get foodDeliveriesLabel => 'Food deliveries';

  @override
  String get ridesLabel => 'Rides';

  @override
  String creditBadge(String amount) {
    return '+$amount credit';
  }

  @override
  String creditFromOverDeposit(String amount) {
    return 'You have $amount credit from an earlier over-deposit — it\'ll count against what you owe next.';
  }

  @override
  String waitingAdminConfirmAmount(String amount) {
    return 'Waiting for Admin to confirm $amount.';
  }

  @override
  String get handoverAmountHeading => 'Amount you\'re bringing';

  @override
  String handoverLowerHintMin(String amount) {
    return 'Lower this if you can\'t hand over the full amount right now — the rest stays outstanding for next time. Must be at least $amount to cover your oldest job.';
  }

  @override
  String get handoverLowerHint =>
      'Lower this if you can\'t hand over the full amount right now — the rest stays outstanding for next time.';

  @override
  String handoverMinError(String amount) {
    return 'Enter at least $amount to cover your oldest job';
  }

  @override
  String handoverOverpayNote(String amount) {
    return 'Bringing more than you owe (e.g. rounding up for a bank deposit machine that only takes round hundreds)? The extra $amount is credited toward what you owe next time.';
  }

  @override
  String get depositToBrum => 'Or deposit it to BRUM';

  @override
  String get referencePhotoOptional => 'Reference photo (optional)';

  @override
  String get referencePhotoHint => 'e.g. bank deposit slip';

  @override
  String get handoverOutstandingNote =>
      'This stays outstanding until Admin confirms they received it.';

  @override
  String get requestConfirmButton => 'Request confirm';

  @override
  String get handoverDialogTitle => 'Hand over cash?';

  @override
  String get handoverDialogSubtitle => 'Tells Admin you\'re bringing this in';

  @override
  String get youKeepLabel => 'You keep';

  @override
  String get jobsPausedHandoverTitle => 'Jobs paused · Handover needed';

  @override
  String handToAdminAmount(String amount) {
    return 'Hand $amount to admin to resume rides.';
  }

  @override
  String get handToAdminGeneric =>
      'Hand collected cash to admin to resume rides.';

  @override
  String get jobsPausedPaymentTitle => 'Jobs paused · Payment not confirmed';

  @override
  String get tapToConfirmLastRidePayment =>
      'Tap to confirm the payment of your last ride.';

  @override
  String get last7Days => 'Last 7 days';

  @override
  String chartTooltip(String day, String amount, String trips) {
    return '$day\n$amount\n$trips trips';
  }

  @override
  String get todayLabel => 'Today';

  @override
  String get thisWeekLabel => 'This week';

  @override
  String get avgPerTripShort => 'Avg / trip';

  @override
  String get wowGrowth => 'WoW growth';

  @override
  String get vsLastWeek => 'vs last week';

  @override
  String get lifetimeEarned => 'Lifetime earned';

  @override
  String get pendingPayout => 'Pending payout';

  @override
  String get withdrawButton => 'Withdraw';

  @override
  String get ledgerButton => 'Ledger';

  @override
  String get withdrawalSubmitted => 'Withdrawal request submitted.';

  @override
  String get requestWithdrawalTitle => 'Request withdrawal';

  @override
  String withdrawAvailableMin(String available, String min) {
    return 'Available: $available · Min $min';
  }

  @override
  String get mobileLabel => 'Mobile';

  @override
  String withdrawMinError(String amount) {
    return 'Minimum $amount';
  }

  @override
  String get exceedsBalanceError => 'Exceeds available balance';

  @override
  String get mobileNumberLabel => 'Mobile number';

  @override
  String get enterPayoutDetailsError => 'Enter payout details';

  @override
  String get submitRequestButton => 'Submit request';

  @override
  String get qrReferenceOrPhotoError =>
      'Type the reference number or take a photo of the payment.';

  @override
  String get qrReferenceTooShort => 'That reference number is too short.';

  @override
  String get customerPays => 'Customer pays';

  @override
  String get qrLoadError => 'Could not load the QR. Check your connection.';

  @override
  String get afterCustomerPays => 'After the customer pays';

  @override
  String get qrReferenceInstructions =>
      'Type the reference number from the customer\'s bank app, or take a photo of it.';

  @override
  String get referenceNumberLabel => 'Reference number';

  @override
  String get paymentPhotoLabel => 'Payment photo';

  @override
  String get paymentPhotoHint => 'The customer\'s payment screen or slip';

  @override
  String get sendForChecking => 'Send for checking';

  @override
  String get qrCheckingNote =>
      'BRUM checks the bank account, then adds your share to your wallet. You can take other rides meanwhile.';

  @override
  String get qrNotSetUp =>
      'BRUM has no QR set up yet. Collect cash for this ride.';

  @override
  String get qrLoadErrorShort =>
      'Could not load the QR.\nCheck your connection.';

  @override
  String get bankDetailsLoadError =>
      'Could not load the bank details. Check your connection.';

  @override
  String get bankDetailsUnavailable =>
      'Bank details are not available yet. Contact BRUM.';

  @override
  String get accountNumberCopied => 'Account number copied.';

  @override
  String get accountNameLabel => 'Account name';

  @override
  String get copyButton => 'Copy';

  @override
  String get branchLabel => 'Branch';

  @override
  String get phaseToStore => 'To store';

  @override
  String get phaseAtStore => 'At store';

  @override
  String get phaseDelivering => 'Delivering';

  @override
  String get phaseAtCustomer => 'At customer';

  @override
  String get couldNotOpenMaps => 'Could not open Google Maps';

  @override
  String get shopPhoneUnavailable => 'Shop phone not available';

  @override
  String get couldNotOpenDialer => 'Could not open phone dialer';

  @override
  String get productsLabel => 'Products';

  @override
  String get deliveryLabel => 'Delivery';

  @override
  String get serviceChargeLabel => 'Service charge';

  @override
  String get collectFromCustomer => 'Collect from customer';

  @override
  String tripKmDeliveryFee(String km, String fee) {
    return 'Trip $km km · Delivery $fee';
  }

  @override
  String collectProductsPlusDelivery(String amount) {
    return 'Products $amount + delivery';
  }

  @override
  String collectProductsPlusDeliveryService(String amount) {
    return 'Products $amount + delivery + service charge';
  }

  @override
  String get productsPaidDeliveryOnly =>
      'Products already paid — delivery only';

  @override
  String get productsPaidDeliveryService =>
      'Products already paid — delivery + service charge';

  @override
  String includesServiceCharge(String amount) {
    return 'Includes service charge $amount';
  }

  @override
  String get askCustomerSmsCode =>
      'Ask the customer for their 4-digit code from SMS';

  @override
  String get confirmDelivered => 'Confirm delivered';

  @override
  String get customerLabel => 'Customer';

  @override
  String get backButton => 'Back';

  @override
  String get refreshOrderStatus => 'Refresh order status';

  @override
  String get notAtDropoffYet => 'You do not appear to be at the drop-off yet.';

  @override
  String get cashConfirmedHandOver =>
      'Cash confirmed. Hand over the order to finish.';

  @override
  String get confirmCashFirst =>
      'Confirm the cash first, then mark the order delivered.';

  @override
  String get confirmHandedToCustomer =>
      'Confirm you have handed the order to the customer.';

  @override
  String get markDeliveredTitle => 'Mark delivered?';

  @override
  String get paidOnlineNoCash => 'Paid online — no cash to collect';

  @override
  String get collectCashThenHandOver => 'Collect the cash, then hand over';

  @override
  String get collectFromCustomerCaps => 'COLLECT FROM CUSTOMER';

  @override
  String get alreadyPaidDoNotCollect =>
      'Already paid online. Do not collect any cash.';

  @override
  String get nothingToCollect => 'Nothing to collect for this order.';

  @override
  String get paymentReceived => 'Payment received';

  @override
  String confirmAmountReceived(String amount) {
    return 'Confirm $amount received';
  }

  @override
  String get youMarker => 'You';

  @override
  String stopNumber(String n) {
    return 'Stop $n';
  }

  @override
  String get phaseToCustomer => 'To customer';

  @override
  String get callShopTooltip => 'Call shop';

  @override
  String get navigateToStoreTooltip => 'Navigate to store';

  @override
  String get openMapsTooltip => 'Open Maps';

  @override
  String tripKmFee(String km, String fee) {
    return 'Trip $km km · Fee $fee';
  }

  @override
  String get deliveryFeeProductsPaid => 'Delivery fee · products paid';

  @override
  String deliveryAmount(String amount) {
    return 'Delivery $amount';
  }

  @override
  String collectAmount(String amount) {
    return 'Collect $amount';
  }

  @override
  String get paidOnlineNothingToCollect => 'Paid online — nothing to collect';

  @override
  String get stepStore => '1 · STORE';

  @override
  String get stepCustomer => '2 · CUSTOMER';

  @override
  String get pickedUpButton => 'Picked up';

  @override
  String get deliveredButton => 'Delivered';
}
