import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where driver feedback goes. Same support contacts as the shop app.
abstract final class RiderFeedbackContacts {
  static const String whatsAppDigits = '94776376869';
  static const String whatsAppDisplay = '+94 77 637 6869';
  static const String email = 'masterndelivery111@gmail.com';
}

String riderFeedbackMessage(String appVersion) {
  final String version = appVersion.isEmpty ? '' : ' $appVersion';
  return 'Brum Driver$version feedback:\n';
}

Uri riderFeedbackWhatsAppUri(String message) {
  return Uri.https(
    'wa.me',
    '/${RiderFeedbackContacts.whatsAppDigits}',
    <String, String>{'text': message},
  );
}

Uri riderFeedbackEmailUri(String message) {
  // Uri(queryParameters:) writes spaces as "+", which mail apps show literally.
  return Uri(
    scheme: 'mailto',
    path: RiderFeedbackContacts.email,
    query: 'subject=${Uri.encodeComponent('Brum Driver feedback')}'
        '&body=${Uri.encodeComponent(message)}',
  );
}

/// Opens WhatsApp with a prefilled message, or the email app if that fails.
/// Returns false when neither could be opened.
Future<bool> launchRiderFeedback() async {
  String version = '';
  try {
    final PackageInfo info = await PackageInfo.fromPlatform();
    version = '${info.version} (${info.buildNumber})';
  } catch (_) {
    // Feedback still works without the version.
  }
  final String message = riderFeedbackMessage(version);

  for (final Uri uri in <Uri>[
    riderFeedbackWhatsAppUri(message),
    riderFeedbackEmailUri(message),
  ]) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (_) {
      // No app can handle this link; try the next one.
    }
  }
  return false;
}
