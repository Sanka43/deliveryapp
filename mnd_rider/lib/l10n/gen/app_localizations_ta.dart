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

  @override
  String get cancelButton => 'ரத்துசெய்';

  @override
  String get tryAgainButton => 'மீண்டும் முயற்சிக்கவும்';

  @override
  String get statusPending => 'நிலுவையில்';

  @override
  String get statusPaid => 'செலுத்தப்பட்டது';

  @override
  String get bankLabel => 'வங்கி';

  @override
  String get accountNumberLabel => 'கணக்கு எண்';

  @override
  String get amountLkrLabel => 'தொகை (LKR)';

  @override
  String get enterAmountError => 'ஒரு தொகையை உள்ளிடவும்';

  @override
  String get shopMoney => 'கடை பணம்';

  @override
  String get earningsWalletLoadError =>
      'Wallet ஐ ஏற்ற முடியவில்லை. புதுப்பிக்க கீழே இழுக்கவும் அல்லது மீண்டும் முயற்சிக்கவும்.';

  @override
  String get earningsTitle => 'வருமானம்';

  @override
  String get earningsLedgerTooltip => 'பரிவர்த்தனைகள் & பேரேடு';

  @override
  String get earningsCreditMismatch =>
      'முடிந்த பயணங்கள் இங்கே காட்டப்படுகின்றன, ஆனால் wallet இல் இன்னும் வரவு வைக்கப்படவில்லை. இது சில நிமிடங்களுக்கு மேல் நீடித்தால், ஆர்டர் எண்ணுடன் support ஐத் தொடர்புகொள்ளவும்.';

  @override
  String get earningsPerformance => 'செயல்திறன்';

  @override
  String get earningsRecentTrips => 'சமீபத்திய பயணங்கள் & டெலிவரிகள்';

  @override
  String get earningsNoTripsInPeriod =>
      'இந்தக் காலத்தில் முடிந்த டெலிவரிகள் அல்லது சவாரிகள் இல்லை.';

  @override
  String get periodDaily => 'தினசரி';

  @override
  String get periodWeekly => 'வாராந்திர';

  @override
  String get periodMonthly => 'மாதாந்திர';

  @override
  String get zeroFeeBadge => '0% கட்டணம்';

  @override
  String get completedTripsLabel => 'முடிந்த பயணங்கள்';

  @override
  String get avgPerTripLabel => 'ஒரு பயணத்துக்கு சராசரி';

  @override
  String get withdrawalApproved => 'அங்கீகரிக்கப்பட்டது';

  @override
  String get withdrawalRejectedRefunded =>
      'நிராகரிக்கப்பட்டது — திருப்பி வரவு வைக்கப்பட்டது';

  @override
  String get withdrawalsLoadError =>
      'பணம் எடுப்பு கோரிக்கைகளை ஏற்ற முடியவில்லை.';

  @override
  String get payoutRequestsTitle => 'பணம் செலுத்தும் கோரிக்கைகள்';

  @override
  String get transactionHistoryTitle => 'பரிவர்த்தனை வரலாறு';

  @override
  String get transactionsLoadError => 'பரிவர்த்தனைகளை ஏற்ற முடியவில்லை.';

  @override
  String get transactionsEmptyTitle => 'இன்னும் பரிவர்த்தனைகள் இல்லை';

  @override
  String get transactionsEmptyBody => 'சம்பாதிக்க டெலிவரிகளை முடிக்கவும்.';

  @override
  String get statusFailed => 'தோல்வியடைந்தது';

  @override
  String get statusRejected => 'நிராகரிக்கப்பட்டது';

  @override
  String get statusCancelled => 'ரத்து செய்யப்பட்டது';

  @override
  String get statusCompleted => 'முடிந்தது';

  @override
  String get handoverRequestedSnack =>
      'கோரப்பட்டது. பணம் வந்ததை Admin உறுதிப்படுத்தும் வரை காத்திருக்கவும்.';

  @override
  String get cashInHandLoadError => 'உங்கள் கையிலுள்ள பணத்தை ஏற்ற முடியவில்லை.';

  @override
  String get youOweBrum => 'நீங்கள் BRUM க்குச் செலுத்த வேண்டியது';

  @override
  String get cashOverLimitHeld =>
      'வரம்பை மீறியது. Admin உங்கள் ஒப்படைப்பை உறுதிப்படுத்தும் வரை புதிய சவாரிகள் அல்லது டெலிவரிகள் இல்லை.';

  @override
  String cashInHandAmount(String amount) {
    return 'கையிலுள்ள பணம் $amount.';
  }

  @override
  String cashInHandAmountWithLimit(String amount) {
    return 'கையிலுள்ள பணம் $amount. வரம்பை மீறியதும் புதிய வேலைகள் நிறுத்தப்படும்.';
  }

  @override
  String handoverCashButtonAmount(String amount) {
    return 'பணத்தை ஒப்படை · $amount';
  }

  @override
  String get handoverCashButton => 'பணத்தை ஒப்படை';

  @override
  String get foodDeliveriesLabel => 'உணவு டெலிவரிகள்';

  @override
  String get ridesLabel => 'சவாரிகள்';

  @override
  String creditBadge(String amount) {
    return '+$amount வரவு';
  }

  @override
  String creditFromOverDeposit(String amount) {
    return 'முந்தைய கூடுதல் வைப்பிலிருந்து உங்களுக்கு $amount வரவு உள்ளது — அடுத்து செலுத்த வேண்டியதில் கழிக்கப்படும்.';
  }

  @override
  String waitingAdminConfirmAmount(String amount) {
    return '$amount ஐ Admin உறுதிப்படுத்தக் காத்திருக்கிறது.';
  }

  @override
  String get handoverAmountHeading => 'நீங்கள் கொண்டுவரும் தொகை';

  @override
  String handoverLowerHintMin(String amount) {
    return 'இப்போது முழுத் தொகையையும் ஒப்படைக்க முடியாவிட்டால் இதைக் குறைக்கவும் — மீதி அடுத்த முறைக்கு நிலுவையில் இருக்கும். உங்கள் பழைய வேலையை ஈடுசெய்ய குறைந்தது $amount இருக்க வேண்டும்.';
  }

  @override
  String get handoverLowerHint =>
      'இப்போது முழுத் தொகையையும் ஒப்படைக்க முடியாவிட்டால் இதைக் குறைக்கவும் — மீதி அடுத்த முறைக்கு நிலுவையில் இருக்கும்.';

  @override
  String handoverMinError(String amount) {
    return 'உங்கள் பழைய வேலையை ஈடுசெய்ய குறைந்தது $amount உள்ளிடவும்';
  }

  @override
  String handoverOverpayNote(String amount) {
    return 'செலுத்த வேண்டியதை விட அதிகம் கொண்டுவருகிறீர்களா (எ.கா. நூறுகளில் மட்டும் ஏற்கும் வங்கி வைப்பு இயந்திரத்துக்காக)? கூடுதல் $amount அடுத்த முறை செலுத்த வேண்டியதில் வரவு வைக்கப்படும்.';
  }

  @override
  String get depositToBrum => 'அல்லது BRUM க்கு வைப்பு செய்யவும்';

  @override
  String get referencePhotoOptional => 'குறிப்பு புகைப்படம் (விருப்பத்தேர்வு)';

  @override
  String get referencePhotoHint => 'எ.கா. வங்கி வைப்புச் சீட்டு';

  @override
  String get handoverOutstandingNote =>
      'Admin அதைப் பெற்றதை உறுதிப்படுத்தும் வரை இது நிலுவையில் இருக்கும்.';

  @override
  String get requestConfirmButton => 'உறுதிப்படுத்தக் கோரவும்';

  @override
  String get handoverDialogTitle => 'பணத்தை ஒப்படைக்கவா?';

  @override
  String get handoverDialogSubtitle =>
      'நீங்கள் இதைக் கொண்டுவருவதை Admin க்குத் தெரிவிக்கும்';

  @override
  String get youKeepLabel => 'நீங்கள் வைத்துக்கொள்வது';

  @override
  String get jobsPausedHandoverTitle =>
      'வேலைகள் நிறுத்தப்பட்டன · ஒப்படைப்பு தேவை';

  @override
  String handToAdminAmount(String amount) {
    return 'சவாரிகளைத் தொடர $amount ஐ admin இடம் ஒப்படைக்கவும்.';
  }

  @override
  String get handToAdminGeneric =>
      'சவாரிகளைத் தொடர வசூலித்த பணத்தை admin இடம் ஒப்படைக்கவும்.';

  @override
  String get jobsPausedPaymentTitle =>
      'வேலைகள் நிறுத்தப்பட்டன · கட்டணம் உறுதிப்படுத்தப்படவில்லை';

  @override
  String get tapToConfirmLastRidePayment =>
      'உங்கள் கடைசி சவாரியின் கட்டணத்தை உறுதிப்படுத்த தட்டவும்.';

  @override
  String get last7Days => 'கடந்த 7 நாட்கள்';

  @override
  String chartTooltip(String day, String amount, String trips) {
    return '$day\n$amount\n$trips பயணங்கள்';
  }

  @override
  String get todayLabel => 'இன்று';

  @override
  String get thisWeekLabel => 'இந்த வாரம்';

  @override
  String get avgPerTripShort => 'சராசரி / பயணம்';

  @override
  String get wowGrowth => 'வாரத்துக்கு வாரம் வளர்ச்சி';

  @override
  String get vsLastWeek => 'கடந்த வாரத்துடன் ஒப்பிட';

  @override
  String get lifetimeEarned => 'மொத்த வருமானம்';

  @override
  String get pendingPayout => 'நிலுவை பணம்';

  @override
  String get withdrawButton => 'பணம் எடு';

  @override
  String get ledgerButton => 'பேரேடு';

  @override
  String get withdrawalSubmitted =>
      'பணம் எடுப்பு கோரிக்கை சமர்ப்பிக்கப்பட்டது.';

  @override
  String get requestWithdrawalTitle => 'பணம் எடுப்பைக் கோரவும்';

  @override
  String withdrawAvailableMin(String available, String min) {
    return 'கிடைப்பது: $available · குறைந்தபட்சம் $min';
  }

  @override
  String get mobileLabel => 'மொபைல்';

  @override
  String withdrawMinError(String amount) {
    return 'குறைந்தபட்சம் $amount';
  }

  @override
  String get exceedsBalanceError => 'கிடைக்கும் இருப்பை மீறுகிறது';

  @override
  String get mobileNumberLabel => 'மொபைல் எண்';

  @override
  String get enterPayoutDetailsError => 'பணம் பெறும் விவரங்களை உள்ளிடவும்';

  @override
  String get submitRequestButton => 'கோரிக்கையைச் சமர்ப்பிக்கவும்';

  @override
  String get qrReferenceOrPhotoError =>
      'குறிப்பு எண்ணை உள்ளிடவும் அல்லது கட்டணத்தின் புகைப்படம் எடுக்கவும்.';

  @override
  String get qrReferenceTooShort => 'அந்தக் குறிப்பு எண் மிகக் குறுகியது.';

  @override
  String get customerPays => 'வாடிக்கையாளர் செலுத்துவது';

  @override
  String get qrLoadError =>
      'QR ஐ ஏற்ற முடியவில்லை. உங்கள் இணைப்பைச் சரிபார்க்கவும்.';

  @override
  String get afterCustomerPays => 'வாடிக்கையாளர் செலுத்திய பின்';

  @override
  String get qrReferenceInstructions =>
      'வாடிக்கையாளரின் வங்கி app இலிருந்து குறிப்பு எண்ணை உள்ளிடவும், அல்லது அதைப் புகைப்படம் எடுக்கவும்.';

  @override
  String get referenceNumberLabel => 'குறிப்பு எண்';

  @override
  String get paymentPhotoLabel => 'கட்டணப் புகைப்படம்';

  @override
  String get paymentPhotoHint => 'வாடிக்கையாளரின் கட்டணத் திரை அல்லது சீட்டு';

  @override
  String get sendForChecking => 'சரிபார்ப்புக்கு அனுப்பவும்';

  @override
  String get qrCheckingNote =>
      'BRUM வங்கிக் கணக்கைச் சரிபார்த்து, உங்கள் பங்கை wallet இல் சேர்க்கும். இதற்கிடையில் நீங்கள் மற்ற சவாரிகளை எடுக்கலாம்.';

  @override
  String get qrNotSetUp =>
      'BRUM இன்னும் QR அமைக்கவில்லை. இந்தச் சவாரிக்குப் பணமாக வசூலிக்கவும்.';

  @override
  String get qrLoadErrorShort =>
      'QR ஐ ஏற்ற முடியவில்லை.\nஇணைப்பைச் சரிபார்க்கவும்.';

  @override
  String get bankDetailsLoadError =>
      'வங்கி விவரங்களை ஏற்ற முடியவில்லை. உங்கள் இணைப்பைச் சரிபார்க்கவும்.';

  @override
  String get bankDetailsUnavailable =>
      'வங்கி விவரங்கள் இன்னும் கிடைக்கவில்லை. BRUM ஐத் தொடர்புகொள்ளவும்.';

  @override
  String get accountNumberCopied => 'கணக்கு எண் நகலெடுக்கப்பட்டது.';

  @override
  String get accountNameLabel => 'கணக்குப் பெயர்';

  @override
  String get copyButton => 'நகலெடு';

  @override
  String get branchLabel => 'கிளை';

  @override
  String get phaseToStore => 'கடைக்கு';

  @override
  String get phaseAtStore => 'கடையில்';

  @override
  String get phaseDelivering => 'டெலிவரி செய்கிறது';

  @override
  String get phaseAtCustomer => 'வாடிக்கையாளரிடம்';

  @override
  String get couldNotOpenMaps => 'Google Maps ஐத் திறக்க முடியவில்லை';

  @override
  String get shopPhoneUnavailable => 'கடையின் தொலைபேசி எண் இல்லை';

  @override
  String get couldNotOpenDialer => 'தொலைபேசி டயலரைத் திறக்க முடியவில்லை';

  @override
  String get productsLabel => 'பொருட்கள்';

  @override
  String get deliveryLabel => 'டெலிவரி';

  @override
  String get serviceChargeLabel => 'சேவைக் கட்டணம்';

  @override
  String get collectFromCustomer => 'வாடிக்கையாளரிடம் வசூலிக்கவும்';

  @override
  String tripKmDeliveryFee(String km, String fee) {
    return 'பயணம் $km கி.மீ. · டெலிவரி $fee';
  }

  @override
  String collectProductsPlusDelivery(String amount) {
    return 'பொருட்கள் $amount + டெலிவரி';
  }

  @override
  String collectProductsPlusDeliveryService(String amount) {
    return 'பொருட்கள் $amount + டெலிவரி + சேவைக் கட்டணம்';
  }

  @override
  String get productsPaidDeliveryOnly =>
      'பொருட்கள் ஏற்கனவே செலுத்தப்பட்டன — டெலிவரி மட்டும்';

  @override
  String get productsPaidDeliveryService =>
      'பொருட்கள் ஏற்கனவே செலுத்தப்பட்டன — டெலிவரி + சேவைக் கட்டணம்';

  @override
  String includesServiceCharge(String amount) {
    return 'சேவைக் கட்டணம் $amount உட்பட';
  }

  @override
  String get askCustomerSmsCode =>
      'SMS இல் வந்த 4 இலக்கக் குறியீட்டை வாடிக்கையாளரிடம் கேட்கவும்';

  @override
  String get confirmDelivered => 'டெலிவரியை உறுதிப்படுத்தவும்';

  @override
  String get customerLabel => 'வாடிக்கையாளர்';

  @override
  String get backButton => 'பின்செல்';

  @override
  String get refreshOrderStatus => 'ஆர்டர் நிலையைப் புதுப்பிக்கவும்';

  @override
  String get notAtDropoffYet =>
      'நீங்கள் இன்னும் ஒப்படைக்கும் இடத்தில் இருப்பதாகத் தெரியவில்லை.';

  @override
  String get cashConfirmedHandOver =>
      'பணம் உறுதிப்படுத்தப்பட்டது. முடிக்க ஆர்டரை ஒப்படைக்கவும்.';

  @override
  String get confirmCashFirst =>
      'முதலில் பணத்தை உறுதிப்படுத்தி, பின்னர் ஆர்டரை டெலிவரி செய்ததாகக் குறிக்கவும்.';

  @override
  String get confirmHandedToCustomer =>
      'ஆர்டரை வாடிக்கையாளரிடம் ஒப்படைத்ததை உறுதிப்படுத்தவும்.';

  @override
  String get markDeliveredTitle => 'டெலிவரி செய்ததாகக் குறிக்கவா?';

  @override
  String get paidOnlineNoCash =>
      'ஆன்லைனில் செலுத்தப்பட்டது — வசூலிக்க பணம் இல்லை';

  @override
  String get collectCashThenHandOver =>
      'பணத்தை வசூலித்து, பின்னர் ஒப்படைக்கவும்';

  @override
  String get collectFromCustomerCaps => 'வாடிக்கையாளரிடம் வசூலிக்கவும்';

  @override
  String get alreadyPaidDoNotCollect =>
      'ஏற்கனவே ஆன்லைனில் செலுத்தப்பட்டது. எந்தப் பணமும் வசூலிக்க வேண்டாம்.';

  @override
  String get nothingToCollect => 'இந்த ஆர்டருக்கு வசூலிக்க எதுவும் இல்லை.';

  @override
  String get paymentReceived => 'கட்டணம் பெறப்பட்டது';

  @override
  String confirmAmountReceived(String amount) {
    return '$amount பெற்றதை உறுதிப்படுத்தவும்';
  }

  @override
  String get youMarker => 'நீங்கள்';

  @override
  String stopNumber(String n) {
    return 'நிறுத்தம் $n';
  }

  @override
  String get phaseToCustomer => 'வாடிக்கையாளரிடம்';

  @override
  String get callShopTooltip => 'கடையை அழைக்கவும்';

  @override
  String get navigateToStoreTooltip => 'கடைக்கு வழிசெலுத்தவும்';

  @override
  String get openMapsTooltip => 'Maps ஐத் திறக்கவும்';

  @override
  String tripKmFee(String km, String fee) {
    return 'பயணம் $km கி.மீ. · கட்டணம் $fee';
  }

  @override
  String get deliveryFeeProductsPaid =>
      'டெலிவரி கட்டணம் · பொருட்கள் செலுத்தப்பட்டன';

  @override
  String deliveryAmount(String amount) {
    return 'டெலிவரி $amount';
  }

  @override
  String collectAmount(String amount) {
    return '$amount வசூலிக்கவும்';
  }

  @override
  String get paidOnlineNothingToCollect =>
      'ஆன்லைனில் செலுத்தப்பட்டது — வசூலிக்க எதுவும் இல்லை';

  @override
  String get stepStore => '1 · கடை';

  @override
  String get stepCustomer => '2 · வாடிக்கையாளர்';

  @override
  String get pickedUpButton => 'பெறப்பட்டது';

  @override
  String get deliveredButton => 'டெலிவரி செய்யப்பட்டது';

  @override
  String get stopGeneric => 'நிறுத்தம்';

  @override
  String get phaseToPickup => 'பிக்கப் இடத்துக்கு';

  @override
  String get phaseAtPickup => 'பிக்கப் இடத்தில்';

  @override
  String get phaseToStop1 => 'நிறுத்தம் 1 க்கு';

  @override
  String get phaseAtStop1 => 'நிறுத்தம் 1 இல்';

  @override
  String get phaseToStop2 => 'நிறுத்தம் 2 க்கு';

  @override
  String get phaseAtStop2 => 'நிறுத்தம் 2 இல்';

  @override
  String get phaseOnTrip => 'பயணத்தில்';

  @override
  String get phaseAtDropoff => 'ஒப்படைக்கும் இடத்தில்';

  @override
  String get enterStartPinTitle => 'தொடக்க PIN ஐ உள்ளிடவும்';

  @override
  String get enterStartPinMessage =>
      'வாடிக்கையாளரின் BRUM app இல் காட்டப்படும் 4 இலக்கத் தொடக்க PIN ஐ அவர்களிடம் கேட்கவும்.';

  @override
  String get startTripButton => 'பயணத்தைத் தொடங்கு';

  @override
  String get locationUnavailableRetry =>
      'உங்கள் தற்போதைய இருப்பிடத்தைப் பெற முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get couldNotCompleteTrip => 'பயணத்தை முடிக்க முடியவில்லை.';

  @override
  String get enterDropoffPinTitle => 'ஒப்படைப்பு PIN ஐ உள்ளிடவும்';

  @override
  String get enterDropoffPinMessage =>
      'நீங்கள் குறிக்கப்பட்ட ஒப்படைப்பு இடத்திலிருந்து தொலைவில் உள்ளீர்கள். இந்தச் சவாரியை முடிக்க பயணியின் சவாரித் திரையில் காட்டப்படும் PIN ஐக் கேட்கவும்.';

  @override
  String get completeRideButton => 'சவாரியை முடி';

  @override
  String get qrSentChecking =>
      'அனுப்பப்பட்டது. BRUM கட்டணத்தைச் சரிபார்க்கிறது.';

  @override
  String get cancelRideTitle => 'இந்தச் சவாரியை ரத்து செய்யவா?';

  @override
  String get cancelRideMessage =>
      'பயணிக்கு அறிவிக்கப்படும், பயணம் முடிவடையும்.';

  @override
  String get cancelRideButton => 'சவாரியை ரத்து செய்';

  @override
  String get keepButton => 'வைத்திரு';

  @override
  String get rideWasCancelled => 'இந்தச் சவாரி ரத்து செய்யப்பட்டது';

  @override
  String get passengerCancelledRide =>
      'பயணி இந்தச் சவாரியை ரத்து செய்தார். இங்கே செய்ய வேறு எதுவும் இல்லை.';

  @override
  String get backToRides => 'சவாரிகளுக்குத் திரும்பு';

  @override
  String get rideDetailsTitle => 'சவாரி விவரங்கள்';

  @override
  String waitingAtStopN(String n) {
    return 'நிறுத்தம் $n இல் காத்திருக்கிறது';
  }

  @override
  String get midRideWait => 'சவாரி இடையே காத்திருப்பு';

  @override
  String get phaseToDropoff => 'ஒப்படைக்கும் இடத்துக்கு';

  @override
  String continueFromStopN(String n) {
    return 'நிறுத்தம் $n இலிருந்து தொடரவும்';
  }

  @override
  String get resumeTrip => 'பயணத்தைத் தொடரவும்';

  @override
  String get arrivedButton => 'வந்துவிட்டேன்';

  @override
  String get arrivedAtStop1 => 'நிறுத்தம் 1 ஐ அடைந்தேன்';

  @override
  String get arrivedAtStop2 => 'நிறுத்தம் 2 ஐ அடைந்தேன்';

  @override
  String get completeButton => 'முடி';

  @override
  String get pickupTitle => 'பிக்கப்';

  @override
  String get dropoffTitle => 'ஒப்படைப்பு';

  @override
  String get callPassenger => 'பயணியை அழைக்கவும்';

  @override
  String get onlinePaymentAfterRide =>
      'ஆன்லைன் கட்டணம் — சவாரிக்குப் பின் வசூலிக்கப்படும், இப்போது பணம் இல்லை';

  @override
  String passengerPaysQrAtEnd(String amount) {
    return 'பயணி இறுதியில் $amount ஐ QR மூலம் செலுத்துவார்';
  }

  @override
  String collectCashFromPassenger(String amount) {
    return 'பயணியிடம் $amount பணம் வசூலிக்கவும்';
  }

  @override
  String get waitPauseTrip => 'காத்திரு / பயணத்தை இடைநிறுத்து';

  @override
  String get waitingAtStop => 'நிறுத்தத்தில் காத்திருக்கிறது';

  @override
  String get waitingTimerActive => 'காத்திருப்பு டைமர் இயங்குகிறது';

  @override
  String get midRideWaitingRecorded =>
      'சவாரி இடையே காத்திருப்பு பதிவு செய்யப்பட்டது';

  @override
  String get tooManyWrongPins =>
      'அதிகமான தவறான PIN கள். 2 நிமிடங்களில் மீண்டும் முயற்சிக்கவும்.';

  @override
  String get wrongPin =>
      'தவறான PIN. தங்கள் BRUM app ஐச் சரிபார்க்க பயணியிடம் கேட்கவும்.';

  @override
  String get enterStartPinPrompt => '4 இலக்கத் தொடக்க PIN ஐ உள்ளிடவும்';

  @override
  String get startPinHelp =>
      'பயணியின் BRUM app இல் உள்ள PIN ஐக் கேட்கவும். அது பொருந்தியதும் பயணம் தொடங்கும்.';

  @override
  String get rideStatusSearching => 'ரைடரைத் தேடுகிறது';

  @override
  String get rideStatusHeadToPickup => 'பிக்கப் இடத்துக்குச் செல்லவும்';

  @override
  String get rideStatusArrived => 'பிக்கப் இடத்தை அடைந்தது';

  @override
  String get rideStatusInProgress => 'பயணம் நடைபெறுகிறது';

  @override
  String get passengerRidesTitle => 'பயணிகள் சவாரிகள்';

  @override
  String get qrPaymentRejected => 'QR கட்டணம் நிராகரிக்கப்பட்டது';

  @override
  String get confirmPaymentStatus => 'கட்டணத்தை உறுதிப்படுத்தவும்';

  @override
  String get qrPaymentBeingChecked => 'QR கட்டணம் சரிபார்க்கப்படுகிறது';

  @override
  String get notPaidReported => 'செலுத்தப்படவில்லை · புகாரளிக்கப்பட்டது';

  @override
  String get noPassengerRides =>
      'இப்போது உங்கள் வாகனத்துக்குப் பயணிகள் சவாரிகள் இல்லை.';

  @override
  String get busyOnAnotherJob => 'வேறு வேலையில் உள்ளீர்கள்';

  @override
  String get acceptRide => 'சவாரியை ஏற்கவும்';

  @override
  String get rideAccepted => 'சவாரி ஏற்கப்பட்டது.';

  @override
  String vehicleDistanceChip(String vehicle, String km) {
    return '$vehicle · $km கி.மீ.';
  }

  @override
  String get collectCash => 'பணம் வசூலிக்கவும்';

  @override
  String get estFareCaps => 'மதிப்பிடப்பட்ட கட்டணம்';

  @override
  String get cashInHandTitle => 'உங்கள் கையில் பணம் கிடைத்ததா?';

  @override
  String get cashInHandMessage =>
      'வாடிக்கையாளர் QR மூலம் செலுத்தியிருந்தால், இதை அழுத்த வேண்டாம். QR கட்டணம் ரத்து செய்யப்பட்டு, இந்தப் பணம் நீங்கள் BRUM க்காக வைத்திருக்கும் பணமாகக் கணக்கிடப்படும்.';

  @override
  String get yesIHaveCash => 'ஆம், என்னிடம் பணம் உள்ளது';

  @override
  String get goBackButton => 'திரும்பிச் செல்';

  @override
  String get customerDidntPayTitle => 'வாடிக்கையாளர் செலுத்தவில்லையா?';

  @override
  String get customerDidntPayMessage =>
      'BRUM க்குத் தெரிவிக்கப்படும், நீங்கள் புதிய வேலைகளை எடுக்கலாம். வாடிக்கையாளர் பின்னர் செலுத்தாவிட்டால் உங்கள் wallet இல் எதுவும் சேர்க்கப்படாது.';

  @override
  String get reportButton => 'புகாரளி';

  @override
  String get rideCompletedTitle => 'சவாரி முடிந்தது';

  @override
  String includesLongerDropoff(String amount) {
    return 'நீண்ட ஒப்படைப்புக்கு $amount உட்பட';
  }

  @override
  String includesWaiting(String amount, int mins) {
    return '$mins நிமிடக் காத்திருப்புக்கு $amount உட்பட';
  }

  @override
  String kmValue(String km) {
    return '$km கி.மீ.';
  }

  @override
  String get doneButton => 'முடிந்தது';

  @override
  String amountQrConfirmed(String amount) {
    return '$amount QR கட்டணம் உறுதிப்படுத்தப்பட்டது';
  }

  @override
  String amountCashConfirmed(String amount) {
    return '$amount பணக் கட்டணம் உறுதிப்படுத்தப்பட்டது';
  }

  @override
  String amountPaidOnline(String amount) {
    return '$amount ஆன்லைனில் செலுத்தப்பட்டது';
  }

  @override
  String get qrCheckingWait =>
      'BRUM QR கட்டணத்தைச் சரிபார்க்கிறது. உறுதிப்படுத்தப்பட்டதும் இந்தத் திரை தானாக மாறும், பின்னர் நீங்கள் புதிய வேலைகளை எடுக்கலாம்.';

  @override
  String get cashReceived => 'பணம் பெறப்பட்டது';

  @override
  String get paymentRefunded => 'இந்தக் கட்டணம் திருப்பி அளிக்கப்பட்டது.';

  @override
  String get reportedUnpaid =>
      'வாடிக்கையாளர் செலுத்தவில்லை என நீங்கள் புகாரளித்தீர்கள். BRUM பின்தொடரும்.';

  @override
  String qrRejectedWithReason(String reason) {
    return 'QR கட்டணம் நிராகரிக்கப்பட்டது: $reason';
  }

  @override
  String get paymentNotConfirmedYet =>
      'கட்டணம் இன்னும் உறுதிப்படுத்தப்படவில்லை.';

  @override
  String get customerPaysOnlineNow =>
      'வாடிக்கையாளர் இப்போது ஆன்லைனில் செலுத்துகிறார். வசூலிக்க பணம் இல்லை.';

  @override
  String get customerDidntPay => 'வாடிக்கையாளர் செலுத்தவில்லை';

  @override
  String planActivatedWithWallet(String plan) {
    return '$plan wallet இருப்பு மூலம் செயல்படுத்தப்பட்டது!';
  }

  @override
  String get bankSlipSubmitted =>
      'வங்கிச் சீட்டு சமர்ப்பிக்கப்பட்டது! Admin சரிபார்த்து உங்கள் சந்தாவைச் செயல்படுத்துவார்.';

  @override
  String get payherePending =>
      'PayHere இல் கட்டணம் இன்னும் நிலுவையில் உள்ளது. உலாவியில் கட்டணத்தை முடிக்கவும்.';

  @override
  String get subscriptionActivated => 'சந்தா செயல்படுத்தப்பட்டது!';

  @override
  String subscriptionActiveBody(String plan, String remaining) {
    return 'உங்கள் $plan இப்போது செயலில் உள்ளது ($remaining). நீங்கள் online ஆகி 0% கமிஷன் பிடித்தத்துடன் வரம்பற்ற சவாரிகளையும் டெலிவரிகளையும் ஏற்கலாம்!';
  }

  @override
  String get goOnlineStartRiding => 'Online ஆகி சவாரி தொடங்கு';

  @override
  String get returnToDashboard => 'Dashboard க்குத் திரும்பு';

  @override
  String get riderSubscriptionsTitle => 'ரைடர் சந்தாக்கள்';

  @override
  String get retryButton => 'மீண்டும் முயற்சி';

  @override
  String get noPlansAvailable => 'தற்போது திட்டங்கள் இல்லை.';

  @override
  String get refreshStatusTooltip => 'நிலையைப் புதுப்பிக்கவும்';

  @override
  String getPlanForPrice(String plan, String price) {
    return '$plan பெறுக — $price';
  }

  @override
  String get payhereCheckoutNote =>
      'மறைகுறியாக்கப்பட்ட PayHere கட்டணம் · 0% தளக் கமிஷன்';

  @override
  String get paymentInProgress => 'கட்டணம் நடைபெறுகிறது';

  @override
  String get cancelWaitTooltip => 'காத்திருப்பை ரத்துசெய்';

  @override
  String get completePayherePayment =>
      'PayHere இல் உங்கள் கட்டணத்தை முடிக்கவும். முடிந்ததும், உங்கள் சந்தா தானாகச் செயல்படும்.';

  @override
  String get checkStatusButton => 'நிலையைச் சரிபார்';

  @override
  String get bankTransferUnderReview => 'வங்கிப் பரிமாற்றம் பரிசீலனையில்';

  @override
  String depositSlipAwaiting(String plan, String amount) {
    return '$plan ($amount) க்கான உங்கள் வைப்புச் சீட்டு Admin அனுமதிக்காகக் காத்திருக்கிறது.';
  }

  @override
  String get subscriptionWord => 'சந்தா';

  @override
  String get zeroCommissionCaps => '0% கமிஷன்';

  @override
  String get keepEveryFare => 'ஒவ்வொரு கட்டணத்திலும் 100% உங்களுக்கே';

  @override
  String get zeroPlatformCuts =>
      'சவாரிகள் மற்றும் டெலிவரிகளில் தளப் பிடித்தம் இல்லை.';

  @override
  String get zeroCut => '0% பிடித்தம்';

  @override
  String get unlimitedJobs => 'வரம்பற்ற வேலைகள்';

  @override
  String get instantPerk => 'உடனடி';

  @override
  String get selectAPlan => 'ஒரு திட்டத்தைத் தேர்ந்தெடுக்கவும்';

  @override
  String get allPlansZeroCut => 'எல்லாத் திட்டங்களிலும் 0% பிடித்தம்';

  @override
  String trialActiveNote(String remaining) {
    return 'உங்கள் 3 நாள் இலவச சோதனை தற்போது செயலில் உள்ளது ($remaining). சோதனை முடிந்ததும் புதிய திட்டத்தைத் தேர்வுசெய்யலாம்.';
  }

  @override
  String planActiveNote(String plan, String remaining) {
    return 'உங்கள் $plan தற்போது செயலில் உள்ளது ($remaining). அது காலாவதியானதும் புதிய திட்டத்தைத் தேர்வுசெய்யலாம்.';
  }

  @override
  String get freeTrial3Day => '3 நாள் இலவச சோதனை';

  @override
  String get unlimitedRidesZeroCommission => 'வரம்பற்ற சவாரிகள் & 0% கமிஷன்';

  @override
  String get expiringSoon => 'விரைவில் காலாவதியாகும்';

  @override
  String get activeBadge => 'செயலில்';

  @override
  String get countdownDays => 'நாட்கள்';

  @override
  String get countdownHours => 'மணி';

  @override
  String get countdownMins => 'நிமி.';

  @override
  String get countdownSecs => 'வினா.';

  @override
  String validUntil(String date) {
    return '$date வரை செல்லுபடியாகும்';
  }

  @override
  String get extendButton => 'நீட்டிக்கவும்';

  @override
  String get subscriptionExpired => 'சந்தா காலாவதியானது';

  @override
  String get noActiveSubscription => 'செயலில் சந்தா இல்லை';

  @override
  String get payPerRideNote =>
      'நீங்கள் சவாரிக்கு ஏற்ப கட்டணம் செலுத்தும் முறையில் உள்ளீர்கள். திட்டம் விருப்பத்தேர்வு.';

  @override
  String get expiredBadge => 'காலாவதியானது';

  @override
  String get inactiveBadge => 'செயலற்றது';

  @override
  String get planOptionalExplainer =>
      'திட்டம் இல்லாமல் online ஆகி ஒவ்வொரு வேலைக்கும் BRUM க்குக் கட்டணம் செலுத்தலாம். 1, 7, 14 அல்லது 30 நாள் திட்டத்துடன் வேலைக்குக் கட்டணம் இல்லை.';

  @override
  String get chooseSubscriptionPlan => 'சந்தாத் திட்டத்தைத் தேர்ந்தெடுக்கவும்';

  @override
  String get attachDepositSlip =>
      'உங்கள் வங்கி வைப்புச் சீட்டின் புகைப்படத்தை இணைக்கவும்.';

  @override
  String get mustBeSignedIn => 'நீங்கள் உள்நுழைந்திருக்க வேண்டும்.';

  @override
  String get bankTransferTitle => 'வங்கிப் பரிமாற்றம்';

  @override
  String get bankTransferInstructions =>
      'சரியான தொகையைக் கீழே உள்ள எங்கள் வங்கிக் கணக்கில் வைப்பு அல்லது பரிமாற்றம் செய்து, பின்னர் ரசீதுச் சீட்டைப் பதிவேற்றவும்.';

  @override
  String get brumOfficialAccount => 'BRUM அதிகாரப்பூர்வக் கணக்கு';

  @override
  String get totalPayable => 'செலுத்த வேண்டிய மொத்தம்';

  @override
  String get depositReferenceLabel =>
      'வைப்புக் குறிப்பு / குறிப்பு (விருப்பத்தேர்வு)';

  @override
  String get depositReferenceHint =>
      'எ.கா. உங்கள் தொலைபேசி எண் அல்லது வைப்புக் குறிப்பு';

  @override
  String get uploadDepositSlip => 'வைப்புச் சீட்டு / ரசீதைப் பதிவேற்றவும் *';

  @override
  String get depositReceiptSlip => 'வைப்பு ரசீதுச் சீட்டு';

  @override
  String get depositReceiptHint =>
      'வங்கிச் சீட்டு அல்லது CDM பரிமாற்ற ரசீதின் புகைப்படம்';

  @override
  String get adminWillVerifySlip =>
      'Admin உங்கள் சீட்டைச் சரிபார்த்து விரைவில் சந்தாவைச் செயல்படுத்துவார்.';

  @override
  String get submitSlip => 'சீட்டைச் சமர்ப்பி';

  @override
  String get feePlanActive => 'திட்டம் செயலில் · BRUM கட்டணம் இல்லை';

  @override
  String feeRateOfDelivery(String rate) {
    return 'BRUM கட்டணம்: டெலிவரி கட்டணத்தில் $rate';
  }

  @override
  String feeRateOfFare(String rate) {
    return 'BRUM கட்டணம்: கட்டணத்தில் $rate';
  }

  @override
  String feeRate(String rate) {
    return 'BRUM கட்டணம்: $rate';
  }

  @override
  String feeYouKeep(String amount) {
    return 'நீங்கள் வைத்துக்கொள்வது $amount';
  }

  @override
  String feeHandOver(String fee, String rate, String keep) {
    return '$fee$rate ஐ BRUM இடம் ஒப்படைக்கவும் · $keep';
  }

  @override
  String feeCharged(String fee, String rate, String keep) {
    return 'BRUM கட்டணம் $fee$rate · $keep';
  }

  @override
  String get duration24h => '24 மணி • வரம்பற்ற வேலைகள்';

  @override
  String get duration1w => '1 வாரம் • வரம்பற்ற வேலைகள்';

  @override
  String get duration2w => '2 வாரங்கள் • வரம்பற்ற வேலைகள்';

  @override
  String get duration1m => '1 மாதம் • வரம்பற்ற வேலைகள்';

  @override
  String durationDays(String days) {
    return '$days நாட்கள் • வரம்பற்ற வேலைகள்';
  }

  @override
  String savePercent(String pct) {
    return '$pct% சேமிப்பு';
  }

  @override
  String get bestValueBadge => 'சிறந்த மதிப்பு';

  @override
  String get popularBadge => 'பிரபலம்';

  @override
  String get activeCaps => 'செயலில்';

  @override
  String perDayPrice(String amount) {
    return '$amount/நாள்';
  }

  @override
  String get pass24h => '24 மணி பாஸ்';

  @override
  String get choosePayment => 'கட்டண முறையைத் தேர்ந்தெடுக்கவும்';

  @override
  String get selectHowToPay =>
      'உங்கள் சந்தாவுக்கு எப்படிச் செலுத்த விரும்புகிறீர்கள் என்பதைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get walletBalance => 'Wallet இருப்பு';

  @override
  String walletAvailableInstant(String amount) {
    return 'கிடைப்பது: $amount · ஒரே தட்டலில்';
  }

  @override
  String walletInsufficient(String amount) {
    return 'போதிய இருப்பு இல்லை ($amount)';
  }

  @override
  String get instantTag => 'உடனடி';

  @override
  String get cardPaymentOnline => 'அட்டைக் கட்டணம் (ஆன்லைன்)';

  @override
  String get cardPaymentSubtitle => 'Visa, Mastercard, Genie, eZ Cash · உடனடி';

  @override
  String get bankTransferCdm => 'வங்கிப் பரிமாற்றம் / CDM';

  @override
  String get bankTransferSubtitle =>
      'வங்கியில் வைப்பு செய்து சீட்டைப் பதிவேற்றவும் · Admin சரிபார்ப்பு';

  @override
  String get slipUploadTag => 'சீட்டுப் பதிவேற்றம்';

  @override
  String get statusReadyForPickup => 'எடுக்கத் தயார்';

  @override
  String get statusOnTheWay => 'வழியில்';

  @override
  String get statusAccepted => 'ஏற்கப்பட்டது';

  @override
  String get statusAssigned => 'ஒதுக்கப்பட்டது';

  @override
  String get jobsTitle => 'வேலைகள்';

  @override
  String get tripHistoryTooltip => 'டெலிவரி வரலாறு';

  @override
  String get approvalPending => 'அனுமதி நிலுவையில்';

  @override
  String get adminMustApprove =>
      'வேலைகளை எடுக்கும் முன் Admin உங்கள் சுயவிவரத்தை அனுமதிக்க வேண்டும்.';

  @override
  String get openDeliveries => 'திறந்த டெலிவரிகள்';

  @override
  String get liveLabel => 'நேரலை';

  @override
  String get offlineLabel => 'Offline';

  @override
  String get onlineLabel => 'Online';

  @override
  String get myDeliveries => 'எனது டெலிவரிகள்';

  @override
  String get viewAllButton => 'அனைத்தையும் காண்';

  @override
  String get couldNotLoadDeliveries =>
      'டெலிவரிகளை ஏற்ற முடியவில்லை. புதுப்பிக்க இழுக்கவும்.';

  @override
  String get filterAllJobs => 'அனைத்து வேலைகள்';

  @override
  String get filterDeliveries => 'டெலிவரிகள்';

  @override
  String get filterPassengerRides => 'பயணிகள் சவாரிகள்';

  @override
  String get youAreOffline => 'நீங்கள் தற்போது offline';

  @override
  String get goOnlineForOffers =>
      'நேரலை டெலிவரி வாய்ப்புகளைப் பெற Home இலிருந்து online ஆகவும்.';

  @override
  String get homeArrowButton => 'Home →';

  @override
  String get activeDeliveryCaps => 'செயலில் உள்ள டெலிவரி';

  @override
  String get assignedAfterApproval =>
      'அனுமதிக்குப் பின் ஒதுக்கப்பட்ட டெலிவரிகள் இங்கே காட்டப்படும்.';

  @override
  String get acceptedJobsAppearHere =>
      'நீங்கள் டெலிவரி செய்யும்போது ஏற்ற வேலைகள் இங்கே தோன்றும்.';

  @override
  String get goOnlineToClaim =>
      'ஆர்டர்களைப் பெற்று டெலிவரி செய்ய Home இலிருந்து online ஆகவும்.';

  @override
  String get couldNotLoadJobs => 'வேலைகளை ஏற்ற முடியவில்லை';

  @override
  String get noOpenJobsNearby => 'அருகில் திறந்த வேலைகள் இல்லை';

  @override
  String get stayOnlineForOffers =>
      'Online ஆக இருங்கள் — புதிய டெலிவரி வாய்ப்புகள் இங்கே தோன்றும்.';

  @override
  String get finishCurrentDeliveryFirst =>
      'முதலில் தற்போதைய டெலிவரியை முடிக்கவும்';

  @override
  String get claimJobButton => 'வேலையைப் பெறு';

  @override
  String get payoutCaps => 'கொடுப்பனவு';

  @override
  String get pickupCaps => 'எடுப்பு';

  @override
  String get dropoffCaps => 'இறக்கம்';

  @override
  String get orderDetailsTitle => 'ஆர்டர் விவரங்கள்';

  @override
  String get orderNotFound => 'ஆர்டர் கிடைக்கவில்லை';

  @override
  String get emergencyOrderNote =>
      'அவசர ஆர்டர் — வாடிக்கையாளர் விரைவு டெலிவரி கோரினார்';

  @override
  String scheduledForWhen(String when) {
    return '$when க்குத் திட்டமிடப்பட்டது';
  }

  @override
  String get subtotalLabel => 'துணைத் தொகை';

  @override
  String get discountLabel => 'தள்ளுபடி';

  @override
  String get codToCollect => 'வசூலிக்க வேண்டிய COD';

  @override
  String get phoneLabel => 'தொலைபேசி';

  @override
  String get noteLabel => 'குறிப்பு';

  @override
  String get itemsLabel => 'பொருட்கள்';

  @override
  String get callShopButton => 'கடையை அழை';

  @override
  String get callCustomerButton => 'வாடிக்கையாளரை அழை';

  @override
  String get continueTripButton => 'பயணத்தைத் தொடர்';

  @override
  String get emergencyBadge => 'அவசரம்';

  @override
  String scheduledBadge(String when) {
    return 'திட்டமிடப்பட்டது $when';
  }

  @override
  String get tripHistoryTitle => 'பயண வரலாறு';

  @override
  String get noRidesYet => 'இன்னும் சவாரிகள் இல்லை';

  @override
  String get noDeliveriesYet => 'இன்னும் டெலிவரிகள் இல்லை';

  @override
  String get noDeliveriesOrRidesYet =>
      'இன்னும் டெலிவரிகள் அல்லது சவாரிகள் இல்லை';

  @override
  String get completedTripsShowHere =>
      'முடிந்த பயணங்களும் சவாரிகளும் இங்கே தோன்றும்.';

  @override
  String get filterAll => 'அனைத்தும்';

  @override
  String get loadMoreButton => 'மேலும் ஏற்று';

  @override
  String get rideCompleted => 'சவாரி · முடிந்தது';

  @override
  String get deliveryCompleted => 'டெலிவரி · முடிந்தது';

  @override
  String get rideCancelled => 'சவாரி · ரத்து';

  @override
  String get deliveryCancelled => 'டெலிவரி · ரத்து';

  @override
  String get recenterMapLabel =>
      'வரைபடத்தை உங்கள் இருப்பிடத்திற்கு மையப்படுத்து';

  @override
  String get driverProfileStatusLabel => 'ஓட்டுநர் சுயவிவரம் மற்றும் நிலை';

  @override
  String get todayCaps => 'இன்று';

  @override
  String openJobsNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'அருகில் $count திறந்த வேலைகள்',
      one: 'அருகில் 1 திறந்த வேலை',
    );
    return '$_temp0';
  }

  @override
  String get searchingForOffers => 'வாய்ப்புகளைத் தேடுகிறது';

  @override
  String get youAreOfflineShort => 'நீங்கள் offline';

  @override
  String get kpiDone => 'முடிந்தது';

  @override
  String get kpiOpen => 'திறந்தவை';

  @override
  String trialRemaining(String remaining) {
    return 'சோதனை · $remaining';
  }

  @override
  String get payPerRide => 'சவாரிக்கு கட்டணம்';

  @override
  String get plansArrow => 'திட்டங்கள் →';

  @override
  String get onlineAcceptingOffers => 'ONLINE · வாய்ப்புகளை ஏற்கிறது';

  @override
  String get goOfflineButton => 'Offline ஆகு';

  @override
  String get goOnlineCaps => 'ONLINE ஆகு';

  @override
  String get driverFallbackName => 'ஓட்டுநர்';

  @override
  String get actionNeededCaps => 'நடவடிக்கை தேவை';

  @override
  String get verificationInProgressCaps => 'சரிபார்ப்பு நடைபெறுகிறது';

  @override
  String get applicationNotApproved => 'விண்ணப்பம் அனுமதிக்கப்படவில்லை';

  @override
  String get waitingForAdminApproval => 'Admin அனுமதிக்காகக் காத்திருக்கிறது';

  @override
  String get contactSupportIfMistake =>
      'இது தவறு என்று நினைத்தால் Brum ஆதரவைத் தொடர்புகொள்ளவும்.';

  @override
  String pendingApprovalHi(String name) {
    return 'வணக்கம் $name — எங்கள் குழு உங்கள் ஆவணங்களைச் சரிபார்த்தவுடன் நீங்கள் online ஆகலாம்.';
  }

  @override
  String get documentsExpiredRenew =>
      'ஆவணங்கள் காலாவதியாகின — வேலைகளைத் தொடர இப்போது புதுப்பிக்கவும்.';

  @override
  String get renewButton => 'புதுப்பி';

  @override
  String get navHome => 'முகப்பு';

  @override
  String get navEarnings => 'வருமானம்';

  @override
  String get navProfile => 'சுயவிவரம்';

  @override
  String get youAreOnlineShort => 'நீங்கள் online';

  @override
  String get readyForDeliveryOffers => 'டெலிவரி வாய்ப்புகளுக்குத் தயார்';

  @override
  String get goOnlineToReceiveJobs => 'வேலைகளைப் பெற online ஆகவும்';

  @override
  String get loadingEllipsis => 'ஏற்றுகிறது…';

  @override
  String get newVersionAvailable =>
      'Brum Driver இன் புதிய பதிப்பு கிடைக்கிறது. செயலியைத் தொடர்ந்து பயன்படுத்தப் புதுப்பிக்கவும்.';

  @override
  String get updateRequiredTitle => 'புதுப்பிப்பு தேவை';

  @override
  String get updateNowButton => 'இப்போது புதுப்பி';

  @override
  String get reportNotAvailable =>
      'அறிக்கை இல்லை. முதலில் ஒரு அறிக்கையை உருவாக்கவும்.';

  @override
  String get goToReports => 'அறிக்கைகளுக்குச் செல்';

  @override
  String get profileNotAvailable =>
      'சுயவிவரம் இல்லை. முதலில் உங்கள் சுயவிவரத்தைத் திறக்கவும்.';

  @override
  String get goToSettings => 'அமைப்புகளுக்குச் செல்';

  @override
  String get pageNotFound => 'இந்தப் பக்கத்தைக் கண்டுபிடிக்க முடியவில்லை.';

  @override
  String get loadingTrip => 'பயணம் ஏற்றப்படுகிறது…';

  @override
  String get rideNotFound => 'சவாரி கிடைக்கவில்லை';

  @override
  String get loadingRide => 'சவாரி ஏற்றப்படுகிறது…';

  @override
  String get notificationsTitle => 'அறிவிப்புகள்';

  @override
  String get markAllRead => 'அனைத்தையும் படித்ததாகக் குறி';

  @override
  String get noNotificationsYet => 'இன்னும் அறிவிப்புகள் இல்லை';

  @override
  String get updateFallbackTitle => 'புதுப்பிப்பு';

  @override
  String get reportTitle => 'அறிக்கை';

  @override
  String get couldNotLoadReport => 'இந்த அறிக்கையை ஏற்ற முடியவில்லை.';

  @override
  String get nothingToExport => 'ஏற்றுமதி செய்ய எதுவும் இல்லை';

  @override
  String get previewExportPdf => 'PDF முன்னோட்டம் & ஏற்றுமதி';

  @override
  String get presetWeek => 'வாரம்';

  @override
  String get presetMonth => 'மாதம்';

  @override
  String get presetCustom => 'தனிப்பயன்';

  @override
  String get changeButton => 'மாற்று';

  @override
  String get noActivityInPeriod => 'இந்தக் காலத்தில் செயல்பாடு இல்லை.';

  @override
  String get totalEarnings => 'மொத்த வருமானம்';

  @override
  String get totalJobs => 'மொத்த வேலைகள்';

  @override
  String get cashCollected => 'வசூலித்த பணம்';

  @override
  String get owedToAdmin => 'Admin க்குச் செலுத்த வேண்டியது';

  @override
  String get inThisReport => 'இந்த அறிக்கையில்';

  @override
  String get deliveriesCompleted => 'முடிந்த டெலிவரிகள்';

  @override
  String get ridesCompleted => 'முடிந்த சவாரிகள்';

  @override
  String get keptFromCash => 'பணத்திலிருந்து வைத்தது';

  @override
  String get withdrawnLabel => 'திரும்பப் பெற்றது';

  @override
  String get pendingWithdrawal => 'நிலுவையிலுள்ள திரும்பப் பெறுதல்';

  @override
  String get walletTransactions => 'Wallet பரிவர்த்தனைகள்';

  @override
  String get recentActivity => 'சமீபத்திய செயல்பாடு';

  @override
  String moreInFullPdf(String count) {
    return 'முழு PDF இல் மேலும் $count';
  }

  @override
  String get reportPreviewTitle => 'அறிக்கை முன்னோட்டம்';

  @override
  String get deleteAccountQuestion => 'கணக்கை நீக்கவா?';

  @override
  String get deleteAccountConfirmBody =>
      'இது உங்கள் Brum Driver உள்நுழைவையும் இணக்கப் புகைப்படங்களையும் நிரந்தரமாக நீக்கும். வருமானம், பணப் பேரேடு மற்றும் கொடுப்பனவு பதிவுகள் தணிக்கைக்காக வைக்கப்படும். இதைச் செயல்தவிர்க்க முடியாது.';

  @override
  String get deleteButton => 'நீக்கு';

  @override
  String get deleteAccountTitle => 'கணக்கை நீக்கு';

  @override
  String get whatHappensOnDelete => 'உங்கள் கணக்கை நீக்கும்போது என்ன நடக்கும்';

  @override
  String get deleteBulletPhotos =>
      'உங்கள் உள்நுழைவும் சுயவிவர/இணக்கப் புகைப்படங்களும் (உரிமம், காப்பீடு, வாகனம், வருவாய் உரிமம்) நீக்கப்படும்.';

  @override
  String get deleteBulletOffline =>
      'நீங்கள் உடனடியாக offline ஆகி வேலைகள் பெறுவது நின்றுவிடும்.';

  @override
  String get deleteBulletRecordsKept =>
      'சட்டப்படி தேவையானபடி வருமானம், பணப் பேரேடு மற்றும் கொடுப்பனவு பதிவுகள் தணிக்கை மற்றும் வரி நோக்கங்களுக்காக வைக்கப்படும்.';

  @override
  String get deleteBulletCannotUndo =>
      'இந்தச் செயலை செயலியிலிருந்து செயல்தவிர்க்க முடியாது.';

  @override
  String get cashHandoverAwaitingBeforeDelete =>
      'பணம் ஒப்படைப்பு Admin உறுதிப்படுத்தலுக்காகக் காத்திருக்கிறது. கணக்கை நீக்கும் முன் அது உறுதிப்படுத்தப்படும் வரை காத்திருக்கவும்.';

  @override
  String holdingCashBeforeDelete(String amount) {
    return 'நீங்கள் Admin க்குச் செலுத்த வேண்டிய $amount வைத்திருக்கிறீர்கள். கணக்கை நீக்கும் முன் அதை ஒப்படைக்கவும்.';
  }

  @override
  String get goToTransactions => 'பரிவர்த்தனைகளுக்குச் செல்';

  @override
  String get reasonOptional => 'காரணம் (விருப்பத்தேர்வு)';

  @override
  String get tellUsWhyLeaving =>
      'நீங்கள் ஏன் வெளியேறுகிறீர்கள் என்று சொல்லுங்கள்…';

  @override
  String get profileUpdated => 'சுயவிவரம் புதுப்பிக்கப்பட்டது';

  @override
  String get editProfileTitle => 'சுயவிவரத்தைத் திருத்து';

  @override
  String get saveButton => 'சேமி';

  @override
  String get profilePhotoLabel => 'சுயவிவரப் புகைப்படம்';

  @override
  String get tapToChangePhoto =>
      'கேலரி அல்லது கேமராவிலிருந்து மாற்றத் தட்டவும்';

  @override
  String get personalDetails => 'தனிப்பட்ட விவரங்கள்';

  @override
  String get fullNameLabel => 'முழுப் பெயர்';

  @override
  String get mobileVerifiedLabel => 'மொபைல் (சரிபார்க்கப்பட்டது)';

  @override
  String get phoneChangeNeedsOtp =>
      'புதிய OTP உள்நுழைவு மூலம் மட்டுமே தொலைபேசியை மாற்றலாம்.';

  @override
  String get nicNumberLabel => 'NIC எண்';

  @override
  String get cityLabel => 'நகரம்';

  @override
  String get vehicleDetails => 'வாகன விவரங்கள்';

  @override
  String get vehicleNumberLabel => 'வாகன எண்';

  @override
  String get savingEllipsis => 'சேமிக்கிறது…';

  @override
  String get saveChanges => 'மாற்றங்களைச் சேமி';

  @override
  String get loadingProfile => 'சுயவிவரம் ஏற்றப்படுகிறது…';

  @override
  String get couldNotLoadProfile =>
      'சுயவிவரத்தை ஏற்ற முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get docsAllValid => 'அனைத்தும் செல்லுபடியானவை';

  @override
  String docsExpiredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ஆவணங்கள் காலாவதியாயின',
      one: '1 ஆவணம் காலாவதியானது',
    );
    return '$_temp0';
  }

  @override
  String docExpiresInDays(String doc, String days) {
    return '$doc $days நாளில் காலாவதியாகும்';
  }

  @override
  String get driverHubTitle => 'ஓட்டுநர் மையம்';

  @override
  String get settingsTitle => 'அமைப்புகள்';

  @override
  String get zeroCommission => '0% கமிஷன்';

  @override
  String get getBadge => 'பெறு';

  @override
  String get documentsTitle => 'ஆவணங்கள்';

  @override
  String get actionBadge => 'நடவடிக்கை';

  @override
  String get validBadge => 'செல்லுபடி';

  @override
  String get reportsTitle => 'அறிக்கைகள்';

  @override
  String get pdfEarningsExport => 'PDF வருமான ஏற்றுமதி';

  @override
  String get historyTitle => 'வரலாறு';

  @override
  String get pastTripsOrders => 'கடந்த பயணங்கள் & ஆர்டர்கள்';

  @override
  String get logBadge => 'பதிவு';

  @override
  String get accountSection => 'கணக்கு';

  @override
  String unreadAlerts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'படிக்காத $count அறிவிப்புகள்',
      one: 'படிக்காத 1 அறிவிப்பு',
    );
    return '$_temp0';
  }

  @override
  String get inboxAndAlerts => 'இன்பாக்ஸ் மற்றும் அறிவிப்புகள்';

  @override
  String get profileAndVehicle => 'சுயவிவரம் & வாகனம்';

  @override
  String get transactionsTitle => 'பரிவர்த்தனைகள்';

  @override
  String get payoutsAndLedger => 'கொடுப்பனவுகள் மற்றும் wallet பேரேடு';

  @override
  String get helpSection => 'உதவி';

  @override
  String get sendFeedback => 'கருத்து அனுப்பு';

  @override
  String get reportProblemOrIdea =>
      'சிக்கலைப் புகாரளிக்கவும் அல்லது யோசனை பரிந்துரைக்கவும்';

  @override
  String couldNotOpenFeedback(String contact) {
    return 'WhatsApp அல்லது email ஐத் திறக்க முடியவில்லை. $contact க்குச் செய்தி அனுப்பவும்.';
  }

  @override
  String get preferencesSection => 'விருப்பங்கள்';

  @override
  String get ridePrefsAndAlerts => 'சவாரி விருப்பங்கள் மற்றும் அறிவிப்புகள்';

  @override
  String get darkMode => 'இருண்ட பயன்முறை';

  @override
  String get onLabel => 'இயக்கத்தில்';

  @override
  String get offLabel => 'அணைப்பில்';

  @override
  String get signOutQuestion => 'வெளியேறவா?';

  @override
  String get signOutBody => 'நீங்கள் offline ஆகி மீண்டும் உள்நுழைய வேண்டும்.';

  @override
  String get signOutButton => 'வெளியேறு';

  @override
  String get signInRequired => 'உள்நுழைவு தேவை.';

  @override
  String get couldNotLoadDocuments => 'உங்கள் ஆவணங்களை ஏற்ற முடியவில்லை.';

  @override
  String docRenewedAwaitingReview(String doc) {
    return '$doc புதுப்பிக்கப்பட்டது — Admin மதிப்பாய்வுக்காகக் காத்திருக்கிறது.';
  }

  @override
  String get noExpiryOnFile => 'காலாவதி தேதி பதிவில் இல்லை';

  @override
  String expiresOn(String date) {
    return '$date அன்று காலாவதியாகும்';
  }

  @override
  String get newPhotoLabel => 'புதிய புகைப்படம்';

  @override
  String get uploadRenewedDocHint =>
      'புதுப்பிக்கப்பட்ட ஆவணத்தின் தெளிவான புகைப்படத்தைப் பதிவேற்றவும்';

  @override
  String get saveRenewal => 'புதுப்பிப்பைச் சேமி';

  @override
  String expiresInDays(String days) {
    return '$days நாளில் காலாவதி';
  }

  @override
  String get newExpiryDate => 'புதிய காலாவதி தேதி';

  @override
  String get drivingAndPass => 'ஓட்டுதல் & Pass';

  @override
  String get acceptPassengerRides => 'பயணிகள் சவாரிகளை ஏற்கவும்';

  @override
  String get youWillSeeRideOffers => 'பயணிகள் சவாரி வாய்ப்புகளைக் காண்பீர்கள்';

  @override
  String get deliveryJobsOnly => 'டெலிவரி வேலைகள் மட்டும்';

  @override
  String get subscriptionPlans => 'சந்தா திட்டங்கள்';

  @override
  String get managePlanSubtitle =>
      'உங்கள் செயலில் உள்ள திட்டத்தை நிர்வகிக்கவும் அல்லது புதியதை வாங்கவும்';

  @override
  String get peakAlerts => 'உச்ச நேர அறிவிப்புகள்';

  @override
  String get peakAlertsOn =>
      'நீங்கள் offline ஆக இருக்கும்போது பரபரப்பான பகுதி நினைவூட்டல்கள்';

  @override
  String get peakAlertsOff => 'பரபரப்பான பகுதி அறிவிப்புகள் இல்லை';

  @override
  String get newDeliveryOffers => 'புதிய டெலிவரி வாய்ப்புகள்';

  @override
  String get deliveryUpdates => 'டெலிவரி புதுப்பிப்புகள்';

  @override
  String get earningsAlerts => 'வருமான அறிவிப்புகள்';

  @override
  String get promotionsAndTips => 'விளம்பரங்கள் & குறிப்புகள்';

  @override
  String get appearanceSection => 'தோற்றம்';

  @override
  String get newRatingBadge => 'புதியவர்';

  @override
  String get verifiedBadge => 'சரிபார்க்கப்பட்டது';

  @override
  String get editButton => 'திருத்து';

  @override
  String get ratingCaps => 'மதிப்பீடு';

  @override
  String get accountCaps => 'கணக்கு';

  @override
  String get rideAlertSound => 'சவாரி அறிவிப்பு ஒலி';

  @override
  String get previewButton => 'முன்னோட்டம்';

  @override
  String get onboardingTitle1 => 'Brum உடன் டெலிவரி செய்யுங்கள்';

  @override
  String get onboardingBody1 =>
      'அருகிலுள்ள வேலைகளை ஏற்று, எடுப்பு மற்றும் இறக்க இடங்களுக்குச் சென்று, ஒவ்வொரு பயணத்திலும் சம்பாதியுங்கள்.';

  @override
  String get onboardingTitle2 => 'உங்கள் வருமானத்தைக் கண்காணியுங்கள்';

  @override
  String get onboardingBody2 =>
      'தினசரி, வாராந்திர மற்றும் மாதாந்திர கொடுப்பனவுகளை ஒரே dashboard இல் பாருங்கள்.';

  @override
  String get onboardingTitle3 => 'சரிபார்க்கப்பட்டவராக இருங்கள்';

  @override
  String get onboardingBody3 =>
      'உங்கள் உரிமம் மற்றும் வாகன விவரங்களை ஒருமுறை பதிவேற்றுங்கள் — பின் நொடிகளில் online ஆகுங்கள்.';

  @override
  String get getStartedButton => 'தொடங்குங்கள்';

  @override
  String get nextButton => 'அடுத்து';

  @override
  String get enterFullCode => 'முழு 6 இலக்கக் குறியீட்டை உள்ளிடவும்';

  @override
  String get verificationExpiredRequestNew =>
      'தொலைபேசி சரிபார்ப்பு காலாவதியானது. புதிய OTP கோரவும்.';

  @override
  String get sessionMissing =>
      'உள்நுழைந்தது, ஆனால் அமர்வு இல்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get verificationExpiredGoBack =>
      'தொலைபேசி சரிபார்ப்பு காலாவதியானது. பின்சென்று மீண்டும் முயற்சிக்கவும்.';

  @override
  String get couldNotResendOtp =>
      'OTP ஐ மீண்டும் அனுப்ப முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get otpResent => 'OTP குறியீடு மீண்டும் அனுப்பப்பட்டது.';

  @override
  String get backTooltip => 'பின்செல்';

  @override
  String get enterOtpTitle => 'OTP உள்ளிடவும்';

  @override
  String get enterCodeToFinishRegistration =>
      'பதிவை முடிக்க 6 இலக்கக் குறியீட்டை உள்ளிடவும்';

  @override
  String get enterCodeSentTo => 'அனுப்பப்பட்ட 6 இலக்கக் குறியீட்டை உள்ளிடவும்:';

  @override
  String get verifyAndSubmit => 'சரிபார்த்து சமர்ப்பி';

  @override
  String get verifyAndContinue => 'சரிபார்த்து தொடர்';

  @override
  String resendInSeconds(String seconds) {
    return '$seconds வினாடியில் மீண்டும் அனுப்பு';
  }

  @override
  String get didntGetCode => 'குறியீடு கிடைக்கவில்லையா?';

  @override
  String get resendButton => 'மீண்டும் அனுப்பு';

  @override
  String otpDigitLabel(String n, String total) {
    return 'OTP இலக்கம் $n / $total';
  }

  @override
  String get numberNotRegistered =>
      'இந்த எண் இன்னும் ரைடராகப் பதிவு செய்யப்படவில்லை. கீழே Register ஐத் தட்டவும்.';

  @override
  String get welcomeBack => 'மீண்டும் வருக';

  @override
  String get enterPhoneForCode =>
      'குறியீட்டைப் பெற உங்கள் தொலைபேசி எண்ணை உள்ளிடவும்';

  @override
  String get createAccountWithRegister =>
      'கீழே Register மூலம் கணக்கை உருவாக்கவும்.';

  @override
  String get stillNotRegistered => 'இன்னும் பதிவு செய்யவில்லையா? ';

  @override
  String get newRider => 'புதிய ரைடரா? ';

  @override
  String get registerLink => 'பதிவு செய்';

  @override
  String get signInToStartEarning => 'சம்பாதிக்கத் தொடங்க உள்நுழையவும்';

  @override
  String get agreeToTermsError =>
      'சேவை விதிமுறைகள் மற்றும் தனியுரிமைக் கொள்கைக்கு ஒப்புக்கொள்ளவும்.';

  @override
  String get couldNotSendCode =>
      'சரிபார்ப்புக் குறியீட்டை அனுப்ப முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String codeSentTo(String phone) {
    return 'சரிபார்ப்புக் குறியீடு $phone க்கு அனுப்பப்பட்டது';
  }

  @override
  String get selectExpiryDate => 'காலாவதி தேதியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get namePhoneNicCity => 'பெயர், தொலைபேசி, NIC மற்றும் நகரம்';

  @override
  String get yourFullName => 'உங்கள் முழுப் பெயர்';

  @override
  String get phoneNumberLabel => 'தொலைபேசி எண்';

  @override
  String get whatWorkQuestion => 'நீங்கள் என்ன வேலை செய்ய விரும்புகிறீர்கள்?';

  @override
  String get selectBothHint =>
      'அனைத்தையும் செய்ய விரும்பினால் இரண்டையும் தேர்ந்தெடுக்கலாம்.';

  @override
  String get clearPhotosHelp => 'தெளிவான புகைப்படங்கள் அனுமதியை வேகப்படுத்தும்';

  @override
  String get clearFacePhoto => 'தெளிவான முகப் புகைப்படம்';

  @override
  String get licenseFront => 'ஓட்டுநர் உரிமம் (முன்புறம்)';

  @override
  String get frontOfLicense => 'உரிமத்தின் முன்புறம்';

  @override
  String get licenseBack => 'ஓட்டுநர் உரிமம் (பின்புறம்)';

  @override
  String get backOfLicense => 'உரிமத்தின் பின்புறம்';

  @override
  String get vehicleAndLicenses => 'வாகனம் & உரிமங்கள்';

  @override
  String get vehicleInsuranceRevenue =>
      'வாகனம், காப்பீடு மற்றும் வருவாய் உரிமம்';

  @override
  String get vehicleTypeLabel => 'வாகன வகை';

  @override
  String get vehiclePhotos => 'வாகனப் புகைப்படங்கள்';

  @override
  String get uploadFourViews =>
      'முன், பின், இடது மற்றும் வலது காட்சிகளைப் பதிவேற்றவும்';

  @override
  String vehicleSidePhoto(String side) {
    return 'வாகனம் — $side';
  }

  @override
  String get licenseExpiryDate => 'ஓட்டுநர் உரிமக் காலாவதி தேதி';

  @override
  String get insurancePhoto => 'காப்பீட்டுப் புகைப்படம்';

  @override
  String get insuranceCertHint => 'காப்பீட்டுச் சான்றிதழ் / அட்டை';

  @override
  String get insuranceExpiryDate => 'காப்பீட்டுக் காலாவதி தேதி';

  @override
  String get revenueLicensePhoto => 'வருவாய் உரிமப் புகைப்படம்';

  @override
  String get revenueLicenseDocHint => 'வருவாய் உரிம ஆவணம்';

  @override
  String get revenueLicenseExpiryDate => 'வருவாய் உரிமக் காலாவதி தேதி';

  @override
  String get iAgreeToThe => 'நான் ஒப்புக்கொள்கிறேன்: ';

  @override
  String get termsOfService => 'சேவை விதிமுறைகள்';

  @override
  String get andConnector => ' மற்றும் ';

  @override
  String get privacyPolicy => 'தனியுரிமைக் கொள்கை';

  @override
  String stepOfTotal(String step, String total) {
    return 'படி $step / $total';
  }

  @override
  String get verifyPhoneAndRegister => 'தொலைபேசியைச் சரிபார்த்து பதிவு செய்';

  @override
  String get alreadyRegistered => 'ஏற்கனவே பதிவு செய்தீர்களா? ';

  @override
  String get signInLink => 'உள்நுழை';

  @override
  String get couldNotFinishRegistration =>
      'பதிவை முடிக்க முடியவில்லை. விவரங்களைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.';

  @override
  String get registrationSubmitted =>
      'பதிவு சமர்ப்பிக்கப்பட்டது. நீங்கள் ஓட்டும் முன் Admin உங்கள் கணக்கை அனுமதிக்க வேண்டும்.';

  @override
  String get submittingRegistration => 'பதிவு சமர்ப்பிக்கப்படுகிறது';

  @override
  String get uploadingPhotosWait =>
      'உங்கள் புகைப்படங்களைப் பதிவேற்றி ரைடர் சுயவிவரத்தை உருவாக்குகிறது. காத்திருக்கவும்…';

  @override
  String get splashTagline =>
      'அருகில் டெலிவரி செய்யுங்கள். ஒவ்வொரு பயணத்திலும் சம்பாதியுங்கள்.';

  @override
  String get gettingReady => 'தயாராகிறது…';

  @override
  String get photoAccessNeeded => 'புகைப்பட அணுகல் தேவை';

  @override
  String get photoPermissionBody =>
      'பதிவுக்குப் புகைப்படங்களைப் படிக்க Brum Driver க்கு அனுமதி தேவை. Settings ஐத் திறந்து, Permissions ஐத் தட்டி, Photos (அல்லது Files and media) ஐ அனுமதிக்கவும்.';

  @override
  String get cameraAccessNeeded => 'கேமரா அணுகல் தேவை';

  @override
  String get cameraPermissionBody =>
      'பதிவு ஆவணங்களைப் படம் பிடிக்க Brum Driver க்கு கேமரா அணுகல் தேவை. Settings ஐத் திறந்து, Permissions ஐத் தட்டி, Camera ஐ அனுமதிக்கவும்.';

  @override
  String get openSettingsButton => 'Settings ஐத் திற';

  @override
  String get photoAccessRequired =>
      'ஆவணங்களைப் பதிவேற்றப் புகைப்பட அணுகல் தேவை.';

  @override
  String get cameraAccessRequired =>
      'ஆவணங்களைப் படம் பிடிக்க கேமரா அணுகல் தேவை.';

  @override
  String get addPhoto => 'புகைப்படம் சேர்';

  @override
  String get takePhoto => 'புகைப்படம் எடு';

  @override
  String get useYourCamera => 'உங்கள் கேமராவைப் பயன்படுத்தவும்';

  @override
  String get chooseFromGallery => 'கேலரியிலிருந்து தேர்வுசெய்';

  @override
  String get pickExistingImage => 'ஏற்கனவே உள்ள படத்தைத் தேர்வுசெய்';

  @override
  String get photoSelected => 'புகைப்படம் தேர்ந்தெடுக்கப்பட்டது';

  @override
  String get tapToTakeOrChoose =>
      'புகைப்படம் எடுக்க அல்லது கேலரியிலிருந்து தேர்வுசெய்யத் தட்டவும்';

  @override
  String get brumFeesLabel => 'BRUM கட்டணங்கள்';

  @override
  String get cashHoldCaps => 'பணம் நிறுத்தம்';

  @override
  String get nearLimitCaps => 'வரம்பை நெருங்குகிறது';

  @override
  String get toAdminCaps => 'ADMIN க்கு';

  @override
  String get yourKeepCaps => 'உங்களுக்கு';

  @override
  String get owedToAdminCaps => 'ADMIN க்குச் செலுத்த வேண்டியது';

  @override
  String get availableBalanceCaps => 'கிடைக்கும் இருப்பு';

  @override
  String get onlineJobsCaps => 'ONLINE வேலைகள்';

  @override
  String qrNumber(String n) {
    return 'QR $n';
  }

  @override
  String get brumPaymentQrLabel => 'BRUM கட்டண QR குறியீடு';

  @override
  String docsExpiringSoon(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ஆவணங்கள் விரைவில் காலாவதியாகும் — இடையூறு தவிர்க்கப் புதுப்பிக்கவும்.',
      one:
          '1 ஆவணம் விரைவில் காலாவதியாகும் — இடையூறு தவிர்க்கப் புதுப்பிக்கவும்.',
    );
    return '$_temp0';
  }

  @override
  String slideToConfirmLabel(String label) {
    return '$label, உறுதிப்படுத்த நகர்த்தவும்';
  }

  @override
  String todayEarningsSemantics(String amount) {
    return 'இன்றைய வருமானம் $amount. விவரங்களைக் காணத் தட்டவும்';
  }

  @override
  String get nearbyAreaFallback => 'அருகிலுள்ள பகுதி';

  @override
  String peakZoneBusy(String area) {
    return '$area இல் இப்போது நிறைய ஆர்டர்கள்';
  }

  @override
  String moreZones(String count) {
    return ' · மேலும் $count';
  }

  @override
  String kmAwayMore(String km, String more) {
    return '$km கி.மீ. தொலைவில்$more';
  }

  @override
  String kmAwayMoreGoOnline(String km, String more) {
    return '$km கி.மீ. தொலைவில்$more · Online ஆகுங்கள்';
  }

  @override
  String get pushTitleNewDelivery => 'புதிய டெலிவரி கோரிக்கை';

  @override
  String get pushTitleOrderCancelled => 'ஆர்டர் ரத்துசெய்யப்பட்டது';

  @override
  String get pushTitleDeliveryCompleted => 'டெலிவரி முடிந்தது';

  @override
  String get pushTitleEarnings => 'வருமானப் புதுப்பிப்பு';

  @override
  String get pushTitleRideUpdate => 'சவாரி புதுப்பிப்பு';

  @override
  String get pushTitleDocExpiring => 'ஆவணம் விரைவில் காலாவதியாகும்';

  @override
  String get pushTitleDocExpired => 'ஆவணம் காலாவதியானது';

  @override
  String get pushTitleWallet => 'Wallet புதுப்பிப்பு';

  @override
  String get pushTitlePeak => 'அருகில் பரபரப்பான பகுதி';

  @override
  String get pushTitleNewRide => 'புதிய சவாரி கோரிக்கை';

  @override
  String get pushBodyNewDelivery =>
      'புதிய வேலை உள்ளது. ஏற்க செயலியைத் திறக்கவும்.';

  @override
  String pushBodyOrderCancelledId(String orderId) {
    return 'ஆர்டர் $orderId ரத்துசெய்யப்பட்டது.';
  }

  @override
  String get pushBodyOrderCancelled => 'ஒரு ஆர்டர் ரத்துசெய்யப்பட்டது.';

  @override
  String get pushBodyDeliveryCompleted =>
      'அருமை! டெலிவரி முடிந்ததாகக் குறிக்கப்பட்டது.';

  @override
  String pushBodyEarned(String amount) {
    return 'நீங்கள் $amount சம்பாதித்தீர்கள்.';
  }

  @override
  String get pushBodyEarningsCheck =>
      'செயலியில் உங்கள் வருமானத்தைப் பாருங்கள்.';

  @override
  String get pushBodyRideUpdate => 'சவாரி விவரங்களுக்கு செயலியைத் திறக்கவும்.';

  @override
  String get pushBodyDocExpiring =>
      'உங்கள் ஆவணம் ஒன்று விரைவில் காலாவதியாகும். வேலைகளைத் தொடர அதைப் புதுப்பிக்கவும்.';

  @override
  String get pushBodyDocExpired =>
      'ஒரு ஆவணம் காலாவதியானது. இப்போதே புதுப்பிக்கவும் — புதுப்பிக்கும் வரை online ஆக முடியாது.';

  @override
  String get pushBodyWallet =>
      'உங்கள் wallet ஐப் பார்க்க செயலியைத் திறக்கவும்.';

  @override
  String get pushBodyPeak => 'உங்கள் அருகில் நிறைய ஆர்டர்கள். Online ஆகுங்கள்!';

  @override
  String pushPickupLine(String place) {
    return 'எடுப்பு: $place';
  }

  @override
  String get pushBodyNewRide =>
      'ஒரு பயணி காத்திருக்கிறார். ஏற்க செயலியைத் திறக்கவும்.';

  @override
  String get pushBodyUnknown => 'உங்களுக்குப் புதிய அறிவிப்பு உள்ளது.';

  @override
  String get fgsTripTitle => 'Brum Driver — செயலில் உள்ள டெலிவரி';

  @override
  String get fgsTripText =>
      'நேரலைக் கண்காணிப்புக்காக உங்கள் இருப்பிடம் பகிரப்படுகிறது';

  @override
  String get fgsIdleTitle => 'Brum Driver — online';

  @override
  String get fgsIdleText =>
      'அருகிலுள்ள டெலிவரி வாய்ப்புகளுக்காகக் காத்திருக்கிறது';

  @override
  String get authErrInvalidPhone => 'இந்த தொலைபேசி எண் செல்லுபடியாகாது.';

  @override
  String get authErrInvalidOtp =>
      'OTP தவறானது அல்லது காலாவதியானது. மீண்டும் முயலவும்.';

  @override
  String get authErrNotRegistered => 'இன்னும் பதிவு செய்யப்படவில்லை';

  @override
  String get authErrAlreadyRegistered =>
      'இந்த எண் ஏற்கனவே பதிவு செய்யப்பட்டுள்ளது. உள்நுழையவும்.';

  @override
  String get authErrVerificationExpired =>
      'தொலைபேசி சரிபார்ப்பு காலாவதியானது. புதிய OTP கோரவும்.';

  @override
  String get authErrTooManyAttempts =>
      'அதிக முயற்சிகள். சிறிது காத்திருந்து மீண்டும் முயலவும்.';

  @override
  String get authErrSmsSendFailed =>
      'சரிபார்ப்பு SMS அனுப்ப முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get authErrAuthFailed => 'அங்கீகாரம் தோல்வியடைந்தது.';

  @override
  String get authErrUploadDenied =>
      'புகைப்படங்களைப் பதிவேற்ற முடியவில்லை. மீண்டும் முயலவும் அல்லது உதவியைத் தொடர்புகொள்ளவும்.';

  @override
  String get authErrUploadCancelled =>
      'புகைப்படப் பதிவேற்றம் ரத்துசெய்யப்பட்டது. இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get authErrUploadTimeout =>
      'பதிவேற்ற நேரம் முடிந்தது. Wi‑Fi பயன்படுத்தி மீண்டும் முயலவும்.';

  @override
  String get authErrUploadFailed =>
      'புகைப்படங்களைப் பதிவேற்ற முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get authErrPhoneMismatch =>
      'சரிபார்க்கப்பட்ட தொலைபேசி நீங்கள் உள்ளிட்ட எண்ணுடன் பொருந்தவில்லை.';

  @override
  String get authErrPhoneNotVerified =>
      'பதிவு செய்வதற்கு முன் OTP மூலம் தொலைபேசியைச் சரிபார்க்கவும்.';

  @override
  String get authErrSessionMismatch =>
      'மற்றொரு தொலைபேசி அமர்வு செயலில் உள்ளது. வெளியேறி மீண்டும் முயலவும்.';

  @override
  String get authErrVerificationTimeout =>
      'தொலைபேசி சரிபார்ப்பு நேரம் முடிந்தது. இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get authErrSignInFailed =>
      'உள்நுழைவு தோல்வி. புதிய OTP கோரி மீண்டும் முயலவும்.';

  @override
  String get authErrSignInUnavailable =>
      'உள்நுழைவு தற்காலிகமாக கிடைக்கவில்லை. பின்னர் முயலவும்.';

  @override
  String get authErrProfileSaveDenied =>
      'உங்கள் ரைடர் சுயவிவரத்தைச் சேமிக்க முடியவில்லை. மீண்டும் உள்நுழைந்து முயலவும்.';

  @override
  String get authErrProfileSaveFailed =>
      'உங்கள் ரைடர் சுயவிவரத்தைச் சேமிக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get authErrOtpStartFailed =>
      'தொலைபேசி சரிபார்ப்பைத் தொடங்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get authErrOtpCompleteFailed =>
      'தொலைபேசி உள்நுழைவை முடிக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get authErrRegistrationDetailsLost =>
      'உங்கள் பதிவு விவரங்கள் இழக்கப்பட்டன — OTP குறியீட்டை உள்ளிடும்போது பயன்பாடு மீண்டும் தொடங்கினால் இது நிகழலாம். உங்கள் விவரங்களையும் புகைப்படங்களையும் மீண்டும் நிரப்பவும்.';

  @override
  String get valFullNameShort =>
      'உங்கள் முழுப் பெயரை உள்ளிடவும் (குறைந்தது 2 எழுத்துகள்).';

  @override
  String get valPhoneInvalidRegister =>
      'செல்லுபடியான மொபைல் எண்ணை உள்ளிடவும் (எ.கா. 771234567 அல்லது 0771234567).';

  @override
  String get valPhoneInvalidLogin =>
      'செல்லுபடியான மொபைல் எண்ணை உள்ளிடவும் (எ.கா. 771234567).';

  @override
  String get valOtpCodeInvalid => '6 இலக்கக் குறியீட்டை உள்ளிடவும்.';

  @override
  String get valNicInvalid =>
      'செல்லுபடியான NIC ஐ உள்ளிடவும் (9 இலக்கங்கள் + V அல்லது 12 இலக்கங்கள்).';

  @override
  String get valVehicleTypeMissing => 'உங்கள் வாகன வகையைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get valVehicleNumberInvalid => 'செல்லுபடியான வாகன எண்ணை உள்ளிடவும்.';

  @override
  String get valCityMissing => 'உங்கள் நகரத்தை உள்ளிடவும்.';

  @override
  String get valServiceTypesMissing =>
      'நீங்கள் பெற விரும்பும் குறைந்தது ஒரு வேலை வகையைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get valProfilePhotoMissing => 'சுயவிவரப் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valLicenseFrontMissing =>
      'ஓட்டுநர் உரிமத்தின் முன்பக்கப் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valLicenseBackMissing =>
      'ஓட்டுநர் உரிமத்தின் பின்பக்கப் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valVehiclePhotoFront => 'முன்பக்கப் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valVehiclePhotoBack => 'பின்பக்கப் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valVehiclePhotoLeft => 'இடது பக்கப் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valVehiclePhotoRight => 'வலது பக்கப் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valLicenseExpiryMissing =>
      'உரிமம் காலாவதியாகும் தேதியைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get valLicenseExpired => 'உரிமம் காலாவதியாகியிருக்கக் கூடாது.';

  @override
  String get valInsurancePhotoMissing =>
      'உங்கள் காப்பீட்டின் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valInsuranceExpiryMissing =>
      'காப்பீடு காலாவதியாகும் தேதியைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get valInsuranceExpired => 'காப்பீடு காலாவதியாகியிருக்கக் கூடாது.';

  @override
  String get valRevenuePhotoMissing =>
      'உங்கள் வருவாய் உரிமத்தின் புகைப்படத்தைச் சேர்க்கவும்.';

  @override
  String get valRevenueExpiryMissing =>
      'வருவாய் உரிமம் காலாவதியாகும் தேதியைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get valRevenueExpired => 'வருவாய் உரிமம் காலாவதியாகியிருக்கக் கூடாது.';

  @override
  String get vehicleSideFront => 'முன்பக்கம்';

  @override
  String get vehicleSideBack => 'பின்பக்கம்';

  @override
  String get vehicleSideLeft => 'இடது பக்கம்';

  @override
  String get vehicleSideRight => 'வலது பக்கம்';

  @override
  String get vehicleSideFrontHint =>
      'உங்கள் வாகனத்தின் தெளிவான முன்பக்கக் காட்சி';

  @override
  String get vehicleSideBackHint =>
      'உங்கள் வாகனத்தின் தெளிவான பின்பக்கக் காட்சி';

  @override
  String get vehicleSideLeftHint => 'தெளிவான இடது பக்கக் காட்சி';

  @override
  String get vehicleSideRightHint => 'தெளிவான வலது பக்கக் காட்சி';

  @override
  String get statCaptionDeliveries => 'விநியோகங்கள்';

  @override
  String get statCaptionEarnings => 'வருமானம்';

  @override
  String orderItemsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பொருட்கள்',
      one: '1 பொருள்',
    );
    return '$_temp0';
  }

  @override
  String get orderItemsFallback => 'ஆர்டர்';

  @override
  String get docKindDrivingLicense => 'ஓட்டுநர் உரிமம்';

  @override
  String get docKindInsurance => 'காப்பீடு';

  @override
  String get docKindRevenueLicense => 'வருவாய் உரிமம்';

  @override
  String get customerCardTitle => 'பயணி';

  @override
  String get customerCardFallbackName => 'பயணி';

  @override
  String get customerCardPickup => 'ஏற்றும் இடம்';

  @override
  String get customerCardDrop => 'இறக்கும் இடம்';
}
