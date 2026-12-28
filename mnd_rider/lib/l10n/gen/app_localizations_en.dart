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

  @override
  String get stopGeneric => 'Stop';

  @override
  String get phaseToPickup => 'To pickup';

  @override
  String get phaseAtPickup => 'At pickup';

  @override
  String get phaseToStop1 => 'To stop 1';

  @override
  String get phaseAtStop1 => 'At stop 1';

  @override
  String get phaseToStop2 => 'To stop 2';

  @override
  String get phaseAtStop2 => 'At stop 2';

  @override
  String get phaseOnTrip => 'On trip';

  @override
  String get phaseAtDropoff => 'At dropoff';

  @override
  String get enterStartPinTitle => 'Enter Start PIN';

  @override
  String get enterStartPinMessage =>
      'Ask the customer for the 4-digit Start PIN shown in their BRUM app.';

  @override
  String get startTripButton => 'Start trip';

  @override
  String get locationUnavailableRetry =>
      'Could not get your current location. Try again.';

  @override
  String get couldNotCompleteTrip => 'Could not complete trip.';

  @override
  String get enterDropoffPinTitle => 'Enter drop-off PIN';

  @override
  String get enterDropoffPinMessage =>
      'You\'re away from the pinned drop-off. Ask the passenger for the PIN shown on their ride screen to complete this ride.';

  @override
  String get completeRideButton => 'Complete ride';

  @override
  String get qrSentChecking => 'Sent. BRUM is checking the payment.';

  @override
  String get cancelRideTitle => 'Cancel this ride?';

  @override
  String get cancelRideMessage =>
      'The passenger will be notified and the trip will end.';

  @override
  String get cancelRideButton => 'Cancel ride';

  @override
  String get keepButton => 'Keep';

  @override
  String get rideWasCancelled => 'This ride was cancelled';

  @override
  String get passengerCancelledRide =>
      'The passenger cancelled this ride. Nothing more to do here.';

  @override
  String get backToRides => 'Back to rides';

  @override
  String get rideDetailsTitle => 'Ride details';

  @override
  String waitingAtStopN(String n) {
    return 'Waiting at stop $n';
  }

  @override
  String get midRideWait => 'Mid-ride wait';

  @override
  String get phaseToDropoff => 'To dropoff';

  @override
  String continueFromStopN(String n) {
    return 'Continue from stop $n';
  }

  @override
  String get resumeTrip => 'Resume trip';

  @override
  String get arrivedButton => 'Arrived';

  @override
  String get arrivedAtStop1 => 'Arrived at stop 1';

  @override
  String get arrivedAtStop2 => 'Arrived at stop 2';

  @override
  String get completeButton => 'Complete';

  @override
  String get pickupTitle => 'Pickup';

  @override
  String get dropoffTitle => 'Dropoff';

  @override
  String get callPassenger => 'Call passenger';

  @override
  String get onlinePaymentAfterRide =>
      'Online payment — collected after the ride, no cash now';

  @override
  String passengerPaysQrAtEnd(String amount) {
    return 'Passenger pays $amount by QR at the end';
  }

  @override
  String collectCashFromPassenger(String amount) {
    return 'Collect $amount cash from passenger';
  }

  @override
  String get waitPauseTrip => 'Wait / Pause trip';

  @override
  String get waitingAtStop => 'Waiting at stop';

  @override
  String get waitingTimerActive => 'Waiting timer active';

  @override
  String get midRideWaitingRecorded => 'Mid-ride waiting recorded';

  @override
  String get tooManyWrongPins => 'Too many wrong PINs. Try again in 2 minutes.';

  @override
  String get wrongPin =>
      'Wrong PIN. Ask the passenger to check their BRUM app.';

  @override
  String get enterStartPinPrompt => 'Enter the 4-digit Start PIN';

  @override
  String get startPinHelp =>
      'Ask the passenger for the PIN in their BRUM app. The trip starts when it matches.';

  @override
  String get rideStatusSearching => 'Looking for rider';

  @override
  String get rideStatusHeadToPickup => 'Head to pickup';

  @override
  String get rideStatusArrived => 'Arrived at pickup';

  @override
  String get rideStatusInProgress => 'Trip in progress';

  @override
  String get passengerRidesTitle => 'Passenger rides';

  @override
  String get qrPaymentRejected => 'QR payment rejected';

  @override
  String get confirmPaymentStatus => 'Confirm payment';

  @override
  String get qrPaymentBeingChecked => 'QR payment being checked';

  @override
  String get notPaidReported => 'Not paid · reported';

  @override
  String get noPassengerRides =>
      'No passenger rides for your vehicle right now.';

  @override
  String get busyOnAnotherJob => 'Busy on another job';

  @override
  String get acceptRide => 'Accept Ride';

  @override
  String get rideAccepted => 'Ride accepted.';

  @override
  String vehicleDistanceChip(String vehicle, String km) {
    return '$vehicle · $km km';
  }

  @override
  String get collectCash => 'Collect cash';

  @override
  String get estFareCaps => 'EST. FARE';

  @override
  String get cashInHandTitle => 'Did you get cash in hand?';

  @override
  String get cashInHandMessage =>
      'If the customer paid by QR, do not press this. The QR payment will be cancelled and this money will count as cash you hold for BRUM.';

  @override
  String get yesIHaveCash => 'Yes, I have the cash';

  @override
  String get goBackButton => 'Go back';

  @override
  String get customerDidntPayTitle => 'Customer didn\'t pay?';

  @override
  String get customerDidntPayMessage =>
      'BRUM will be told and you can take new jobs. Nothing is added to your wallet unless the customer pays later.';

  @override
  String get reportButton => 'Report';

  @override
  String get rideCompletedTitle => 'Ride completed';

  @override
  String includesLongerDropoff(String amount) {
    return 'Includes $amount for the longer drop-off';
  }

  @override
  String includesWaiting(String amount, int mins) {
    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: '$mins mins',
      one: '1 min',
    );
    return 'Includes $amount for $_temp0 waiting';
  }

  @override
  String kmValue(String km) {
    return '$km km';
  }

  @override
  String get doneButton => 'Done';

  @override
  String amountQrConfirmed(String amount) {
    return '$amount QR payment confirmed';
  }

  @override
  String amountCashConfirmed(String amount) {
    return '$amount cash payment confirmed';
  }

  @override
  String amountPaidOnline(String amount) {
    return '$amount paid online';
  }

  @override
  String get qrCheckingWait =>
      'BRUM is checking the QR payment. This screen changes by itself when it is confirmed, and then you can take new jobs.';

  @override
  String get cashReceived => 'Cash received';

  @override
  String get paymentRefunded => 'This payment was refunded.';

  @override
  String get reportedUnpaid =>
      'You reported that the customer didn\'t pay. BRUM will follow up.';

  @override
  String qrRejectedWithReason(String reason) {
    return 'QR payment rejected: $reason';
  }

  @override
  String get paymentNotConfirmedYet => 'Payment not confirmed yet.';

  @override
  String get customerPaysOnlineNow =>
      'Customer pays online now. No cash to collect.';

  @override
  String get customerDidntPay => 'Customer didn\'t pay';

  @override
  String planActivatedWithWallet(String plan) {
    return '$plan activated with wallet balance!';
  }

  @override
  String get bankSlipSubmitted =>
      'Bank slip submitted! Admin will verify and activate your subscription.';

  @override
  String get payherePending =>
      'Payment still pending in PayHere. Complete the payment in the browser.';

  @override
  String get subscriptionActivated => 'Subscription Activated!';

  @override
  String subscriptionActiveBody(String plan, String remaining) {
    return 'Your $plan is now active ($remaining). You can go online and accept unlimited rides and deliveries with 0% commission cuts!';
  }

  @override
  String get goOnlineStartRiding => 'Go Online & Start Riding';

  @override
  String get returnToDashboard => 'Return to Dashboard';

  @override
  String get riderSubscriptionsTitle => 'Rider Subscriptions';

  @override
  String get retryButton => 'Retry';

  @override
  String get noPlansAvailable => 'No plans available at the moment.';

  @override
  String get refreshStatusTooltip => 'Refresh Status';

  @override
  String getPlanForPrice(String plan, String price) {
    return 'Get $plan — $price';
  }

  @override
  String get payhereCheckoutNote =>
      'Encrypted PayHere Checkout · 0% Platform Commission';

  @override
  String get paymentInProgress => 'Payment in Progress';

  @override
  String get cancelWaitTooltip => 'Cancel wait';

  @override
  String get completePayherePayment =>
      'Complete your payment in PayHere. Once finished, your subscription will activate automatically.';

  @override
  String get checkStatusButton => 'Check Status';

  @override
  String get bankTransferUnderReview => 'Bank Transfer Under Review';

  @override
  String depositSlipAwaiting(String plan, String amount) {
    return 'Your deposit slip for $plan ($amount) is awaiting Admin approval.';
  }

  @override
  String get subscriptionWord => 'Subscription';

  @override
  String get zeroCommissionCaps => '0% COMMISSION';

  @override
  String get keepEveryFare => 'Keep 100% of every fare';

  @override
  String get zeroPlatformCuts => 'Zero platform cuts on rides and deliveries.';

  @override
  String get zeroCut => '0% Cut';

  @override
  String get unlimitedJobs => 'Unlimited Jobs';

  @override
  String get instantPerk => 'Instant';

  @override
  String get selectAPlan => 'Select a Plan';

  @override
  String get allPlansZeroCut => 'All plans include 0% cut';

  @override
  String trialActiveNote(String remaining) {
    return 'Your 3-Day Free Trial is currently active ($remaining). You can choose a new plan once your trial ends.';
  }

  @override
  String planActiveNote(String plan, String remaining) {
    return 'Your $plan is currently active ($remaining). You can choose a new plan once it expires.';
  }

  @override
  String get freeTrial3Day => '3-Day Free Trial';

  @override
  String get unlimitedRidesZeroCommission => 'Unlimited rides & 0% commission';

  @override
  String get expiringSoon => 'Expiring Soon';

  @override
  String get activeBadge => 'Active';

  @override
  String get countdownDays => 'DAYS';

  @override
  String get countdownHours => 'HOURS';

  @override
  String get countdownMins => 'MINS';

  @override
  String get countdownSecs => 'SECS';

  @override
  String validUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get extendButton => 'Extend';

  @override
  String get subscriptionExpired => 'Subscription Expired';

  @override
  String get noActiveSubscription => 'No Active Subscription';

  @override
  String get payPerRideNote => 'You are on pay per ride. A plan is optional.';

  @override
  String get expiredBadge => 'Expired';

  @override
  String get inactiveBadge => 'Inactive';

  @override
  String get planOptionalExplainer =>
      'You can go online without a plan and pay BRUM a fee per job. With a 1, 7, 14 or 30-day plan you pay no fee per job.';

  @override
  String get chooseSubscriptionPlan => 'Choose a Subscription Plan';

  @override
  String get attachDepositSlip => 'Please attach your bank deposit slip photo.';

  @override
  String get mustBeSignedIn => 'You must be signed in.';

  @override
  String get bankTransferTitle => 'Bank Transfer';

  @override
  String get bankTransferInstructions =>
      'Deposit or transfer the exact amount to our bank account below, then upload the receipt slip.';

  @override
  String get brumOfficialAccount => 'BRUM Official Account';

  @override
  String get totalPayable => 'Total Payable';

  @override
  String get depositReferenceLabel => 'Deposit Reference / Note (Optional)';

  @override
  String get depositReferenceHint => 'e.g. Your phone number or deposit ref';

  @override
  String get uploadDepositSlip => 'Upload Deposit Slip / Receipt *';

  @override
  String get depositReceiptSlip => 'Deposit Receipt Slip';

  @override
  String get depositReceiptHint => 'Photo of bank slip or CDM transfer receipt';

  @override
  String get adminWillVerifySlip =>
      'Admin will verify your slip and activate your subscription shortly.';

  @override
  String get submitSlip => 'Submit Slip';

  @override
  String get feePlanActive => 'Plan active · no BRUM fee';

  @override
  String feeRateOfDelivery(String rate) {
    return 'BRUM fee: $rate of the delivery fee';
  }

  @override
  String feeRateOfFare(String rate) {
    return 'BRUM fee: $rate of the fare';
  }

  @override
  String feeRate(String rate) {
    return 'BRUM fee: $rate';
  }

  @override
  String feeYouKeep(String amount) {
    return 'you keep $amount';
  }

  @override
  String feeHandOver(String fee, String rate, String keep) {
    return 'Hand over $fee$rate to BRUM · $keep';
  }

  @override
  String feeCharged(String fee, String rate, String keep) {
    return 'BRUM fee $fee$rate · $keep';
  }

  @override
  String get duration24h => '24 Hours • Unlimited jobs';

  @override
  String get duration1w => '1 Week • Unlimited jobs';

  @override
  String get duration2w => '2 Weeks • Unlimited jobs';

  @override
  String get duration1m => '1 Month • Unlimited jobs';

  @override
  String durationDays(String days) {
    return '$days Days • Unlimited jobs';
  }

  @override
  String savePercent(String pct) {
    return 'SAVE $pct%';
  }

  @override
  String get bestValueBadge => 'BEST VALUE';

  @override
  String get popularBadge => 'POPULAR';

  @override
  String get activeCaps => 'ACTIVE';

  @override
  String perDayPrice(String amount) {
    return '$amount/day';
  }

  @override
  String get pass24h => '24h pass';

  @override
  String get choosePayment => 'Choose Payment';

  @override
  String get selectHowToPay =>
      'Select how you would like to pay for your subscription.';

  @override
  String get walletBalance => 'Wallet Balance';

  @override
  String walletAvailableInstant(String amount) {
    return 'Available: $amount · Instant 1-tap';
  }

  @override
  String walletInsufficient(String amount) {
    return 'Insufficient balance ($amount)';
  }

  @override
  String get instantTag => 'INSTANT';

  @override
  String get cardPaymentOnline => 'Card Payment (Online)';

  @override
  String get cardPaymentSubtitle =>
      'Visa, Mastercard, Genie, eZ Cash · Instant';

  @override
  String get bankTransferCdm => 'Bank Transfer / CDM';

  @override
  String get bankTransferSubtitle =>
      'Deposit to bank & upload slip · Admin verified';

  @override
  String get slipUploadTag => 'SLIP UPLOAD';

  @override
  String get statusReadyForPickup => 'Ready for pickup';

  @override
  String get statusOnTheWay => 'On the way';

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get statusAssigned => 'Assigned';

  @override
  String get jobsTitle => 'Jobs';

  @override
  String get tripHistoryTooltip => 'Delivery history';

  @override
  String get approvalPending => 'Approval pending';

  @override
  String get adminMustApprove =>
      'An admin must approve your profile before you can take jobs.';

  @override
  String get openDeliveries => 'Open deliveries';

  @override
  String get liveLabel => 'Live';

  @override
  String get offlineLabel => 'Offline';

  @override
  String get onlineLabel => 'Online';

  @override
  String get myDeliveries => 'My deliveries';

  @override
  String get viewAllButton => 'View all';

  @override
  String get couldNotLoadDeliveries =>
      'Could not load deliveries. Pull to refresh.';

  @override
  String get filterAllJobs => 'All Jobs';

  @override
  String get filterDeliveries => 'Deliveries';

  @override
  String get filterPassengerRides => 'Passenger Rides';

  @override
  String get youAreOffline => 'You\'re currently offline';

  @override
  String get goOnlineForOffers =>
      'Go online from Home to receive live delivery offers.';

  @override
  String get homeArrowButton => 'Home →';

  @override
  String get activeDeliveryCaps => 'ACTIVE DELIVERY';

  @override
  String get assignedAfterApproval =>
      'Assigned deliveries will show here after approval.';

  @override
  String get acceptedJobsAppearHere =>
      'Accepted jobs will appear here while you deliver.';

  @override
  String get goOnlineToClaim =>
      'Go online from Home to claim and deliver orders.';

  @override
  String get couldNotLoadJobs => 'Couldn\'t load jobs';

  @override
  String get noOpenJobsNearby => 'No open jobs nearby';

  @override
  String get stayOnlineForOffers =>
      'Stay online — new delivery offers will show up here.';

  @override
  String get finishCurrentDeliveryFirst => 'Finish current delivery first';

  @override
  String get claimJobButton => 'Claim Job';

  @override
  String get payoutCaps => 'PAYOUT';

  @override
  String get pickupCaps => 'PICKUP';

  @override
  String get dropoffCaps => 'DROPOFF';

  @override
  String get orderDetailsTitle => 'Order details';

  @override
  String get orderNotFound => 'Order not found';

  @override
  String get emergencyOrderNote =>
      'Emergency order — customer requested a rush delivery';

  @override
  String scheduledForWhen(String when) {
    return 'Scheduled for $when';
  }

  @override
  String get subtotalLabel => 'Subtotal';

  @override
  String get discountLabel => 'Discount';

  @override
  String get codToCollect => 'COD to collect';

  @override
  String get phoneLabel => 'Phone';

  @override
  String get noteLabel => 'Note';

  @override
  String get itemsLabel => 'Items';

  @override
  String get callShopButton => 'Call shop';

  @override
  String get callCustomerButton => 'Call customer';

  @override
  String get continueTripButton => 'Continue trip';

  @override
  String get emergencyBadge => 'Emergency';

  @override
  String scheduledBadge(String when) {
    return 'Scheduled $when';
  }

  @override
  String get tripHistoryTitle => 'Trip history';

  @override
  String get noRidesYet => 'No rides yet';

  @override
  String get noDeliveriesYet => 'No deliveries yet';

  @override
  String get noDeliveriesOrRidesYet => 'No deliveries or rides yet';

  @override
  String get completedTripsShowHere =>
      'Completed trips and rides will show up here.';

  @override
  String get filterAll => 'All';

  @override
  String get loadMoreButton => 'Load more';

  @override
  String get rideCompleted => 'Ride · Completed';

  @override
  String get deliveryCompleted => 'Delivery · Completed';

  @override
  String get rideCancelled => 'Ride · Cancelled';

  @override
  String get deliveryCancelled => 'Delivery · Cancelled';

  @override
  String get recenterMapLabel => 'Recenter map on your location';

  @override
  String get driverProfileStatusLabel => 'Driver profile and status';

  @override
  String get todayCaps => 'TODAY';

  @override
  String openJobsNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open jobs nearby',
      one: '1 open job nearby',
    );
    return '$_temp0';
  }

  @override
  String get searchingForOffers => 'Searching for offers';

  @override
  String get youAreOfflineShort => 'You\'re offline';

  @override
  String get kpiDone => 'Done';

  @override
  String get kpiOpen => 'Open';

  @override
  String trialRemaining(String remaining) {
    return 'Trial · $remaining';
  }

  @override
  String get payPerRide => 'Pay per ride';

  @override
  String get plansArrow => 'Plans →';

  @override
  String get onlineAcceptingOffers => 'ONLINE · Accepting offers';

  @override
  String get goOfflineButton => 'Go Offline';

  @override
  String get goOnlineCaps => 'GO ONLINE';

  @override
  String get driverFallbackName => 'Driver';

  @override
  String get actionNeededCaps => 'ACTION NEEDED';

  @override
  String get verificationInProgressCaps => 'VERIFICATION IN PROGRESS';

  @override
  String get applicationNotApproved => 'Application not approved';

  @override
  String get waitingForAdminApproval => 'Waiting for admin approval';

  @override
  String get contactSupportIfMistake =>
      'Contact Brum support if you think this is a mistake.';

  @override
  String pendingApprovalHi(String name) {
    return 'Hi $name — you can go online as soon as our team verifies your documents.';
  }

  @override
  String get documentsExpiredRenew =>
      'Documents expired — renew now to keep taking jobs.';

  @override
  String get renewButton => 'Renew';

  @override
  String get navHome => 'Home';

  @override
  String get navEarnings => 'Earnings';

  @override
  String get navProfile => 'Profile';

  @override
  String get youAreOnlineShort => 'You\'re online';

  @override
  String get readyForDeliveryOffers => 'Ready for delivery offers';

  @override
  String get goOnlineToReceiveJobs => 'Go online to receive jobs';

  @override
  String get loadingEllipsis => 'Loading…';

  @override
  String get newVersionAvailable =>
      'A new version of Brum Driver is available. Please update to keep using the app.';

  @override
  String get updateRequiredTitle => 'Update Required';

  @override
  String get updateNowButton => 'Update Now';

  @override
  String get reportNotAvailable =>
      'Report not available. Generate a report first.';

  @override
  String get goToReports => 'Go to reports';

  @override
  String get profileNotAvailable =>
      'Profile not available. Open your profile first.';

  @override
  String get goToSettings => 'Go to settings';

  @override
  String get pageNotFound => 'This page could not be found.';

  @override
  String get loadingTrip => 'Loading trip…';

  @override
  String get rideNotFound => 'Ride not found';

  @override
  String get loadingRide => 'Loading ride…';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get noNotificationsYet => 'No notifications yet';

  @override
  String get updateFallbackTitle => 'Update';

  @override
  String get reportTitle => 'Report';

  @override
  String get couldNotLoadReport => 'Could not load this report.';

  @override
  String get nothingToExport => 'Nothing to export';

  @override
  String get previewExportPdf => 'Preview & export PDF';

  @override
  String get presetWeek => 'Week';

  @override
  String get presetMonth => 'Month';

  @override
  String get presetCustom => 'Custom';

  @override
  String get changeButton => 'Change';

  @override
  String get noActivityInPeriod => 'No activity in this period.';

  @override
  String get totalEarnings => 'Total earnings';

  @override
  String get totalJobs => 'Total jobs';

  @override
  String get cashCollected => 'Cash collected';

  @override
  String get owedToAdmin => 'Owed to admin';

  @override
  String get inThisReport => 'In this report';

  @override
  String get deliveriesCompleted => 'Deliveries completed';

  @override
  String get ridesCompleted => 'Rides completed';

  @override
  String get keptFromCash => 'Kept from cash';

  @override
  String get withdrawnLabel => 'Withdrawn';

  @override
  String get pendingWithdrawal => 'Pending withdrawal';

  @override
  String get walletTransactions => 'Wallet transactions';

  @override
  String get recentActivity => 'Recent activity';

  @override
  String moreInFullPdf(String count) {
    return '+ $count more in the full PDF';
  }

  @override
  String get reportPreviewTitle => 'Report preview';

  @override
  String get deleteAccountQuestion => 'Delete account?';

  @override
  String get deleteAccountConfirmBody =>
      'This permanently removes your Brum Driver sign-in and compliance photos. Earnings, cash-ledger, and payout records are kept for audit purposes. This cannot be undone.';

  @override
  String get deleteButton => 'Delete';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get whatHappensOnDelete => 'What happens when you delete your account';

  @override
  String get deleteBulletPhotos =>
      'Your sign-in and profile/compliance photos (license, insurance, vehicle, revenue license) are removed.';

  @override
  String get deleteBulletOffline =>
      'You immediately go offline and stop receiving jobs.';

  @override
  String get deleteBulletRecordsKept =>
      'Earnings, cash-ledger, and payout records are kept for audit and tax purposes, as required by law.';

  @override
  String get deleteBulletCannotUndo =>
      'This action cannot be undone from the app.';

  @override
  String get cashHandoverAwaitingBeforeDelete =>
      'A cash handover is awaiting admin confirmation. Wait for it to be confirmed before deleting your account.';

  @override
  String holdingCashBeforeDelete(String amount) {
    return 'You are holding $amount owed to admin. Hand it over before deleting your account.';
  }

  @override
  String get goToTransactions => 'Go to transactions';

  @override
  String get reasonOptional => 'Reason (optional)';

  @override
  String get tellUsWhyLeaving => 'Tell us why you\'re leaving…';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get editProfileTitle => 'Edit profile';

  @override
  String get saveButton => 'Save';

  @override
  String get profilePhotoLabel => 'Profile photo';

  @override
  String get tapToChangePhoto => 'Tap to change from gallery or camera';

  @override
  String get personalDetails => 'Personal details';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get mobileVerifiedLabel => 'Mobile (verified)';

  @override
  String get phoneChangeNeedsOtp =>
      'Phone can only change with a new OTP sign-in.';

  @override
  String get nicNumberLabel => 'NIC number';

  @override
  String get cityLabel => 'City';

  @override
  String get vehicleDetails => 'Vehicle details';

  @override
  String get vehicleNumberLabel => 'Vehicle number';

  @override
  String get savingEllipsis => 'Saving…';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get loadingProfile => 'Loading profile…';

  @override
  String get couldNotLoadProfile => 'Could not load profile. Please try again.';

  @override
  String get docsAllValid => 'All valid';

  @override
  String docsExpiredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents expired',
      one: '1 document expired',
    );
    return '$_temp0';
  }

  @override
  String docExpiresInDays(String doc, String days) {
    return '$doc expires in ${days}d';
  }

  @override
  String get driverHubTitle => 'Driver Hub';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get zeroCommission => '0% commission';

  @override
  String get getBadge => 'Get';

  @override
  String get documentsTitle => 'Documents';

  @override
  String get actionBadge => 'Action';

  @override
  String get validBadge => 'Valid';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get pdfEarningsExport => 'PDF earnings export';

  @override
  String get historyTitle => 'History';

  @override
  String get pastTripsOrders => 'Past trips & orders';

  @override
  String get logBadge => 'Log';

  @override
  String get accountSection => 'Account';

  @override
  String unreadAlerts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread alerts',
      one: '1 unread alert',
    );
    return '$_temp0';
  }

  @override
  String get inboxAndAlerts => 'Inbox and alerts';

  @override
  String get profileAndVehicle => 'Profile & vehicle';

  @override
  String get transactionsTitle => 'Transactions';

  @override
  String get payoutsAndLedger => 'Payouts and wallet ledger';

  @override
  String get helpSection => 'Help';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get reportProblemOrIdea => 'Report a problem or suggest an idea';

  @override
  String couldNotOpenFeedback(String contact) {
    return 'Could not open WhatsApp or email. Message $contact.';
  }

  @override
  String get preferencesSection => 'Preferences';

  @override
  String get ridePrefsAndAlerts => 'Ride preferences and alerts';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get onLabel => 'On';

  @override
  String get offLabel => 'Off';

  @override
  String get signOutQuestion => 'Sign out?';

  @override
  String get signOutBody => 'You will go offline and need to sign in again.';

  @override
  String get signOutButton => 'Sign out';

  @override
  String get signInRequired => 'Sign in required.';

  @override
  String get couldNotLoadDocuments => 'Could not load your documents.';

  @override
  String docRenewedAwaitingReview(String doc) {
    return '$doc renewed — awaiting admin review.';
  }

  @override
  String get noExpiryOnFile => 'No expiry date on file';

  @override
  String expiresOn(String date) {
    return 'Expires $date';
  }

  @override
  String get newPhotoLabel => 'New photo';

  @override
  String get uploadRenewedDocHint =>
      'Upload a clear photo of the renewed document';

  @override
  String get saveRenewal => 'Save renewal';

  @override
  String expiresInDays(String days) {
    return 'Expires in ${days}d';
  }

  @override
  String get newExpiryDate => 'New expiry date';

  @override
  String get drivingAndPass => 'Driving & Pass';

  @override
  String get acceptPassengerRides => 'Accept passenger rides';

  @override
  String get youWillSeeRideOffers => 'You\'ll see passenger ride offers';

  @override
  String get deliveryJobsOnly => 'Delivery jobs only';

  @override
  String get subscriptionPlans => 'Subscription plans';

  @override
  String get managePlanSubtitle => 'Manage your active plan or buy a new plan';

  @override
  String get peakAlerts => 'Peak alerts';

  @override
  String get peakAlertsOn => 'Busy-area nudges while you are offline';

  @override
  String get peakAlertsOff => 'No busy-area alerts';

  @override
  String get newDeliveryOffers => 'New delivery offers';

  @override
  String get deliveryUpdates => 'Delivery updates';

  @override
  String get earningsAlerts => 'Earnings alerts';

  @override
  String get promotionsAndTips => 'Promotions & tips';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get newRatingBadge => 'New';

  @override
  String get verifiedBadge => 'Verified';

  @override
  String get editButton => 'Edit';

  @override
  String get ratingCaps => 'RATING';

  @override
  String get accountCaps => 'ACCOUNT';

  @override
  String get rideAlertSound => 'Ride alert sound';

  @override
  String get previewButton => 'Preview';

  @override
  String get onboardingTitle1 => 'Deliver with Brum';

  @override
  String get onboardingBody1 =>
      'Accept nearby jobs, navigate pickups and dropoffs, and earn on every trip.';

  @override
  String get onboardingTitle2 => 'Track your earnings';

  @override
  String get onboardingBody2 =>
      'See daily, weekly, and monthly payouts in one clean dashboard.';

  @override
  String get onboardingTitle3 => 'Stay verified';

  @override
  String get onboardingBody3 =>
      'Upload your license and vehicle details once — then go online in seconds.';

  @override
  String get getStartedButton => 'Get started';

  @override
  String get nextButton => 'Next';

  @override
  String get enterFullCode => 'Enter the full 6-digit code';

  @override
  String get verificationExpiredRequestNew =>
      'Phone verification expired. Request a new OTP.';

  @override
  String get sessionMissing => 'Signed in, but session is missing. Try again.';

  @override
  String get verificationExpiredGoBack =>
      'Phone verification expired. Go back and try again.';

  @override
  String get couldNotResendOtp => 'Could not resend OTP. Try again.';

  @override
  String get otpResent => 'OTP code resent successfully.';

  @override
  String get backTooltip => 'Back';

  @override
  String get enterOtpTitle => 'Enter OTP';

  @override
  String get enterCodeToFinishRegistration =>
      'Enter the 6-digit code to finish registration';

  @override
  String get enterCodeSentTo => 'Enter the 6-digit code sent to';

  @override
  String get verifyAndSubmit => 'Verify & submit';

  @override
  String get verifyAndContinue => 'Verify & continue';

  @override
  String resendInSeconds(String seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get didntGetCode => 'Didn\'t get the code?';

  @override
  String get resendButton => 'Resend';

  @override
  String otpDigitLabel(String n, String total) {
    return 'OTP digit $n of $total';
  }

  @override
  String get numberNotRegistered =>
      'This number is not registered as a rider yet. Tap Register below.';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get enterPhoneForCode => 'Enter your phone number to get a code';

  @override
  String get createAccountWithRegister =>
      'Create an account with Register below.';

  @override
  String get stillNotRegistered => 'Still not registered? ';

  @override
  String get newRider => 'New rider? ';

  @override
  String get registerLink => 'Register';

  @override
  String get signInToStartEarning => 'Sign in to start earning';

  @override
  String get agreeToTermsError =>
      'Please agree to the Terms of Service and Privacy Policy.';

  @override
  String get couldNotSendCode =>
      'Could not send verification code. Please try again.';

  @override
  String codeSentTo(String phone) {
    return 'Verification code sent to $phone';
  }

  @override
  String get selectExpiryDate => 'Select expiry date';

  @override
  String get namePhoneNicCity => 'Name, phone, NIC and city';

  @override
  String get yourFullName => 'Your full name';

  @override
  String get phoneNumberLabel => 'Phone number';

  @override
  String get whatWorkQuestion => 'What work do you want to do?';

  @override
  String get selectBothHint =>
      'You can select both if you want to do everything.';

  @override
  String get clearPhotosHelp => 'Clear photos help approval go faster';

  @override
  String get clearFacePhoto => 'Clear face photo';

  @override
  String get licenseFront => 'Driving license (front)';

  @override
  String get frontOfLicense => 'Front of license';

  @override
  String get licenseBack => 'Driving license (back)';

  @override
  String get backOfLicense => 'Back of license';

  @override
  String get vehicleAndLicenses => 'Vehicle & licenses';

  @override
  String get vehicleInsuranceRevenue =>
      'Vehicle, insurance and revenue license';

  @override
  String get vehicleTypeLabel => 'Vehicle type';

  @override
  String get vehiclePhotos => 'Vehicle photos';

  @override
  String get uploadFourViews => 'Upload front, back, left and right views';

  @override
  String vehicleSidePhoto(String side) {
    return 'Vehicle — $side';
  }

  @override
  String get licenseExpiryDate => 'Driving license expiry date';

  @override
  String get insurancePhoto => 'Insurance photo';

  @override
  String get insuranceCertHint => 'Insurance certificate / card';

  @override
  String get insuranceExpiryDate => 'Insurance expiry date';

  @override
  String get revenueLicensePhoto => 'Revenue license photo';

  @override
  String get revenueLicenseDocHint => 'Revenue license document';

  @override
  String get revenueLicenseExpiryDate => 'Revenue license expiry date';

  @override
  String get iAgreeToThe => 'I agree to the ';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get andConnector => ' and ';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String stepOfTotal(String step, String total) {
    return 'Step $step of $total';
  }

  @override
  String get verifyPhoneAndRegister => 'Verify phone & register';

  @override
  String get alreadyRegistered => 'Already registered? ';

  @override
  String get signInLink => 'Sign in';

  @override
  String get couldNotFinishRegistration =>
      'Could not finish registration. Check your details and try again.';

  @override
  String get registrationSubmitted =>
      'Registration submitted. An admin must approve your account before you can drive.';

  @override
  String get submittingRegistration => 'Submitting registration';

  @override
  String get uploadingPhotosWait =>
      'Uploading your photos and creating your rider profile. Please wait…';

  @override
  String get splashTagline => 'Deliver nearby. Earn every trip.';

  @override
  String get gettingReady => 'Getting ready…';

  @override
  String get photoAccessNeeded => 'Photo access needed';

  @override
  String get photoPermissionBody =>
      'Brum Driver needs permission to read photos for registration. Open Settings, tap Permissions, then allow Photos (or Files and media).';

  @override
  String get cameraAccessNeeded => 'Camera access needed';

  @override
  String get cameraPermissionBody =>
      'Brum Driver needs camera access to capture registration documents. Open Settings, tap Permissions, then allow Camera.';

  @override
  String get openSettingsButton => 'Open Settings';

  @override
  String get photoAccessRequired =>
      'Photo access is required to upload documents.';

  @override
  String get cameraAccessRequired =>
      'Camera access is required to capture documents.';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get useYourCamera => 'Use your camera';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get pickExistingImage => 'Pick an existing image';

  @override
  String get photoSelected => 'Photo selected';

  @override
  String get tapToTakeOrChoose => 'Tap to take photo or choose from gallery';

  @override
  String get brumFeesLabel => 'BRUM fees';

  @override
  String get cashHoldCaps => 'CASH HOLD';

  @override
  String get nearLimitCaps => 'NEAR LIMIT';

  @override
  String get toAdminCaps => 'TO ADMIN';

  @override
  String get yourKeepCaps => 'YOUR KEEP';

  @override
  String get owedToAdminCaps => 'OWED TO ADMIN';

  @override
  String get availableBalanceCaps => 'AVAILABLE BALANCE';

  @override
  String get onlineJobsCaps => 'ONLINE JOBS';

  @override
  String qrNumber(String n) {
    return 'QR $n';
  }

  @override
  String get brumPaymentQrLabel => 'BRUM payment QR code';

  @override
  String docsExpiringSoon(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents expiring soon — renew to avoid interruption.',
      one: '1 document expiring soon — renew to avoid interruption.',
    );
    return '$_temp0';
  }

  @override
  String slideToConfirmLabel(String label) {
    return '$label, slide to confirm';
  }

  @override
  String todayEarningsSemantics(String amount) {
    return 'Today\'s earnings, $amount. Tap to view earnings details';
  }

  @override
  String get nearbyAreaFallback => 'a nearby area';

  @override
  String peakZoneBusy(String area) {
    return 'Lots of orders in $area right now';
  }

  @override
  String moreZones(String count) {
    return ' · +$count more';
  }

  @override
  String kmAwayMore(String km, String more) {
    return '$km km away$more';
  }

  @override
  String kmAwayMoreGoOnline(String km, String more) {
    return '$km km away$more · Go online';
  }

  @override
  String get pushTitleNewDelivery => 'New delivery request';

  @override
  String get pushTitleOrderCancelled => 'Order cancelled';

  @override
  String get pushTitleDeliveryCompleted => 'Delivery completed';

  @override
  String get pushTitleEarnings => 'Earnings update';

  @override
  String get pushTitleRideUpdate => 'Ride update';

  @override
  String get pushTitleDocExpiring => 'Document expiring soon';

  @override
  String get pushTitleDocExpired => 'Document expired';

  @override
  String get pushTitleWallet => 'Wallet update';

  @override
  String get pushTitlePeak => 'Busy area nearby';

  @override
  String get pushTitleNewRide => 'New ride request';

  @override
  String get pushBodyNewDelivery =>
      'A new job is available. Open the app to accept.';

  @override
  String pushBodyOrderCancelledId(String orderId) {
    return 'Order $orderId was cancelled.';
  }

  @override
  String get pushBodyOrderCancelled => 'An order was cancelled.';

  @override
  String get pushBodyDeliveryCompleted =>
      'Great job! Delivery marked complete.';

  @override
  String pushBodyEarned(String amount) {
    return 'You earned $amount.';
  }

  @override
  String get pushBodyEarningsCheck => 'Check your earnings in the app.';

  @override
  String get pushBodyRideUpdate => 'Open the app for ride details.';

  @override
  String get pushBodyDocExpiring =>
      'One of your documents is expiring soon. Renew it to keep taking jobs.';

  @override
  String get pushBodyDocExpired =>
      'A document has expired. Renew it now — you can\'t go online until it\'s updated.';

  @override
  String get pushBodyWallet => 'Open the app to see your wallet.';

  @override
  String get pushBodyPeak => 'Lots of orders near you. Go online!';

  @override
  String pushPickupLine(String place) {
    return 'Pickup: $place';
  }

  @override
  String get pushBodyNewRide =>
      'A passenger is waiting. Open the app to accept.';

  @override
  String get pushBodyUnknown => 'You have a new notification.';

  @override
  String get fgsTripTitle => 'Brum Driver — active delivery';

  @override
  String get fgsTripText => 'Sharing your location for live tracking';

  @override
  String get fgsIdleTitle => 'Brum Driver — online';

  @override
  String get fgsIdleText => 'Waiting for delivery offers nearby';

  @override
  String get authErrInvalidPhone => 'This phone number is not valid.';

  @override
  String get authErrInvalidOtp => 'Invalid or expired OTP. Try again.';

  @override
  String get authErrNotRegistered => 'Still not registered';

  @override
  String get authErrAlreadyRegistered =>
      'This number is already registered. Sign in instead.';

  @override
  String get authErrVerificationExpired =>
      'Phone verification expired. Request a new OTP.';

  @override
  String get authErrTooManyAttempts =>
      'Too many attempts. Please wait and try again.';

  @override
  String get authErrSmsSendFailed =>
      'Could not send verification SMS. Try again.';

  @override
  String get authErrAuthFailed => 'Authentication failed.';

  @override
  String get authErrUploadDenied =>
      'Could not upload photos. Try again or contact support.';

  @override
  String get authErrUploadCancelled =>
      'Photo upload was cancelled. Check your connection and try again.';

  @override
  String get authErrUploadTimeout =>
      'Upload timed out. Use Wi‑Fi and try again.';

  @override
  String get authErrUploadFailed =>
      'Could not upload photos. Please try again.';

  @override
  String get authErrPhoneMismatch =>
      'Verified phone does not match the number you entered.';

  @override
  String get authErrPhoneNotVerified =>
      'Verify your phone with OTP before registering.';

  @override
  String get authErrSessionMismatch =>
      'Another phone session is active. Sign out, then try again.';

  @override
  String get authErrVerificationTimeout =>
      'Phone verification timed out. Check your connection and try again.';

  @override
  String get authErrSignInFailed =>
      'Sign-in failed. Request a new OTP and try again.';

  @override
  String get authErrSignInUnavailable =>
      'Sign-in is temporarily unavailable. Try again later.';

  @override
  String get authErrProfileSaveDenied =>
      'Could not save your rider profile. Sign in again and retry.';

  @override
  String get authErrProfileSaveFailed =>
      'Could not save your rider profile. Please try again.';

  @override
  String get authErrOtpStartFailed =>
      'Could not start phone verification. Try again.';

  @override
  String get authErrOtpCompleteFailed =>
      'Could not complete phone sign-in. Try again.';

  @override
  String get authErrRegistrationDetailsLost =>
      'Your registration details were lost — this can happen if the app restarts while you are entering the OTP code. Please fill in your details and photos again.';

  @override
  String get valFullNameShort =>
      'Enter your full name (at least 2 characters).';

  @override
  String get valPhoneInvalidRegister =>
      'Enter a valid mobile number (e.g. 771234567 or 0771234567).';

  @override
  String get valPhoneInvalidLogin =>
      'Enter a valid mobile number (e.g. 771234567).';

  @override
  String get valOtpCodeInvalid => 'Enter the 6-digit code.';

  @override
  String get valNicInvalid => 'Enter a valid NIC (9 digits + V or 12 digits).';

  @override
  String get valVehicleTypeMissing => 'Select your vehicle type.';

  @override
  String get valVehicleNumberInvalid => 'Enter a valid vehicle number.';

  @override
  String get valCityMissing => 'Enter your city.';

  @override
  String get valServiceTypesMissing =>
      'Select at least one job type you want to receive.';

  @override
  String get valProfilePhotoMissing => 'Add a profile photo.';

  @override
  String get valLicenseFrontMissing =>
      'Add a photo of the front of your driving license.';

  @override
  String get valLicenseBackMissing =>
      'Add a photo of the back of your driving license.';

  @override
  String get valVehiclePhotoFront => 'Add a front photo.';

  @override
  String get valVehiclePhotoBack => 'Add a back photo.';

  @override
  String get valVehiclePhotoLeft => 'Add a left side photo.';

  @override
  String get valVehiclePhotoRight => 'Add a right side photo.';

  @override
  String get valLicenseExpiryMissing => 'Select license expiry date.';

  @override
  String get valLicenseExpired => 'License must not be expired.';

  @override
  String get valInsurancePhotoMissing => 'Add a photo of your insurance.';

  @override
  String get valInsuranceExpiryMissing => 'Select insurance expiry date.';

  @override
  String get valInsuranceExpired => 'Insurance must not be expired.';

  @override
  String get valRevenuePhotoMissing => 'Add a photo of your revenue license.';

  @override
  String get valRevenueExpiryMissing => 'Select revenue license expiry date.';

  @override
  String get valRevenueExpired => 'Revenue license must not be expired.';

  @override
  String get vehicleSideFront => 'Front';

  @override
  String get vehicleSideBack => 'Back';

  @override
  String get vehicleSideLeft => 'Left side';

  @override
  String get vehicleSideRight => 'Right side';

  @override
  String get vehicleSideFrontHint => 'Clear front view of your vehicle';

  @override
  String get vehicleSideBackHint => 'Clear rear view of your vehicle';

  @override
  String get vehicleSideLeftHint => 'Clear left-side view';

  @override
  String get vehicleSideRightHint => 'Clear right-side view';

  @override
  String get statCaptionDeliveries => 'deliveries';

  @override
  String get statCaptionEarnings => 'earnings';

  @override
  String orderItemsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get orderItemsFallback => 'Order';

  @override
  String get docKindDrivingLicense => 'Driving license';

  @override
  String get docKindInsurance => 'Insurance';

  @override
  String get docKindRevenueLicense => 'Revenue license';

  @override
  String get customerCardTitle => 'Passenger';

  @override
  String get customerCardFallbackName => 'Passenger';

  @override
  String get customerCardPickup => 'Pickup';

  @override
  String get customerCardDrop => 'Drop';
}
