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

  @override
  String get cancelButton => 'අවලංගු කරන්න';

  @override
  String get tryAgainButton => 'නැවත උත්සාහ කරන්න';

  @override
  String get statusPending => 'පොරොත්තුවෙන්';

  @override
  String get statusPaid => 'ගෙවා ඇත';

  @override
  String get bankLabel => 'බැංකුව';

  @override
  String get accountNumberLabel => 'ගිණුම් අංකය';

  @override
  String get amountLkrLabel => 'මුදල (LKR)';

  @override
  String get enterAmountError => 'මුදලක් ඇතුළත් කරන්න';

  @override
  String get shopMoney => 'කඩ මුදල්';

  @override
  String get earningsWalletLoadError =>
      'Wallet එක පූරණය කළ නොහැකි විය. නැවුම් කිරීමට පහළට අදින්න හෝ නැවත උත්සාහ කරන්න.';

  @override
  String get earningsTitle => 'ඉපැයීම්';

  @override
  String get earningsLedgerTooltip => 'ගනුදෙනු සහ ලෙජරය';

  @override
  String get earningsCreditMismatch =>
      'අවසන් කළ ගමන් මෙහි පෙන්වයි, නමුත් wallet එකට තවම මුදල් බැර වී නැත. මෙය මිනිත්තු කිහිපයකට වඩා පැවතුණොත්, ඇණවුම් අංකය සමඟ support අමතන්න.';

  @override
  String get earningsPerformance => 'කාර්ය සාධනය';

  @override
  String get earningsRecentTrips => 'මෑත ගමන් සහ බෙදාහැරීම්';

  @override
  String get earningsNoTripsInPeriod =>
      'මෙම කාලය තුළ අවසන් කළ බෙදාහැරීම් හෝ ගමන් නැත.';

  @override
  String get periodDaily => 'දෛනික';

  @override
  String get periodWeekly => 'සතිපතා';

  @override
  String get periodMonthly => 'මාසික';

  @override
  String get zeroFeeBadge => '0% ගාස්තු';

  @override
  String get completedTripsLabel => 'අවසන් කළ ගමන්';

  @override
  String get avgPerTripLabel => 'ගමනකට සාමාන්‍යය';

  @override
  String get withdrawalApproved => 'අනුමතයි';

  @override
  String get withdrawalRejectedRefunded => 'ප්‍රතික්ෂේපයි — ආපසු බැර කළා';

  @override
  String get withdrawalsLoadError =>
      'මුදල් ආපසු ගැනීමේ ඉල්ලීම් පූරණය කළ නොහැකි විය.';

  @override
  String get payoutRequestsTitle => 'ගෙවීම් ඉල්ලීම්';

  @override
  String get transactionHistoryTitle => 'ගනුදෙනු ඉතිහාසය';

  @override
  String get transactionsLoadError => 'ගනුදෙනු පූරණය කළ නොහැකි විය.';

  @override
  String get transactionsEmptyTitle => 'තවම ගනුදෙනු නැත';

  @override
  String get transactionsEmptyBody => 'උපයා ගැනීමට බෙදාහැරීම් සම්පූර්ණ කරන්න.';

  @override
  String get statusFailed => 'අසාර්ථකයි';

  @override
  String get statusRejected => 'ප්‍රතික්ෂේපයි';

  @override
  String get statusCancelled => 'අවලංගුයි';

  @override
  String get statusCompleted => 'සම්පූර්ණයි';

  @override
  String get handoverRequestedSnack =>
      'ඉල්ලීම යැව්වා. මුදල් ලැබුණු බව Admin තහවුරු කරන තුරු රැඳී සිටින්න.';

  @override
  String get cashInHandLoadError => 'ඔබ අත ඇති මුදල් පූරණය කළ නොහැකි විය.';

  @override
  String get youOweBrum => 'ඔබ BRUM වෙත ගෙවිය යුතුය';

  @override
  String get cashOverLimitHeld =>
      'සීමාව ඉක්මවා ඇත. Admin ඔබේ භාරදීම තහවුරු කරන තුරු නව ගමන් හෝ බෙදාහැරීම් නැත.';

  @override
  String cashInHandAmount(String amount) {
    return 'අත ඇති මුදල් $amount.';
  }

  @override
  String cashInHandAmountWithLimit(String amount) {
    return 'අත ඇති මුදල් $amount. සීමාවක් ඉක්මවූ විට නව jobs නතර වේ.';
  }

  @override
  String handoverCashButtonAmount(String amount) {
    return 'මුදල් භාර දෙන්න · $amount';
  }

  @override
  String get handoverCashButton => 'මුදල් භාර දෙන්න';

  @override
  String get foodDeliveriesLabel => 'ආහාර බෙදාහැරීම්';

  @override
  String get ridesLabel => 'ගමන්';

  @override
  String creditBadge(String amount) {
    return '+$amount බැර';
  }

  @override
  String creditFromOverDeposit(String amount) {
    return 'පෙර වැඩිපුර තැන්පතුවකින් ඔබට $amount බැරක් ඇත — එය ඊළඟට ගෙවිය යුතු මුදලින් අඩු කෙරේ.';
  }

  @override
  String waitingAdminConfirmAmount(String amount) {
    return '$amount Admin තහවුරු කරන තුරු රැඳී සිටී.';
  }

  @override
  String get handoverAmountHeading => 'ඔබ ගෙන එන මුදල';

  @override
  String handoverLowerHintMin(String amount) {
    return 'දැන් සම්පූර්ණ මුදල භාර දිය නොහැකි නම් මෙය අඩු කරන්න — ඉතිරිය ඊළඟ වරට හිඟ ලෙස පවතී. ඔබේ පැරණිම job එක ආවරණය කිරීමට අවම වශයෙන් $amount විය යුතුය.';
  }

  @override
  String get handoverLowerHint =>
      'දැන් සම්පූර්ණ මුදල භාර දිය නොහැකි නම් මෙය අඩු කරන්න — ඉතිරිය ඊළඟ වරට හිඟ ලෙස පවතී.';

  @override
  String handoverMinError(String amount) {
    return 'ඔබේ පැරණිම job එක ආවරණය කිරීමට අවම වශයෙන් $amount ඇතුළත් කරන්න';
  }

  @override
  String handoverOverpayNote(String amount) {
    return 'ගෙවිය යුතු මුදලට වඩා ගෙන එනවාද (උදා. සියයට වට කළ මුදල් පමණක් ගන්නා බැංකු තැන්පතු යන්ත්‍රයක් සඳහා)? අතිරේක $amount ඊළඟ වර ගෙවිය යුතු මුදලට බැර කෙරේ.';
  }

  @override
  String get depositToBrum => 'නැතහොත් එය BRUM වෙත තැන්පත් කරන්න';

  @override
  String get referencePhotoOptional => 'යොමු ඡායාරූපය (අත්‍යවශ්‍ය නැත)';

  @override
  String get referencePhotoHint => 'උදා. බැංකු තැන්පතු රිසිට්පත';

  @override
  String get handoverOutstandingNote =>
      'Admin එය ලැබුණු බව තහවුරු කරන තුරු මෙය හිඟ ලෙස පවතී.';

  @override
  String get requestConfirmButton => 'තහවුරු කිරීම ඉල්ලන්න';

  @override
  String get handoverDialogTitle => 'මුදල් භාර දෙනවාද?';

  @override
  String get handoverDialogSubtitle => 'ඔබ මෙය ගෙන එන බව Admin ට දන්වයි';

  @override
  String get youKeepLabel => 'ඔබට ඉතිරි වන්නේ';

  @override
  String get jobsPausedHandoverTitle => 'Jobs නතර කර ඇත · භාරදීම අවශ්‍යයි';

  @override
  String handToAdminAmount(String amount) {
    return 'ගමන් නැවත ආරම්භ කිරීමට $amount admin වෙත භාර දෙන්න.';
  }

  @override
  String get handToAdminGeneric =>
      'ගමන් නැවත ආරම්භ කිරීමට එකතු කළ මුදල් admin වෙත භාර දෙන්න.';

  @override
  String get jobsPausedPaymentTitle => 'Jobs නතර කර ඇත · ගෙවීම තහවුරු කර නැත';

  @override
  String get tapToConfirmLastRidePayment =>
      'ඔබේ අවසාන ගමනේ ගෙවීම තහවුරු කිරීමට ඔබන්න.';

  @override
  String get last7Days => 'පසුගිය දින 7';

  @override
  String chartTooltip(String day, String amount, String trips) {
    return '$day\n$amount\nගමන් $trips';
  }

  @override
  String get todayLabel => 'අද';

  @override
  String get thisWeekLabel => 'මෙම සතිය';

  @override
  String get avgPerTripShort => 'සාමාන්‍යය / ගමන';

  @override
  String get wowGrowth => 'සතියෙන් සතියට වර්ධනය';

  @override
  String get vsLastWeek => 'පසුගිය සතියට සාපේක්ෂව';

  @override
  String get lifetimeEarned => 'මුළු ඉපැයීම';

  @override
  String get pendingPayout => 'පොරොත්තු ගෙවීම';

  @override
  String get withdrawButton => 'මුදල් ගන්න';

  @override
  String get ledgerButton => 'ලෙජරය';

  @override
  String get withdrawalSubmitted => 'මුදල් ආපසු ගැනීමේ ඉල්ලීම යැව්වා.';

  @override
  String get requestWithdrawalTitle => 'මුදල් ආපසු ගැනීම ඉල්ලන්න';

  @override
  String withdrawAvailableMin(String available, String min) {
    return 'ලබා ගත හැකි: $available · අවම $min';
  }

  @override
  String get mobileLabel => 'ජංගම';

  @override
  String withdrawMinError(String amount) {
    return 'අවම $amount';
  }

  @override
  String get exceedsBalanceError => 'ලබා ගත හැකි ශේෂය ඉක්මවයි';

  @override
  String get mobileNumberLabel => 'ජංගම අංකය';

  @override
  String get enterPayoutDetailsError => 'ගෙවීම් විස්තර ඇතුළත් කරන්න';

  @override
  String get submitRequestButton => 'ඉල්ලීම යවන්න';

  @override
  String get qrReferenceOrPhotoError =>
      'යොමු අංකය ටයිප් කරන්න හෝ ගෙවීමේ ඡායාරූපයක් ගන්න.';

  @override
  String get qrReferenceTooShort => 'එම යොමු අංකය ඉතා කෙටියි.';

  @override
  String get customerPays => 'පාරිභෝගිකයා ගෙවන්නේ';

  @override
  String get qrLoadError =>
      'QR පූරණය කළ නොහැකි විය. ඔබේ සම්බන්ධතාවය පරීක්ෂා කරන්න.';

  @override
  String get afterCustomerPays => 'පාරිභෝගිකයා ගෙවූ පසු';

  @override
  String get qrReferenceInstructions =>
      'පාරිභෝගිකයාගේ බැංකු app එකේ යොමු අංකය ටයිප් කරන්න, නැතහොත් එහි ඡායාරූපයක් ගන්න.';

  @override
  String get referenceNumberLabel => 'යොමු අංකය';

  @override
  String get paymentPhotoLabel => 'ගෙවීමේ ඡායාරූපය';

  @override
  String get paymentPhotoHint => 'පාරිභෝගිකයාගේ ගෙවීම් තිරය හෝ රිසිට්පත';

  @override
  String get sendForChecking => 'පරීක්ෂාවට යවන්න';

  @override
  String get qrCheckingNote =>
      'BRUM බැංකු ගිණුම පරීක්ෂා කර, ඔබේ කොටස wallet එකට එකතු කරයි. මේ අතරතුර ඔබට වෙනත් ගමන් ගත හැක.';

  @override
  String get qrNotSetUp => 'BRUM තවම QR සකසා නැත. මෙම ගමනට මුදලින් අයකර ගන්න.';

  @override
  String get qrLoadErrorShort =>
      'QR පූරණය කළ නොහැකි විය.\nසම්බන්ධතාවය පරීක්ෂා කරන්න.';

  @override
  String get bankDetailsLoadError =>
      'බැංකු විස්තර පූරණය කළ නොහැකි විය. ඔබේ සම්බන්ධතාවය පරීක්ෂා කරන්න.';

  @override
  String get bankDetailsUnavailable => 'බැංකු විස්තර තවම නැත. BRUM අමතන්න.';

  @override
  String get accountNumberCopied => 'ගිණුම් අංකය පිටපත් කළා.';

  @override
  String get accountNameLabel => 'ගිණුමේ නම';

  @override
  String get copyButton => 'පිටපත් කරන්න';

  @override
  String get branchLabel => 'ශාඛාව';

  @override
  String get phaseToStore => 'කඩය වෙත';

  @override
  String get phaseAtStore => 'කඩයේ';

  @override
  String get phaseDelivering => 'බෙදා හරිමින්';

  @override
  String get phaseAtCustomer => 'පාරිභෝගිකයා ළඟ';

  @override
  String get couldNotOpenMaps => 'Google Maps විවෘත කළ නොහැකි විය';

  @override
  String get shopPhoneUnavailable => 'කඩයේ දුරකථන අංකය නැත';

  @override
  String get couldNotOpenDialer => 'දුරකථන ඩයලරය විවෘත කළ නොහැකි විය';

  @override
  String get productsLabel => 'භාණ්ඩ';

  @override
  String get deliveryLabel => 'බෙදාහැරීම';

  @override
  String get serviceChargeLabel => 'සේවා ගාස්තුව';

  @override
  String get collectFromCustomer => 'පාරිභෝගිකයාගෙන් අයකර ගන්න';

  @override
  String tripKmDeliveryFee(String km, String fee) {
    return 'ගමන කි.මී. $km · බෙදාහැරීම $fee';
  }

  @override
  String collectProductsPlusDelivery(String amount) {
    return 'භාණ්ඩ $amount + බෙදාහැරීම';
  }

  @override
  String collectProductsPlusDeliveryService(String amount) {
    return 'භාණ්ඩ $amount + බෙදාහැරීම + සේවා ගාස්තුව';
  }

  @override
  String get productsPaidDeliveryOnly =>
      'භාණ්ඩ දැනටමත් ගෙවා ඇත — බෙදාහැරීම පමණි';

  @override
  String get productsPaidDeliveryService =>
      'භාණ්ඩ දැනටමත් ගෙවා ඇත — බෙදාහැරීම + සේවා ගාස්තුව';

  @override
  String includesServiceCharge(String amount) {
    return 'සේවා ගාස්තුව $amount ඇතුළත්';
  }

  @override
  String get askCustomerSmsCode =>
      'SMS එකෙන් ලැබුණු ඉලක්කම් 4 කේතය පාරිභෝගිකයාගෙන් අසන්න';

  @override
  String get confirmDelivered => 'බාර දුන් බව තහවුරු කරන්න';

  @override
  String get customerLabel => 'පාරිභෝගිකයා';

  @override
  String get backButton => 'ආපසු';

  @override
  String get refreshOrderStatus => 'ඇණවුමේ තත්ත්වය යාවත්කාලීන කරන්න';

  @override
  String get notAtDropoffYet => 'ඔබ තවම බාර දෙන ස්ථානයේ සිටින බවක් නොපෙනේ.';

  @override
  String get cashConfirmedHandOver =>
      'මුදල් තහවුරුයි. අවසන් කිරීමට ඇණවුම භාර දෙන්න.';

  @override
  String get confirmCashFirst =>
      'පළමුව මුදල් තහවුරු කර, පසුව ඇණවුම බාර දුන් බව සලකුණු කරන්න.';

  @override
  String get confirmHandedToCustomer =>
      'ඔබ ඇණවුම පාරිභෝගිකයාට භාර දුන් බව තහවුරු කරන්න.';

  @override
  String get markDeliveredTitle => 'බාර දුන් බව සලකුණු කරනවාද?';

  @override
  String get paidOnlineNoCash => 'ඔන්ලයින් ගෙවා ඇත — අයකර ගත යුතු මුදල් නැත';

  @override
  String get collectCashThenHandOver => 'මුදල් අයකර ගෙන, පසුව භාර දෙන්න';

  @override
  String get collectFromCustomerCaps => 'පාරිභෝගිකයාගෙන් අයකර ගන්න';

  @override
  String get alreadyPaidDoNotCollect =>
      'දැනටමත් ඔන්ලයින් ගෙවා ඇත. කිසිදු මුදලක් අයකර නොගන්න.';

  @override
  String get nothingToCollect => 'මෙම ඇණවුමට අයකර ගත යුතු කිසිවක් නැත.';

  @override
  String get paymentReceived => 'ගෙවීම ලැබුණා';

  @override
  String confirmAmountReceived(String amount) {
    return '$amount ලැබුණු බව තහවුරු කරන්න';
  }

  @override
  String get youMarker => 'ඔබ';

  @override
  String stopNumber(String n) {
    return 'නැවතුම $n';
  }

  @override
  String get phaseToCustomer => 'පාරිභෝගිකයා වෙත';

  @override
  String get callShopTooltip => 'කඩයට අමතන්න';

  @override
  String get navigateToStoreTooltip => 'කඩයට මඟ පෙන්වන්න';

  @override
  String get openMapsTooltip => 'Maps විවෘත කරන්න';

  @override
  String tripKmFee(String km, String fee) {
    return 'ගමන කි.මී. $km · ගාස්තුව $fee';
  }

  @override
  String get deliveryFeeProductsPaid => 'බෙදාහැරීමේ ගාස්තුව · භාණ්ඩ ගෙවා ඇත';

  @override
  String deliveryAmount(String amount) {
    return 'බෙදාහැරීම $amount';
  }

  @override
  String collectAmount(String amount) {
    return '$amount අයකර ගන්න';
  }

  @override
  String get paidOnlineNothingToCollect =>
      'ඔන්ලයින් ගෙවා ඇත — අයකර ගත යුතු කිසිවක් නැත';

  @override
  String get stepStore => '1 · කඩය';

  @override
  String get stepCustomer => '2 · පාරිභෝගිකයා';

  @override
  String get pickedUpButton => 'රැගෙන ගියා';

  @override
  String get deliveredButton => 'බාර දුන්නා';

  @override
  String get stopGeneric => 'නැවතුම';

  @override
  String get phaseToPickup => 'පිකප් ස්ථානයට';

  @override
  String get phaseAtPickup => 'පිකප් ස්ථානයේ';

  @override
  String get phaseToStop1 => 'නැවතුම 1 වෙත';

  @override
  String get phaseAtStop1 => 'නැවතුම 1 හි';

  @override
  String get phaseToStop2 => 'නැවතුම 2 වෙත';

  @override
  String get phaseAtStop2 => 'නැවතුම 2 හි';

  @override
  String get phaseOnTrip => 'ගමනේ';

  @override
  String get phaseAtDropoff => 'බාර දෙන ස්ථානයේ';

  @override
  String get enterStartPinTitle => 'ආරම්භක PIN එක ඇතුළත් කරන්න';

  @override
  String get enterStartPinMessage =>
      'පාරිභෝගිකයාගේ BRUM app එකේ පෙන්වන ඉලක්කම් 4 ආරම්භක PIN එක ඔවුන්ගෙන් අසන්න.';

  @override
  String get startTripButton => 'ගමන අරඹන්න';

  @override
  String get locationUnavailableRetry =>
      'ඔබේ වත්මන් ස්ථානය ලබා ගත නොහැකි විය. නැවත උත්සාහ කරන්න.';

  @override
  String get couldNotCompleteTrip => 'ගමන අවසන් කළ නොහැකි විය.';

  @override
  String get enterDropoffPinTitle => 'බාර දෙන ස්ථානයේ PIN එක ඇතුළත් කරන්න';

  @override
  String get enterDropoffPinMessage =>
      'ඔබ සලකුණු කළ බාර දෙන ස්ථානයෙන් ඈතින් සිටී. මෙම ගමන අවසන් කිරීමට මගියාගේ ගමන් තිරයේ පෙන්වන PIN එක ඔවුන්ගෙන් අසන්න.';

  @override
  String get completeRideButton => 'ගමන අවසන් කරන්න';

  @override
  String get qrSentChecking => 'යැව්වා. BRUM ගෙවීම පරීක්ෂා කරමින් සිටී.';

  @override
  String get cancelRideTitle => 'මෙම ගමන අවලංගු කරනවාද?';

  @override
  String get cancelRideMessage => 'මගියාට දැනුම් දෙන අතර ගමන අවසන් වේ.';

  @override
  String get cancelRideButton => 'ගමන අවලංගු කරන්න';

  @override
  String get keepButton => 'තබා ගන්න';

  @override
  String get rideWasCancelled => 'මෙම ගමන අවලංගු කළා';

  @override
  String get passengerCancelledRide =>
      'මගියා මෙම ගමන අවලංගු කළා. මෙහි තවත් කළ යුතු දෙයක් නැත.';

  @override
  String get backToRides => 'ගමන් වෙත ආපසු';

  @override
  String get rideDetailsTitle => 'ගමනේ විස්තර';

  @override
  String waitingAtStopN(String n) {
    return 'නැවතුම $n හි රැඳී සිටී';
  }

  @override
  String get midRideWait => 'ගමන අතරතුර රැඳීම';

  @override
  String get phaseToDropoff => 'බාර දෙන ස්ථානයට';

  @override
  String continueFromStopN(String n) {
    return 'නැවතුම $n සිට ඉදිරියට';
  }

  @override
  String get resumeTrip => 'ගමන නැවත අරඹන්න';

  @override
  String get arrivedButton => 'ළඟා වුණා';

  @override
  String get arrivedAtStop1 => 'නැවතුම 1 ට ළඟා වුණා';

  @override
  String get arrivedAtStop2 => 'නැවතුම 2 ට ළඟා වුණා';

  @override
  String get completeButton => 'අවසන් කරන්න';

  @override
  String get pickupTitle => 'පිකප්';

  @override
  String get dropoffTitle => 'බාර දීම';

  @override
  String get callPassenger => 'මගියාට අමතන්න';

  @override
  String get onlinePaymentAfterRide =>
      'ඔන්ලයින් ගෙවීම — ගමනෙන් පසු අයකෙරේ, දැන් මුදල් නැත';

  @override
  String passengerPaysQrAtEnd(String amount) {
    return 'මගියා අවසානයේ $amount QR මඟින් ගෙවයි';
  }

  @override
  String collectCashFromPassenger(String amount) {
    return 'මගියාගෙන් මුදල් $amount අයකර ගන්න';
  }

  @override
  String get waitPauseTrip => 'රැඳී සිටින්න / ගමන නවත්වන්න';

  @override
  String get waitingAtStop => 'නැවතුමේ රැඳී සිටී';

  @override
  String get waitingTimerActive => 'රැඳීමේ කාල ගණකය ක්‍රියාත්මකයි';

  @override
  String get midRideWaitingRecorded => 'ගමන අතරතුර රැඳීම සටහන් කළා';

  @override
  String get tooManyWrongPins =>
      'වැරදි PIN ඕනෑවට වඩා. මිනිත්තු 2 කින් නැවත උත්සාහ කරන්න.';

  @override
  String get wrongPin =>
      'වැරදි PIN. ඔවුන්ගේ BRUM app එක පරීක්ෂා කරන්නැයි මගියාගෙන් ඉල්ලන්න.';

  @override
  String get enterStartPinPrompt => 'ඉලක්කම් 4 ආරම්භක PIN එක ඇතුළත් කරන්න';

  @override
  String get startPinHelp =>
      'මගියාගේ BRUM app එකේ ඇති PIN එක ඔවුන්ගෙන් අසන්න. එය ගැළපුණු විට ගමන ආරම්භ වේ.';

  @override
  String get rideStatusSearching => 'රයිඩර් කෙනෙක් සොයමින්';

  @override
  String get rideStatusHeadToPickup => 'පිකප් ස්ථානයට යන්න';

  @override
  String get rideStatusArrived => 'පිකප් ස්ථානයට ළඟා විය';

  @override
  String get rideStatusInProgress => 'ගමන සිදුවෙමින්';

  @override
  String get passengerRidesTitle => 'මගී ගමන්';

  @override
  String get qrPaymentRejected => 'QR ගෙවීම ප්‍රතික්ෂේප කළා';

  @override
  String get confirmPaymentStatus => 'ගෙවීම තහවුරු කරන්න';

  @override
  String get qrPaymentBeingChecked => 'QR ගෙවීම පරීක්ෂා කරමින්';

  @override
  String get notPaidReported => 'ගෙවා නැත · වාර්තා කළා';

  @override
  String get noPassengerRides => 'දැනට ඔබේ වාහනයට මගී ගමන් නැත.';

  @override
  String get busyOnAnotherJob => 'වෙනත් job එකක යෙදී සිටී';

  @override
  String get acceptRide => 'ගමන පිළිගන්න';

  @override
  String get rideAccepted => 'ගමන පිළිගත්තා.';

  @override
  String vehicleDistanceChip(String vehicle, String km) {
    return '$vehicle · කි.මී. $km';
  }

  @override
  String get collectCash => 'මුදල් අයකර ගන්න';

  @override
  String get estFareCaps => 'ඇස්තමේන්තු ගාස්තුව';

  @override
  String get cashInHandTitle => 'ඔබට අතට මුදල් ලැබුණාද?';

  @override
  String get cashInHandMessage =>
      'පාරිභෝගිකයා QR මඟින් ගෙව්වා නම්, මෙය ඔබන්න එපා. QR ගෙවීම අවලංගු වන අතර මෙම මුදල ඔබ BRUM වෙනුවෙන් තබා ගන්නා මුදල් ලෙස ගණන් වේ.';

  @override
  String get yesIHaveCash => 'ඔව්, මා ළඟ මුදල් ඇත';

  @override
  String get goBackButton => 'ආපසු යන්න';

  @override
  String get customerDidntPayTitle => 'පාරිභෝගිකයා ගෙව්වේ නැද්ද?';

  @override
  String get customerDidntPayMessage =>
      'BRUM වෙත දැනුම් දෙන අතර ඔබට නව jobs ගත හැක. පාරිභෝගිකයා පසුව ගෙව්වොත් මිස ඔබේ wallet එකට කිසිවක් එකතු නොවේ.';

  @override
  String get reportButton => 'වාර්තා කරන්න';

  @override
  String get rideCompletedTitle => 'ගමන අවසන්';

  @override
  String includesLongerDropoff(String amount) {
    return 'දිගු බාර දීම සඳහා $amount ඇතුළත්';
  }

  @override
  String includesWaiting(String amount, int mins) {
    return 'මිනිත්තු $mins ක රැඳීම සඳහා $amount ඇතුළත්';
  }

  @override
  String kmValue(String km) {
    return 'කි.මී. $km';
  }

  @override
  String get doneButton => 'හරි';

  @override
  String amountQrConfirmed(String amount) {
    return '$amount QR ගෙවීම තහවුරුයි';
  }

  @override
  String amountCashConfirmed(String amount) {
    return '$amount මුදල් ගෙවීම තහවුරුයි';
  }

  @override
  String amountPaidOnline(String amount) {
    return '$amount ඔන්ලයින් ගෙවා ඇත';
  }

  @override
  String get qrCheckingWait =>
      'BRUM QR ගෙවීම පරීක්ෂා කරමින් සිටී. එය තහවුරු වූ විට මෙම තිරය ඉබේම වෙනස් වන අතර, පසුව ඔබට නව jobs ගත හැක.';

  @override
  String get cashReceived => 'මුදල් ලැබුණා';

  @override
  String get paymentRefunded => 'මෙම ගෙවීම ආපසු ගෙව්වා.';

  @override
  String get reportedUnpaid =>
      'පාරිභෝගිකයා ගෙව්වේ නැති බව ඔබ වාර්තා කළා. BRUM පසු විපරම් කරයි.';

  @override
  String qrRejectedWithReason(String reason) {
    return 'QR ගෙවීම ප්‍රතික්ෂේප කළා: $reason';
  }

  @override
  String get paymentNotConfirmedYet => 'ගෙවීම තවම තහවුරු කර නැත.';

  @override
  String get customerPaysOnlineNow =>
      'පාරිභෝගිකයා දැන් ඔන්ලයින් ගෙවයි. අයකර ගත යුතු මුදල් නැත.';

  @override
  String get customerDidntPay => 'පාරිභෝගිකයා ගෙව්වේ නැත';

  @override
  String planActivatedWithWallet(String plan) {
    return '$plan wallet ශේෂයෙන් සක්‍රිය කළා!';
  }

  @override
  String get bankSlipSubmitted =>
      'බැංකු රිසිට්පත යැව්වා! Admin එය තහවුරු කර ඔබේ සැලැස්ම සක්‍රිය කරයි.';

  @override
  String get payherePending =>
      'PayHere හි ගෙවීම තවම පොරොත්තුවෙන්. බ්‍රවුසරයේ ගෙවීම සම්පූර්ණ කරන්න.';

  @override
  String get subscriptionActivated => 'සැලැස්ම සක්‍රියයි!';

  @override
  String subscriptionActiveBody(String plan, String remaining) {
    return 'ඔබේ $plan දැන් සක්‍රියයි ($remaining). ඔබට online ගොස් 0% කොමිස් අඩු කිරීම් සමඟ අසීමිත ගමන් සහ බෙදාහැරීම් භාර ගත හැක!';
  }

  @override
  String get goOnlineStartRiding => 'Online ගොස් ගමන් අරඹන්න';

  @override
  String get returnToDashboard => 'Dashboard වෙත ආපසු';

  @override
  String get riderSubscriptionsTitle => 'රයිඩර් සැලසුම්';

  @override
  String get retryButton => 'නැවත උත්සාහ කරන්න';

  @override
  String get noPlansAvailable => 'දැනට සැලසුම් නැත.';

  @override
  String get refreshStatusTooltip => 'තත්ත්වය යාවත්කාලීන කරන්න';

  @override
  String getPlanForPrice(String plan, String price) {
    return '$plan ලබා ගන්න — $price';
  }

  @override
  String get payhereCheckoutNote => 'සංකේතිත PayHere ගෙවීම · 0% වේදිකා කොමිස්';

  @override
  String get paymentInProgress => 'ගෙවීම සිදුවෙමින්';

  @override
  String get cancelWaitTooltip => 'රැඳීම අවලංගු කරන්න';

  @override
  String get completePayherePayment =>
      'PayHere හි ඔබේ ගෙවීම සම්පූර්ණ කරන්න. අවසන් වූ පසු, ඔබේ සැලැස්ම ස්වයංක්‍රීයව සක්‍රිය වේ.';

  @override
  String get checkStatusButton => 'තත්ත්වය පරීක්ෂා කරන්න';

  @override
  String get bankTransferUnderReview => 'බැංකු මාරුව පරීක්ෂාවේ';

  @override
  String depositSlipAwaiting(String plan, String amount) {
    return '$plan ($amount) සඳහා ඔබේ තැන්පතු රිසිට්පත Admin අනුමැතිය බලාපොරොත්තුවෙන්.';
  }

  @override
  String get subscriptionWord => 'සැලැස්ම';

  @override
  String get zeroCommissionCaps => '0% කොමිස්';

  @override
  String get keepEveryFare => 'සෑම ගාස්තුවකින්ම 100% ඔබට';

  @override
  String get zeroPlatformCuts =>
      'ගමන් සහ බෙදාහැරීම් සඳහා වේදිකා අඩු කිරීම් නැත.';

  @override
  String get zeroCut => '0% අඩු කිරීම';

  @override
  String get unlimitedJobs => 'අසීමිත Jobs';

  @override
  String get instantPerk => 'ක්ෂණික';

  @override
  String get selectAPlan => 'සැලැස්මක් තෝරන්න';

  @override
  String get allPlansZeroCut => 'සියලු සැලසුම්වල 0% අඩු කිරීම ඇතුළත්';

  @override
  String trialActiveNote(String remaining) {
    return 'ඔබේ දින 3 නොමිලේ අත්හදා බැලීම දැනට සක්‍රියයි ($remaining). එය අවසන් වූ පසු නව සැලැස්මක් තෝරා ගත හැක.';
  }

  @override
  String planActiveNote(String plan, String remaining) {
    return 'ඔබේ $plan දැනට සක්‍රියයි ($remaining). එය කල් ඉකුත් වූ පසු නව සැලැස්මක් තෝරා ගත හැක.';
  }

  @override
  String get freeTrial3Day => 'දින 3 නොමිලේ අත්හදා බැලීම';

  @override
  String get unlimitedRidesZeroCommission => 'අසීමිත ගමන් සහ 0% කොමිස්';

  @override
  String get expiringSoon => 'ඉක්මනින් කල් ඉකුත් වේ';

  @override
  String get activeBadge => 'සක්‍රියයි';

  @override
  String get countdownDays => 'දින';

  @override
  String get countdownHours => 'පැය';

  @override
  String get countdownMins => 'මිනි.';

  @override
  String get countdownSecs => 'තත්.';

  @override
  String validUntil(String date) {
    return '$date දක්වා වලංගුයි';
  }

  @override
  String get extendButton => 'දිගු කරන්න';

  @override
  String get subscriptionExpired => 'සැලැස්ම කල් ඉකුත් විය';

  @override
  String get noActiveSubscription => 'සක්‍රිය සැලැස්මක් නැත';

  @override
  String get payPerRideNote =>
      'ඔබ ගමනකට ගෙවීමේ ක්‍රමයේ සිටී. සැලැස්මක් අත්‍යවශ්‍ය නැත.';

  @override
  String get expiredBadge => 'කල් ඉකුත්';

  @override
  String get inactiveBadge => 'අක්‍රියයි';

  @override
  String get planOptionalExplainer =>
      'ඔබට සැලැස්මක් නොමැතිව online ගොස් එක් job එකකට BRUM ගාස්තුවක් ගෙවිය හැක. දින 1, 7, 14 හෝ 30 සැලැස්මක් සමඟ job එකකට ගාස්තුවක් නැත.';

  @override
  String get chooseSubscriptionPlan => 'සැලැස්මක් තෝරන්න';

  @override
  String get attachDepositSlip =>
      'කරුණාකර ඔබේ බැංකු තැන්පතු රිසිට්පතේ ඡායාරූපය අමුණන්න.';

  @override
  String get mustBeSignedIn => 'ඔබ පුරනය වී සිටිය යුතුය.';

  @override
  String get bankTransferTitle => 'බැංකු මාරුව';

  @override
  String get bankTransferInstructions =>
      'නිවැරදි මුදල පහත අපගේ බැංකු ගිණුමට තැන්පත් කරන්න හෝ මාරු කරන්න, පසුව රිසිට්පත උඩුගත කරන්න.';

  @override
  String get brumOfficialAccount => 'BRUM නිල ගිණුම';

  @override
  String get totalPayable => 'ගෙවිය යුතු මුළු මුදල';

  @override
  String get depositReferenceLabel => 'තැන්පතු යොමුව / සටහන (අත්‍යවශ්‍ය නැත)';

  @override
  String get depositReferenceHint => 'උදා. ඔබේ දුරකථන අංකය හෝ තැන්පතු යොමුව';

  @override
  String get uploadDepositSlip => 'තැන්පතු රිසිට්පත උඩුගත කරන්න *';

  @override
  String get depositReceiptSlip => 'තැන්පතු රිසිට්පත';

  @override
  String get depositReceiptHint =>
      'බැංකු රිසිට්පතේ හෝ CDM මාරු රිසිට්පතේ ඡායාරූපය';

  @override
  String get adminWillVerifySlip =>
      'Admin ඔබේ රිසිට්පත තහවුරු කර ඉක්මනින් සැලැස්ම සක්‍රිය කරයි.';

  @override
  String get submitSlip => 'රිසිට්පත යවන්න';

  @override
  String get feePlanActive => 'සැලැස්ම සක්‍රියයි · BRUM ගාස්තුවක් නැත';

  @override
  String feeRateOfDelivery(String rate) {
    return 'BRUM ගාස්තුව: බෙදාහැරීමේ ගාස්තුවෙන් $rate';
  }

  @override
  String feeRateOfFare(String rate) {
    return 'BRUM ගාස්තුව: ගමන් ගාස්තුවෙන් $rate';
  }

  @override
  String feeRate(String rate) {
    return 'BRUM ගාස්තුව: $rate';
  }

  @override
  String feeYouKeep(String amount) {
    return 'ඔබට ඉතිරි $amount';
  }

  @override
  String feeHandOver(String fee, String rate, String keep) {
    return '$fee$rate BRUM වෙත භාර දෙන්න · $keep';
  }

  @override
  String feeCharged(String fee, String rate, String keep) {
    return 'BRUM ගාස්තුව $fee$rate · $keep';
  }

  @override
  String get duration24h => 'පැය 24 • අසීමිත jobs';

  @override
  String get duration1w => 'සති 1 • අසීමිත jobs';

  @override
  String get duration2w => 'සති 2 • අසීමිත jobs';

  @override
  String get duration1m => 'මාස 1 • අසීමිත jobs';

  @override
  String durationDays(String days) {
    return 'දින $days • අසීමිත jobs';
  }

  @override
  String savePercent(String pct) {
    return '$pct% ඉතිරි';
  }

  @override
  String get bestValueBadge => 'හොඳම වටිනාකම';

  @override
  String get popularBadge => 'ජනප්‍රිය';

  @override
  String get activeCaps => 'සක්‍රියයි';

  @override
  String perDayPrice(String amount) {
    return '$amount/දිනකට';
  }

  @override
  String get pass24h => 'පැය 24 පාස්';

  @override
  String get choosePayment => 'ගෙවීම තෝරන්න';

  @override
  String get selectHowToPay => 'ඔබේ සැලැස්ම සඳහා ගෙවීමට කැමති ක්‍රමය තෝරන්න.';

  @override
  String get walletBalance => 'Wallet ශේෂය';

  @override
  String walletAvailableInstant(String amount) {
    return 'ලබා ගත හැකි: $amount · එක් ස්පර්ශයකින්';
  }

  @override
  String walletInsufficient(String amount) {
    return 'ශේෂය ප්‍රමාණවත් නැත ($amount)';
  }

  @override
  String get instantTag => 'ක්ෂණික';

  @override
  String get cardPaymentOnline => 'කාඩ්පත් ගෙවීම (ඔන්ලයින්)';

  @override
  String get cardPaymentSubtitle => 'Visa, Mastercard, Genie, eZ Cash · ක්ෂණික';

  @override
  String get bankTransferCdm => 'බැංකු මාරුව / CDM';

  @override
  String get bankTransferSubtitle =>
      'බැංකුවට තැන්පත් කර රිසිට්පත උඩුගත කරන්න · Admin තහවුරු කරයි';

  @override
  String get slipUploadTag => 'රිසිට්පත උඩුගත කිරීම';

  @override
  String get statusReadyForPickup => 'ලබා ගැනීමට සූදානම්';

  @override
  String get statusOnTheWay => 'මඟදී';

  @override
  String get statusAccepted => 'භාර ගත්තා';

  @override
  String get statusAssigned => 'පවරා ඇත';

  @override
  String get jobsTitle => 'රැකියා';

  @override
  String get tripHistoryTooltip => 'බෙදාහැරීම් ඉතිහාසය';

  @override
  String get approvalPending => 'අනුමැතිය පොරොත්තුවෙන්';

  @override
  String get adminMustApprove =>
      'jobs ගැනීමට පෙර Admin ඔබේ පැතිකඩ අනුමත කළ යුතුය.';

  @override
  String get openDeliveries => 'විවෘත බෙදාහැරීම්';

  @override
  String get liveLabel => 'සජීවී';

  @override
  String get offlineLabel => 'Offline';

  @override
  String get onlineLabel => 'Online';

  @override
  String get myDeliveries => 'මගේ බෙදාහැරීම්';

  @override
  String get viewAllButton => 'සියල්ල බලන්න';

  @override
  String get couldNotLoadDeliveries =>
      'බෙදාහැරීම් පූරණය කළ නොහැක. යාවත්කාලීන කිරීමට පහළට අදින්න.';

  @override
  String get filterAllJobs => 'සියලු Jobs';

  @override
  String get filterDeliveries => 'බෙදාහැරීම්';

  @override
  String get filterPassengerRides => 'මගී ගමන්';

  @override
  String get youAreOffline => 'ඔබ දැනට offline';

  @override
  String get goOnlineForOffers =>
      'සජීවී බෙදාහැරීම් ලබා ගැනීමට Home වෙතින් online වන්න.';

  @override
  String get homeArrowButton => 'Home →';

  @override
  String get activeDeliveryCaps => 'සක්‍රිය බෙදාහැරීම';

  @override
  String get assignedAfterApproval =>
      'අනුමැතියෙන් පසු පවරන ලද බෙදාහැරීම් මෙහි පෙන්වයි.';

  @override
  String get acceptedJobsAppearHere =>
      'ඔබ බෙදාහරින අතරතුර භාර ගත් jobs මෙහි පෙන්වයි.';

  @override
  String get goOnlineToClaim =>
      'ඇණවුම් ලබා ගෙන බෙදාහැරීමට Home වෙතින් online වන්න.';

  @override
  String get couldNotLoadJobs => 'Jobs පූරණය කළ නොහැක';

  @override
  String get noOpenJobsNearby => 'ළඟපාත විවෘත jobs නැත';

  @override
  String get stayOnlineForOffers =>
      'Online සිටින්න — නව බෙදාහැරීම් මෙහි පෙන්වයි.';

  @override
  String get finishCurrentDeliveryFirst => 'පළමුව වත්මන් බෙදාහැරීම අවසන් කරන්න';

  @override
  String get claimJobButton => 'Job ලබා ගන්න';

  @override
  String get payoutCaps => 'ගෙවීම';

  @override
  String get pickupCaps => 'ලබා ගැනීම';

  @override
  String get dropoffCaps => 'බැස්සවීම';

  @override
  String get orderDetailsTitle => 'ඇණවුම් විස්තර';

  @override
  String get orderNotFound => 'ඇණවුම හමු නොවීය';

  @override
  String get emergencyOrderNote =>
      'හදිසි ඇණවුම — පාරිභෝගිකයා ඉක්මන් බෙදාහැරීමක් ඉල්ලා ඇත';

  @override
  String scheduledForWhen(String when) {
    return '$when සඳහා සැලසුම් කර ඇත';
  }

  @override
  String get subtotalLabel => 'උප එකතුව';

  @override
  String get discountLabel => 'වට්ටම';

  @override
  String get codToCollect => 'එකතු කළ යුතු COD';

  @override
  String get phoneLabel => 'දුරකථනය';

  @override
  String get noteLabel => 'සටහන';

  @override
  String get itemsLabel => 'අයිතම';

  @override
  String get callShopButton => 'සාප්පුවට අමතන්න';

  @override
  String get callCustomerButton => 'පාරිභෝගිකයාට අමතන්න';

  @override
  String get continueTripButton => 'ගමන දිගටම';

  @override
  String get emergencyBadge => 'හදිසි';

  @override
  String scheduledBadge(String when) {
    return 'සැලසුම් කළේ $when';
  }

  @override
  String get tripHistoryTitle => 'ගමන් ඉතිහාසය';

  @override
  String get noRidesYet => 'තවම ගමන් නැත';

  @override
  String get noDeliveriesYet => 'තවම බෙදාහැරීම් නැත';

  @override
  String get noDeliveriesOrRidesYet => 'තවම බෙදාහැරීම් හෝ ගමන් නැත';

  @override
  String get completedTripsShowHere =>
      'සම්පූර්ණ කළ ගමන් සහ බෙදාහැරීම් මෙහි පෙන්වයි.';

  @override
  String get filterAll => 'සියල්ල';

  @override
  String get loadMoreButton => 'තවත් පෙන්වන්න';

  @override
  String get rideCompleted => 'ගමන · සම්පූර්ණයි';

  @override
  String get deliveryCompleted => 'බෙදාහැරීම · සම්පූර්ණයි';

  @override
  String get rideCancelled => 'ගමන · අවලංගුයි';

  @override
  String get deliveryCancelled => 'බෙදාහැරීම · අවලංගුයි';

  @override
  String get recenterMapLabel => 'සිතියම ඔබේ ස්ථානයට ගෙන එන්න';

  @override
  String get driverProfileStatusLabel => 'රියදුරු පැතිකඩ සහ තත්ත්වය';

  @override
  String get todayCaps => 'අද';

  @override
  String openJobsNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ළඟපාත විවෘත jobs $countක්',
      one: 'ළඟපාත විවෘත job 1ක්',
    );
    return '$_temp0';
  }

  @override
  String get searchingForOffers => 'ඇණවුම් සොයමින්';

  @override
  String get youAreOfflineShort => 'ඔබ offline';

  @override
  String get kpiDone => 'අවසන්';

  @override
  String get kpiOpen => 'විවෘත';

  @override
  String trialRemaining(String remaining) {
    return 'අත්හදා බැලීම · $remaining';
  }

  @override
  String get payPerRide => 'ගමනකට ගෙවන්න';

  @override
  String get plansArrow => 'සැලසුම් →';

  @override
  String get onlineAcceptingOffers => 'ONLINE · ඇණවුම් භාර ගනිමින්';

  @override
  String get goOfflineButton => 'Offline වන්න';

  @override
  String get goOnlineCaps => 'ONLINE වන්න';

  @override
  String get driverFallbackName => 'රියදුරු';

  @override
  String get actionNeededCaps => 'ක්‍රියාමාර්ගය අවශ්‍යයි';

  @override
  String get verificationInProgressCaps => 'තහවුරු කිරීම සිදුවෙමින්';

  @override
  String get applicationNotApproved => 'අයදුම්පත අනුමත නොවීය';

  @override
  String get waitingForAdminApproval => 'Admin අනුමැතිය බලාපොරොත්තුවෙන්';

  @override
  String get contactSupportIfMistake =>
      'මෙය වැරැද්දක් යැයි සිතේ නම් Brum සහාය අමතන්න.';

  @override
  String pendingApprovalHi(String name) {
    return 'ආයුබෝවන් $name — අපේ කණ්ඩායම ඔබේ ලේඛන තහවුරු කළ වහාම ඔබට online විය හැක.';
  }

  @override
  String get documentsExpiredRenew =>
      'ලේඛන කල් ඉකුත් වී ඇත — jobs දිගටම ගැනීමට දැන් අලුත් කරන්න.';

  @override
  String get renewButton => 'අලුත් කරන්න';

  @override
  String get navHome => 'මුල් පිටුව';

  @override
  String get navEarnings => 'ඉපැයීම්';

  @override
  String get navProfile => 'පැතිකඩ';

  @override
  String get youAreOnlineShort => 'ඔබ online';

  @override
  String get readyForDeliveryOffers => 'බෙදාහැරීම් භාර ගැනීමට සූදානම්';

  @override
  String get goOnlineToReceiveJobs => 'Jobs ලැබීමට online වන්න';

  @override
  String get loadingEllipsis => 'පූරණය වෙමින්…';

  @override
  String get newVersionAvailable =>
      'Brum Driver හි නව අනුවාදයක් තිබේ. යෙදුම දිගටම භාවිත කිරීමට යාවත්කාලීන කරන්න.';

  @override
  String get updateRequiredTitle => 'යාවත්කාලීන කිරීම අවශ්‍යයි';

  @override
  String get updateNowButton => 'දැන් යාවත්කාලීන කරන්න';

  @override
  String get reportNotAvailable => 'වාර්තාව නැත. පළමුව වාර්තාවක් සාදන්න.';

  @override
  String get goToReports => 'වාර්තා වෙත යන්න';

  @override
  String get profileNotAvailable => 'පැතිකඩ නැත. පළමුව ඔබේ පැතිකඩ විවෘත කරන්න.';

  @override
  String get goToSettings => 'සැකසුම් වෙත යන්න';

  @override
  String get pageNotFound => 'මෙම පිටුව සොයාගත නොහැක.';

  @override
  String get loadingTrip => 'ගමන පූරණය වෙමින්…';

  @override
  String get rideNotFound => 'ගමන හමු නොවීය';

  @override
  String get loadingRide => 'ගමන පූරණය වෙමින්…';

  @override
  String get notificationsTitle => 'දැනුම්දීම්';

  @override
  String get markAllRead => 'සියල්ල කියවූ ලෙස සලකුණු කරන්න';

  @override
  String get noNotificationsYet => 'තවම දැනුම්දීම් නැත';

  @override
  String get updateFallbackTitle => 'යාවත්කාලීනය';

  @override
  String get reportTitle => 'වාර්තාව';

  @override
  String get couldNotLoadReport => 'මෙම වාර්තාව පූරණය කළ නොහැක.';

  @override
  String get nothingToExport => 'අපනයනය කිරීමට කිසිවක් නැත';

  @override
  String get previewExportPdf => 'PDF පෙරදසුන සහ අපනයනය';

  @override
  String get presetWeek => 'සතිය';

  @override
  String get presetMonth => 'මාසය';

  @override
  String get presetCustom => 'අභිරුචි';

  @override
  String get changeButton => 'වෙනස් කරන්න';

  @override
  String get noActivityInPeriod => 'මෙම කාලයේ ක්‍රියාකාරකම් නැත.';

  @override
  String get totalEarnings => 'මුළු ඉපැයීම්';

  @override
  String get totalJobs => 'මුළු jobs';

  @override
  String get cashCollected => 'එකතු කළ මුදල්';

  @override
  String get owedToAdmin => 'Admin හට ගෙවිය යුතු';

  @override
  String get inThisReport => 'මෙම වාර්තාවේ';

  @override
  String get deliveriesCompleted => 'සම්පූර්ණ කළ බෙදාහැරීම්';

  @override
  String get ridesCompleted => 'සම්පූර්ණ කළ ගමන්';

  @override
  String get keptFromCash => 'මුදලින් තබා ගත්';

  @override
  String get withdrawnLabel => 'ආපසු ගත්';

  @override
  String get pendingWithdrawal => 'පොරොත්තු ආපසු ගැනීම';

  @override
  String get walletTransactions => 'Wallet ගනුදෙනු';

  @override
  String get recentActivity => 'මෑත ක්‍රියාකාරකම්';

  @override
  String moreInFullPdf(String count) {
    return 'සම්පූර්ණ PDF හි තවත් $countක්';
  }

  @override
  String get reportPreviewTitle => 'වාර්තා පෙරදසුන';

  @override
  String get deleteAccountQuestion => 'ගිණුම මකන්නද?';

  @override
  String get deleteAccountConfirmBody =>
      'මෙය ඔබේ Brum Driver පිවිසුම සහ අනුකූලතා ඡායාරූප ස්ථිරවම ඉවත් කරයි. ඉපැයීම්, මුදල් ලෙජරය සහ ගෙවීම් වාර්තා විගණනය සඳහා තබා ගනී. මෙය අහෝසි කළ නොහැක.';

  @override
  String get deleteButton => 'මකන්න';

  @override
  String get deleteAccountTitle => 'ගිණුම මකන්න';

  @override
  String get whatHappensOnDelete => 'ඔබ ගිණුම මකන විට සිදුවන්නේ කුමක්ද';

  @override
  String get deleteBulletPhotos =>
      'ඔබේ පිවිසුම සහ පැතිකඩ/අනුකූලතා ඡායාරූප (බලපත්‍රය, රක්ෂණය, වාහනය, ආදායම් බලපත්‍රය) ඉවත් කෙරේ.';

  @override
  String get deleteBulletOffline => 'ඔබ වහාම offline වී jobs ලැබීම නවතී.';

  @override
  String get deleteBulletRecordsKept =>
      'නීතියෙන් අවශ්‍ය පරිදි ඉපැයීම්, මුදල් ලෙජරය සහ ගෙවීම් වාර්තා විගණන සහ බදු කටයුතු සඳහා තබා ගනී.';

  @override
  String get deleteBulletCannotUndo => 'මෙම ක්‍රියාව යෙදුමෙන් අහෝසි කළ නොහැක.';

  @override
  String get cashHandoverAwaitingBeforeDelete =>
      'මුදල් භාර දීමක් Admin තහවුරුව බලාපොරොත්තුවෙන්. ගිණුම මැකීමට පෙර එය තහවුරු වන තුරු රැඳී සිටින්න.';

  @override
  String holdingCashBeforeDelete(String amount) {
    return 'ඔබ Admin හට ගෙවිය යුතු $amountක් තබාගෙන සිටී. ගිණුම මැකීමට පෙර එය භාර දෙන්න.';
  }

  @override
  String get goToTransactions => 'ගනුදෙනු වෙත යන්න';

  @override
  String get reasonOptional => 'හේතුව (විකල්ප)';

  @override
  String get tellUsWhyLeaving => 'ඔබ ඉවත් වන්නේ ඇයිදැයි අපට කියන්න…';

  @override
  String get profileUpdated => 'පැතිකඩ යාවත්කාලීන කළා';

  @override
  String get editProfileTitle => 'පැතිකඩ සංස්කරණය';

  @override
  String get saveButton => 'සුරකින්න';

  @override
  String get profilePhotoLabel => 'පැතිකඩ ඡායාරූපය';

  @override
  String get tapToChangePhoto => 'ගැලරිය හෝ කැමරාවෙන් වෙනස් කිරීමට තට්ටු කරන්න';

  @override
  String get personalDetails => 'පුද්ගලික විස්තර';

  @override
  String get fullNameLabel => 'සම්පූර්ණ නම';

  @override
  String get mobileVerifiedLabel => 'ජංගම (තහවුරු කළ)';

  @override
  String get phoneChangeNeedsOtp =>
      'දුරකථනය වෙනස් කළ හැක්කේ නව OTP පිවිසුමකින් පමණි.';

  @override
  String get nicNumberLabel => 'NIC අංකය';

  @override
  String get cityLabel => 'නගරය';

  @override
  String get vehicleDetails => 'වාහන විස්තර';

  @override
  String get vehicleNumberLabel => 'වාහන අංකය';

  @override
  String get savingEllipsis => 'සුරකිමින්…';

  @override
  String get saveChanges => 'වෙනස්කම් සුරකින්න';

  @override
  String get loadingProfile => 'පැතිකඩ පූරණය වෙමින්…';

  @override
  String get couldNotLoadProfile => 'පැතිකඩ පූරණය කළ නොහැක. නැවත උත්සාහ කරන්න.';

  @override
  String get docsAllValid => 'සියල්ල වලංගුයි';

  @override
  String docsExpiredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ලේඛන $countක් කල් ඉකුත් වී ඇත',
      one: 'ලේඛන 1ක් කල් ඉකුත් වී ඇත',
    );
    return '$_temp0';
  }

  @override
  String docExpiresInDays(String doc, String days) {
    return '$doc දින $daysකින් කල් ඉකුත් වේ';
  }

  @override
  String get driverHubTitle => 'රියදුරු මධ්‍යස්ථානය';

  @override
  String get settingsTitle => 'සැකසුම්';

  @override
  String get zeroCommission => '0% කොමිස්';

  @override
  String get getBadge => 'ලබා ගන්න';

  @override
  String get documentsTitle => 'ලේඛන';

  @override
  String get actionBadge => 'ක්‍රියාව';

  @override
  String get validBadge => 'වලංගුයි';

  @override
  String get reportsTitle => 'වාර්තා';

  @override
  String get pdfEarningsExport => 'PDF ඉපැයීම් අපනයනය';

  @override
  String get historyTitle => 'ඉතිහාසය';

  @override
  String get pastTripsOrders => 'පසුගිය ගමන් සහ ඇණවුම්';

  @override
  String get logBadge => 'ලොග්';

  @override
  String get accountSection => 'ගිණුම';

  @override
  String unreadAlerts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'නොකියවූ දැනුම්දීම් $countක්',
      one: 'නොකියවූ දැනුම්දීම් 1ක්',
    );
    return '$_temp0';
  }

  @override
  String get inboxAndAlerts => 'එන ලිපි සහ දැනුම්දීම්';

  @override
  String get profileAndVehicle => 'පැතිකඩ සහ වාහනය';

  @override
  String get transactionsTitle => 'ගනුදෙනු';

  @override
  String get payoutsAndLedger => 'ගෙවීම් සහ wallet ලෙජරය';

  @override
  String get helpSection => 'උදව්';

  @override
  String get sendFeedback => 'ප්‍රතිචාර යවන්න';

  @override
  String get reportProblemOrIdea =>
      'ගැටලුවක් වාර්තා කරන්න හෝ අදහසක් යෝජනා කරන්න';

  @override
  String couldNotOpenFeedback(String contact) {
    return 'WhatsApp හෝ email විවෘත කළ නොහැක. $contact වෙත පණිවිඩයක් යවන්න.';
  }

  @override
  String get preferencesSection => 'මනාප';

  @override
  String get ridePrefsAndAlerts => 'ගමන් මනාප සහ දැනුම්දීම්';

  @override
  String get darkMode => 'අඳුරු ප්‍රකාරය';

  @override
  String get onLabel => 'සක්‍රියයි';

  @override
  String get offLabel => 'අක්‍රියයි';

  @override
  String get signOutQuestion => 'ඉවත් වන්නද?';

  @override
  String get signOutBody => 'ඔබ offline වන අතර නැවත පිවිසිය යුතුය.';

  @override
  String get signOutButton => 'ඉවත් වන්න';

  @override
  String get signInRequired => 'පිවිසීම අවශ්‍යයි.';

  @override
  String get couldNotLoadDocuments => 'ඔබේ ලේඛන පූරණය කළ නොහැක.';

  @override
  String docRenewedAwaitingReview(String doc) {
    return '$doc අලුත් කළා — Admin සමාලෝචනය බලාපොරොත්තුවෙන්.';
  }

  @override
  String get noExpiryOnFile => 'කල් ඉකුත් වන දිනයක් නැත';

  @override
  String expiresOn(String date) {
    return '$date කල් ඉකුත් වේ';
  }

  @override
  String get newPhotoLabel => 'නව ඡායාරූපය';

  @override
  String get uploadRenewedDocHint =>
      'අලුත් කළ ලේඛනයේ පැහැදිලි ඡායාරූපයක් උඩුගත කරන්න';

  @override
  String get saveRenewal => 'අලුත් කිරීම සුරකින්න';

  @override
  String expiresInDays(String days) {
    return 'දින $daysකින් කල් ඉකුත් වේ';
  }

  @override
  String get newExpiryDate => 'නව කල් ඉකුත් දිනය';

  @override
  String get drivingAndPass => 'රිය පැදවීම සහ Pass';

  @override
  String get acceptPassengerRides => 'මගී ගමන් භාර ගන්න';

  @override
  String get youWillSeeRideOffers => 'ඔබට මගී ගමන් ඇණවුම් පෙනේ';

  @override
  String get deliveryJobsOnly => 'බෙදාහැරීම් jobs පමණි';

  @override
  String get subscriptionPlans => 'සැලසුම්';

  @override
  String get managePlanSubtitle =>
      'ඔබේ සක්‍රිය සැලැස්ම කළමනාකරණය කරන්න හෝ නව එකක් මිලදී ගන්න';

  @override
  String get peakAlerts => 'කාර්යබහුල කාල දැනුම්දීම්';

  @override
  String get peakAlertsOn => 'ඔබ offline විට කාර්යබහුල ප්‍රදේශ දැනුම්දීම්';

  @override
  String get peakAlertsOff => 'කාර්යබහුල ප්‍රදේශ දැනුම්දීම් නැත';

  @override
  String get newDeliveryOffers => 'නව බෙදාහැරීම් ඇණවුම්';

  @override
  String get deliveryUpdates => 'බෙදාහැරීම් යාවත්කාලීන';

  @override
  String get earningsAlerts => 'ඉපැයීම් දැනුම්දීම්';

  @override
  String get promotionsAndTips => 'ප්‍රවර්ධන සහ ඉඟි';

  @override
  String get appearanceSection => 'පෙනුම';

  @override
  String get newRatingBadge => 'නව';

  @override
  String get verifiedBadge => 'තහවුරු කළ';

  @override
  String get editButton => 'සංස්කරණය';

  @override
  String get ratingCaps => 'ශ්‍රේණිගත කිරීම';

  @override
  String get accountCaps => 'ගිණුම';

  @override
  String get rideAlertSound => 'ගමන් දැනුම්දීම් හඬ';

  @override
  String get previewButton => 'පෙරදසුන';

  @override
  String get onboardingTitle1 => 'Brum සමඟ බෙදාහරින්න';

  @override
  String get onboardingBody1 =>
      'ළඟපාත jobs භාර ගන්න, ලබා ගැනීම් සහ බැස්සවීම් වෙත යන්න, සෑම ගමනකින්ම උපයන්න.';

  @override
  String get onboardingTitle2 => 'ඔබේ ඉපැයීම් බලන්න';

  @override
  String get onboardingBody2 =>
      'දෛනික, සතිපතා සහ මාසික ගෙවීම් එක් පැහැදිලි dashboard එකක බලන්න.';

  @override
  String get onboardingTitle3 => 'තහවුරු වී සිටින්න';

  @override
  String get onboardingBody3 =>
      'ඔබේ බලපත්‍රය සහ වාහන විස්තර එක් වරක් උඩුගත කරන්න — ඉන්පසු තත්පර කිහිපයකින් online වන්න.';

  @override
  String get getStartedButton => 'අරඹන්න';

  @override
  String get nextButton => 'ඊළඟ';

  @override
  String get enterFullCode => 'ඉලක්කම් 6 කේතය සම්පූර්ණයෙන් ඇතුළත් කරන්න';

  @override
  String get verificationExpiredRequestNew =>
      'දුරකථන තහවුරු කිරීම කල් ඉකුත් විය. නව OTP එකක් ඉල්ලන්න.';

  @override
  String get sessionMissing => 'පිවිසුණා, නමුත් සැසිය නැත. නැවත උත්සාහ කරන්න.';

  @override
  String get verificationExpiredGoBack =>
      'දුරකථන තහවුරු කිරීම කල් ඉකුත් විය. ආපසු ගොස් නැවත උත්සාහ කරන්න.';

  @override
  String get couldNotResendOtp => 'OTP නැවත යැවිය නොහැක. නැවත උත්සාහ කරන්න.';

  @override
  String get otpResent => 'OTP කේතය නැවත යැව්වා.';

  @override
  String get backTooltip => 'ආපසු';

  @override
  String get enterOtpTitle => 'OTP ඇතුළත් කරන්න';

  @override
  String get enterCodeToFinishRegistration =>
      'ලියාපදිංචිය අවසන් කිරීමට ඉලක්කම් 6 කේතය ඇතුළත් කරන්න';

  @override
  String get enterCodeSentTo => 'යැවූ ඉලක්කම් 6 කේතය ඇතුළත් කරන්න:';

  @override
  String get verifyAndSubmit => 'තහවුරු කර යවන්න';

  @override
  String get verifyAndContinue => 'තහවුරු කර ඉදිරියට';

  @override
  String resendInSeconds(String seconds) {
    return 'තත්පර $secondsකින් නැවත යවන්න';
  }

  @override
  String get didntGetCode => 'කේතය ලැබුණේ නැද්ද?';

  @override
  String get resendButton => 'නැවත යවන්න';

  @override
  String otpDigitLabel(String n, String total) {
    return 'OTP ඉලක්කම $total න් $n';
  }

  @override
  String get numberNotRegistered =>
      'මෙම අංකය තවම රයිඩර් ලෙස ලියාපදිංචි කර නැත. පහත Register තට්ටු කරන්න.';

  @override
  String get welcomeBack => 'නැවත සාදරයෙන් පිළිගනිමු';

  @override
  String get enterPhoneForCode =>
      'කේතයක් ලබා ගැනීමට ඔබේ දුරකථන අංකය ඇතුළත් කරන්න';

  @override
  String get createAccountWithRegister => 'පහත Register මඟින් ගිණුමක් සාදන්න.';

  @override
  String get stillNotRegistered => 'තවම ලියාපදිංචි නැද්ද? ';

  @override
  String get newRider => 'නව රයිඩර්ද? ';

  @override
  String get registerLink => 'ලියාපදිංචි වන්න';

  @override
  String get signInToStartEarning => 'ඉපැයීම ආරම්භ කිරීමට පිවිසෙන්න';

  @override
  String get agreeToTermsError =>
      'කරුණාකර සේවා නියම සහ රහස්‍යතා ප්‍රතිපත්තියට එකඟ වන්න.';

  @override
  String get couldNotSendCode =>
      'තහවුරු කිරීමේ කේතය යැවිය නොහැක. නැවත උත්සාහ කරන්න.';

  @override
  String codeSentTo(String phone) {
    return 'තහවුරු කිරීමේ කේතය $phone වෙත යැව්වා';
  }

  @override
  String get selectExpiryDate => 'කල් ඉකුත් දිනය තෝරන්න';

  @override
  String get namePhoneNicCity => 'නම, දුරකථනය, NIC සහ නගරය';

  @override
  String get yourFullName => 'ඔබේ සම්පූර්ණ නම';

  @override
  String get phoneNumberLabel => 'දුරකථන අංකය';

  @override
  String get whatWorkQuestion => 'ඔබට කුමන වැඩද කිරීමට අවශ්‍ය?';

  @override
  String get selectBothHint => 'සියල්ල කිරීමට අවශ්‍ය නම් දෙකම තෝරන්න.';

  @override
  String get clearPhotosHelp => 'පැහැදිලි ඡායාරූප අනුමැතිය ඉක්මන් කරයි';

  @override
  String get clearFacePhoto => 'පැහැදිලි මුහුණේ ඡායාරූපය';

  @override
  String get licenseFront => 'රියදුරු බලපත්‍රය (ඉදිරිපස)';

  @override
  String get frontOfLicense => 'බලපත්‍රයේ ඉදිරිපස';

  @override
  String get licenseBack => 'රියදුරු බලපත්‍රය (පසුපස)';

  @override
  String get backOfLicense => 'බලපත්‍රයේ පසුපස';

  @override
  String get vehicleAndLicenses => 'වාහනය සහ බලපත්‍ර';

  @override
  String get vehicleInsuranceRevenue => 'වාහනය, රක්ෂණය සහ ආදායම් බලපත්‍රය';

  @override
  String get vehicleTypeLabel => 'වාහන වර්ගය';

  @override
  String get vehiclePhotos => 'වාහන ඡායාරූප';

  @override
  String get uploadFourViews => 'ඉදිරිපස, පසුපස, වම් සහ දකුණු පැති උඩුගත කරන්න';

  @override
  String vehicleSidePhoto(String side) {
    return 'වාහනය — $side';
  }

  @override
  String get licenseExpiryDate => 'රියදුරු බලපත්‍රය කල් ඉකුත් දිනය';

  @override
  String get insurancePhoto => 'රක්ෂණ ඡායාරූපය';

  @override
  String get insuranceCertHint => 'රක්ෂණ සහතිකය / කාඩ්පත';

  @override
  String get insuranceExpiryDate => 'රක්ෂණය කල් ඉකුත් දිනය';

  @override
  String get revenueLicensePhoto => 'ආදායම් බලපත්‍ර ඡායාරූපය';

  @override
  String get revenueLicenseDocHint => 'ආදායම් බලපත්‍ර ලේඛනය';

  @override
  String get revenueLicenseExpiryDate => 'ආදායම් බලපත්‍රය කල් ඉකුත් දිනය';

  @override
  String get iAgreeToThe => 'මම එකඟ වෙමි: ';

  @override
  String get termsOfService => 'සේවා නියම';

  @override
  String get andConnector => ' සහ ';

  @override
  String get privacyPolicy => 'රහස්‍යතා ප්‍රතිපත්තිය';

  @override
  String stepOfTotal(String step, String total) {
    return 'පියවර $total න් $step';
  }

  @override
  String get verifyPhoneAndRegister => 'දුරකථනය තහවුරු කර ලියාපදිංචි වන්න';

  @override
  String get alreadyRegistered => 'දැනටමත් ලියාපදිංචිද? ';

  @override
  String get signInLink => 'පිවිසෙන්න';

  @override
  String get couldNotFinishRegistration =>
      'ලියාපදිංචිය අවසන් කළ නොහැක. විස්තර පරීක්ෂා කර නැවත උත්සාහ කරන්න.';

  @override
  String get registrationSubmitted =>
      'ලියාපදිංචිය යැව්වා. රිය පැදවීමට පෙර Admin ඔබේ ගිණුම අනුමත කළ යුතුය.';

  @override
  String get submittingRegistration => 'ලියාපදිංචිය යවමින්';

  @override
  String get uploadingPhotosWait =>
      'ඔබේ ඡායාරූප උඩුගත කර රයිඩර් පැතිකඩ සාදමින්. කරුණාකර රැඳී සිටින්න…';

  @override
  String get splashTagline => 'ළඟපාත බෙදාහරින්න. සෑම ගමනකින්ම උපයන්න.';

  @override
  String get gettingReady => 'සූදානම් වෙමින්…';

  @override
  String get photoAccessNeeded => 'ඡායාරූප ප්‍රවේශය අවශ්‍යයි';

  @override
  String get photoPermissionBody =>
      'ලියාපදිංචිය සඳහා ඡායාරූප කියවීමට Brum Driver හට අවසර අවශ්‍යයි. Settings විවෘත කර, Permissions තට්ටු කර, Photos (හෝ Files and media) ඉඩ දෙන්න.';

  @override
  String get cameraAccessNeeded => 'කැමරා ප්‍රවේශය අවශ්‍යයි';

  @override
  String get cameraPermissionBody =>
      'ලියාපදිංචි ලේඛන ඡායාරූප ගැනීමට Brum Driver හට කැමරා ප්‍රවේශය අවශ්‍යයි. Settings විවෘත කර, Permissions තට්ටු කර, Camera ඉඩ දෙන්න.';

  @override
  String get openSettingsButton => 'Settings විවෘත කරන්න';

  @override
  String get photoAccessRequired =>
      'ලේඛන උඩුගත කිරීමට ඡායාරූප ප්‍රවේශය අවශ්‍යයි.';

  @override
  String get cameraAccessRequired =>
      'ලේඛන ඡායාරූප ගැනීමට කැමරා ප්‍රවේශය අවශ්‍යයි.';

  @override
  String get addPhoto => 'ඡායාරූපය එක් කරන්න';

  @override
  String get takePhoto => 'ඡායාරූපයක් ගන්න';

  @override
  String get useYourCamera => 'ඔබේ කැමරාව භාවිත කරන්න';

  @override
  String get chooseFromGallery => 'ගැලරියෙන් තෝරන්න';

  @override
  String get pickExistingImage => 'පවතින රූපයක් තෝරන්න';

  @override
  String get photoSelected => 'ඡායාරූපය තෝරා ගත්තා';

  @override
  String get tapToTakeOrChoose =>
      'ඡායාරූපයක් ගැනීමට හෝ ගැලරියෙන් තේරීමට තට්ටු කරන්න';

  @override
  String get brumFeesLabel => 'BRUM ගාස්තු';

  @override
  String get cashHoldCaps => 'මුදල් රඳවා ඇත';

  @override
  String get nearLimitCaps => 'සීමාවට ආසන්නයි';

  @override
  String get toAdminCaps => 'ADMIN හට';

  @override
  String get yourKeepCaps => 'ඔබට ඉතිරි';

  @override
  String get owedToAdminCaps => 'ADMIN හට ගෙවිය යුතු';

  @override
  String get availableBalanceCaps => 'ලබා ගත හැකි ශේෂය';

  @override
  String get onlineJobsCaps => 'ONLINE JOBS';

  @override
  String qrNumber(String n) {
    return 'QR $n';
  }

  @override
  String get brumPaymentQrLabel => 'BRUM ගෙවීම් QR කේතය';

  @override
  String docsExpiringSoon(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ලේඛන $countක් ඉක්මනින් කල් ඉකුත් වේ — බාධා වළක්වා ගැනීමට අලුත් කරන්න.',
      one: 'ලේඛන 1ක් ඉක්මනින් කල් ඉකුත් වේ — බාධා වළක්වා ගැනීමට අලුත් කරන්න.',
    );
    return '$_temp0';
  }

  @override
  String slideToConfirmLabel(String label) {
    return '$label, තහවුරු කිරීමට ස්ලයිඩ් කරන්න';
  }

  @override
  String todayEarningsSemantics(String amount) {
    return 'අද ඉපැයීම් $amount. විස්තර බැලීමට තට්ටු කරන්න';
  }

  @override
  String get nearbyAreaFallback => 'ළඟ area එකක';

  @override
  String peakZoneBusy(String area) {
    return '$area එකේ දැන් orders ගොඩක්';
  }

  @override
  String moreZones(String count) {
    return ' · තවත් $countක්';
  }

  @override
  String kmAwayMore(String km, String more) {
    return 'km $kmක් දුරින්$more';
  }

  @override
  String kmAwayMoreGoOnline(String km, String more) {
    return 'km $kmක් දුරින්$more · Online වෙන්න';
  }

  @override
  String get pushTitleNewDelivery => 'නව බෙදාහැරීම් ඉල්ලීමක්';

  @override
  String get pushTitleOrderCancelled => 'ඇණවුම අවලංගු කළා';

  @override
  String get pushTitleDeliveryCompleted => 'බෙදාහැරීම සම්පූර්ණයි';

  @override
  String get pushTitleEarnings => 'ඉපැයීම් යාවත්කාලීනය';

  @override
  String get pushTitleRideUpdate => 'ගමන් යාවත්කාලීනය';

  @override
  String get pushTitleDocExpiring => 'ලේඛනය ඉක්මනින් කල් ඉකුත් වේ';

  @override
  String get pushTitleDocExpired => 'ලේඛනය කල් ඉකුත් විය';

  @override
  String get pushTitleWallet => 'Wallet යාවත්කාලීනය';

  @override
  String get pushTitlePeak => 'ළඟපාත කාර්යබහුල ප්‍රදේශයක්';

  @override
  String get pushTitleNewRide => 'නව ගමන් ඉල්ලීමක්';

  @override
  String get pushBodyNewDelivery =>
      'නව job එකක් තිබේ. භාර ගැනීමට යෙදුම විවෘත කරන්න.';

  @override
  String pushBodyOrderCancelledId(String orderId) {
    return 'ඇණවුම $orderId අවලංගු කළා.';
  }

  @override
  String get pushBodyOrderCancelled => 'ඇණවුමක් අවලංගු කළා.';

  @override
  String get pushBodyDeliveryCompleted =>
      'නියමයි! බෙදාහැරීම සම්පූර්ණ ලෙස සලකුණු කළා.';

  @override
  String pushBodyEarned(String amount) {
    return 'ඔබ $amountක් උපයා ඇත.';
  }

  @override
  String get pushBodyEarningsCheck => 'යෙදුමේ ඔබේ ඉපැයීම් බලන්න.';

  @override
  String get pushBodyRideUpdate => 'ගමන් විස්තර සඳහා යෙදුම විවෘත කරන්න.';

  @override
  String get pushBodyDocExpiring =>
      'ඔබේ ලේඛනයක් ඉක්මනින් කල් ඉකුත් වේ. jobs දිගටම ගැනීමට එය අලුත් කරන්න.';

  @override
  String get pushBodyDocExpired =>
      'ලේඛනයක් කල් ඉකුත් වී ඇත. දැන් අලුත් කරන්න — එය යාවත්කාලීන වන තුරු online විය නොහැක.';

  @override
  String get pushBodyWallet => 'ඔබේ wallet බැලීමට යෙදුම විවෘත කරන්න.';

  @override
  String get pushBodyPeak => 'ඔබ අසල orders ගොඩක්. Online වන්න!';

  @override
  String pushPickupLine(String place) {
    return 'ලබා ගැනීම: $place';
  }

  @override
  String get pushBodyNewRide =>
      'මගියෙක් රැඳී සිටී. භාර ගැනීමට යෙදුම විවෘත කරන්න.';

  @override
  String get pushBodyUnknown => 'ඔබට නව දැනුම්දීමක් ඇත.';

  @override
  String get fgsTripTitle => 'Brum Driver — සක්‍රිය බෙදාහැරීම';

  @override
  String get fgsTripText => 'සජීවී ලුහුබැඳීම සඳහා ඔබේ ස්ථානය බෙදාගනිමින්';

  @override
  String get fgsIdleTitle => 'Brum Driver — online';

  @override
  String get fgsIdleText => 'ළඟපාත බෙදාහැරීම් ඇණවුම් බලාපොරොත්තුවෙන්';

  @override
  String get authErrInvalidPhone => 'මෙම දුරකථන අංකය වලංගු නැත.';

  @override
  String get authErrInvalidOtp =>
      'OTP වැරදියි හෝ කල් ඉකුත් වී ඇත. නැවත උත්සාහ කරන්න.';

  @override
  String get authErrNotRegistered => 'තවමත් ලියාපදිංචි වී නැත';

  @override
  String get authErrAlreadyRegistered =>
      'මෙම අංකය දැනටමත් ලියාපදිංචියි. ඒ වෙනුවට පුරනය වන්න.';

  @override
  String get authErrVerificationExpired =>
      'දුරකථන සත්‍යාපනය කල් ඉකුත් විය. නව OTP එකක් ඉල්ලන්න.';

  @override
  String get authErrTooManyAttempts =>
      'උත්සාහයන් වැඩියි. මඳක් රැඳී නැවත උත්සාහ කරන්න.';

  @override
  String get authErrSmsSendFailed =>
      'සත්‍යාපන SMS යැවිය නොහැකි විය. නැවත උත්සාහ කරන්න.';

  @override
  String get authErrAuthFailed => 'සත්‍යාපනය අසාර්ථක විය.';

  @override
  String get authErrUploadDenied =>
      'ඡායාරූප උඩුගත කළ නොහැකි විය. නැවත උත්සාහ කරන්න හෝ සහාය අමතන්න.';

  @override
  String get authErrUploadCancelled =>
      'ඡායාරූප උඩුගත කිරීම අවලංගු විය. සම්බන්ධතාවය පරීක්ෂා කර නැවත උත්සාහ කරන්න.';

  @override
  String get authErrUploadTimeout =>
      'උඩුගත කිරීමේ කාලය ඉකුත් විය. Wi‑Fi භාවිතා කර නැවත උත්සාහ කරන්න.';

  @override
  String get authErrUploadFailed =>
      'ඡායාරූප උඩුගත කළ නොහැකි විය. කරුණාකර නැවත උත්සාහ කරන්න.';

  @override
  String get authErrPhoneMismatch =>
      'සත්‍යාපිත දුරකථනය ඔබ ඇතුළත් කළ අංකයට නොගැළපේ.';

  @override
  String get authErrPhoneNotVerified =>
      'ලියාපදිංචි වීමට පෙර OTP මඟින් දුරකථනය සත්‍යාපනය කරන්න.';

  @override
  String get authErrSessionMismatch =>
      'වෙනත් දුරකථන සැසියක් සක්‍රියයි. ඉවත් වී නැවත උත්සාහ කරන්න.';

  @override
  String get authErrVerificationTimeout =>
      'දුරකථන සත්‍යාපනයේ කාලය ඉකුත් විය. සම්බන්ධතාවය පරීක්ෂා කර නැවත උත්සාහ කරන්න.';

  @override
  String get authErrSignInFailed =>
      'පුරනය අසාර්ථකයි. නව OTP එකක් ඉල්ලා නැවත උත්සාහ කරන්න.';

  @override
  String get authErrSignInUnavailable =>
      'පුරනය තාවකාලිකව ලබා ගත නොහැක. පසුව උත්සාහ කරන්න.';

  @override
  String get authErrProfileSaveDenied =>
      'ඔබේ රයිඩර් පැතිකඩ සුරැකිය නොහැකි විය. නැවත පුරනය වී උත්සාහ කරන්න.';

  @override
  String get authErrProfileSaveFailed =>
      'ඔබේ රයිඩර් පැතිකඩ සුරැකිය නොහැකි විය. කරුණාකර නැවත උත්සාහ කරන්න.';

  @override
  String get authErrOtpStartFailed =>
      'දුරකථන සත්‍යාපනය ආරම්භ කළ නොහැකි විය. නැවත උත්සාහ කරන්න.';

  @override
  String get authErrOtpCompleteFailed =>
      'දුරකථන පුරනය සම්පූර්ණ කළ නොහැකි විය. නැවත උත්සාහ කරන්න.';

  @override
  String get authErrRegistrationDetailsLost =>
      'ඔබේ ලියාපදිංචි විස්තර නැති විය — OTP කේතය ඇතුළත් කරන අතරතුර යෙදුම නැවත ආරම්භ වුවහොත් මෙය සිදු විය හැක. කරුණාකර ඔබේ විස්තර සහ ඡායාරූප නැවත ඇතුළත් කරන්න.';

  @override
  String get valFullNameShort =>
      'ඔබේ සම්පූර්ණ නම ඇතුළත් කරන්න (අවම අකුරු 2ක්).';

  @override
  String get valPhoneInvalidRegister =>
      'වලංගු ජංගම අංකයක් ඇතුළත් කරන්න (උදා. 771234567 හෝ 0771234567).';

  @override
  String get valPhoneInvalidLogin =>
      'වලංගු ජංගම අංකයක් ඇතුළත් කරන්න (උදා. 771234567).';

  @override
  String get valOtpCodeInvalid => 'ඉලක්කම් 6 කේතය ඇතුළත් කරන්න.';

  @override
  String get valNicInvalid =>
      'වලංගු NIC අංකයක් ඇතුළත් කරන්න (ඉලක්කම් 9 + V හෝ ඉලක්කම් 12).';

  @override
  String get valVehicleTypeMissing => 'ඔබේ වාහන වර්ගය තෝරන්න.';

  @override
  String get valVehicleNumberInvalid => 'වලංගු වාහන අංකයක් ඇතුළත් කරන්න.';

  @override
  String get valCityMissing => 'ඔබේ නගරය ඇතුළත් කරන්න.';

  @override
  String get valServiceTypesMissing =>
      'ඔබට ලැබීමට අවශ්‍ය අවම වශයෙන් එක් රැකියා වර්ගයක් තෝරන්න.';

  @override
  String get valProfilePhotoMissing => 'පැතිකඩ ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valLicenseFrontMissing =>
      'රියදුරු බලපත්‍රයේ ඉදිරිපස ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valLicenseBackMissing =>
      'රියදුරු බලපත්‍රයේ පසුපස ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valVehiclePhotoFront => 'ඉදිරිපස ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valVehiclePhotoBack => 'පසුපස ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valVehiclePhotoLeft => 'වම් පැත්තේ ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valVehiclePhotoRight => 'දකුණු පැත්තේ ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valLicenseExpiryMissing => 'බලපත්‍රය කල් ඉකුත් වන දිනය තෝරන්න.';

  @override
  String get valLicenseExpired => 'බලපත්‍රය කල් ඉකුත් වී නොතිබිය යුතුය.';

  @override
  String get valInsurancePhotoMissing => 'ඔබේ රක්ෂණයේ ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valInsuranceExpiryMissing => 'රක්ෂණය කල් ඉකුත් වන දිනය තෝරන්න.';

  @override
  String get valInsuranceExpired => 'රක්ෂණය කල් ඉකුත් වී නොතිබිය යුතුය.';

  @override
  String get valRevenuePhotoMissing =>
      'ඔබේ ආදායම් බලපත්‍රයේ ඡායාරූපයක් එක් කරන්න.';

  @override
  String get valRevenueExpiryMissing =>
      'ආදායම් බලපත්‍රය කල් ඉකුත් වන දිනය තෝරන්න.';

  @override
  String get valRevenueExpired => 'ආදායම් බලපත්‍රය කල් ඉකුත් වී නොතිබිය යුතුය.';

  @override
  String get vehicleSideFront => 'ඉදිරිපස';

  @override
  String get vehicleSideBack => 'පසුපස';

  @override
  String get vehicleSideLeft => 'වම් පැත්ත';

  @override
  String get vehicleSideRight => 'දකුණු පැත්ත';

  @override
  String get vehicleSideFrontHint => 'ඔබේ වාහනයේ පැහැදිලි ඉදිරිපස දර්ශනය';

  @override
  String get vehicleSideBackHint => 'ඔබේ වාහනයේ පැහැදිලි පසුපස දර්ශනය';

  @override
  String get vehicleSideLeftHint => 'පැහැදිලි වම් පැති දර්ශනය';

  @override
  String get vehicleSideRightHint => 'පැහැදිලි දකුණු පැති දර්ශනය';

  @override
  String get statCaptionDeliveries => 'බෙදාහැරීම්';

  @override
  String get statCaptionEarnings => 'ඉපැයීම්';

  @override
  String orderItemsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'අයිතම $count',
      one: 'අයිතම 1',
    );
    return '$_temp0';
  }

  @override
  String get orderItemsFallback => 'ඇණවුම';

  @override
  String get docKindDrivingLicense => 'රියදුරු බලපත්‍රය';

  @override
  String get docKindInsurance => 'රක්ෂණය';

  @override
  String get docKindRevenueLicense => 'ආදායම් බලපත්‍රය';

  @override
  String get customerCardTitle => 'මගියා';

  @override
  String get customerCardFallbackName => 'මගියා';

  @override
  String get customerCardPickup => 'ගන්නා ස්ථානය';

  @override
  String get customerCardDrop => 'බස්සන ස්ථානය';
}
