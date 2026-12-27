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
}
