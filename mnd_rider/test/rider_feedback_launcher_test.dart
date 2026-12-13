import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/profile/data/rider_feedback_launcher.dart';

void main() {
  test('WhatsApp link carries the support number and app version', () {
    final Uri uri =
        riderFeedbackWhatsAppUri(riderFeedbackMessage('1.0.9 (10)'));

    expect(uri.host, 'wa.me');
    expect(uri.path, '/94776376869');
    expect(
      uri.queryParameters['text'],
      'Brum Driver 1.0.9 (10) feedback:\n',
    );
  });

  test('email link encodes spaces as %20, not +', () {
    final Uri uri = riderFeedbackEmailUri(riderFeedbackMessage(''));

    expect(uri.scheme, 'mailto');
    expect(uri.toString(), contains('subject=Brum%20Driver%20feedback'));
    expect(uri.toString(), isNot(contains('+')));
  });
}
