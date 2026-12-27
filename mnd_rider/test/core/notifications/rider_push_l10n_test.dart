import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/core/notifications/rider_push_l10n.dart';
import 'package:mnd_rider/core/notifications/rider_push_message.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fallback push text uses the given locale', () {
    final RiderPushMessage m = RiderPushMessage.fromRemoteMessage(
      const RemoteMessage(
        data: <String, dynamic>{'type': 'earnings', 'amountLkr': '1250'},
      ),
      l10n: lookupAppLocalizations(const Locale('si')),
    );
    final AppLocalizations si = lookupAppLocalizations(const Locale('si'));
    expect(m.title, si.pushTitleEarnings);
    expect(m.body, si.pushBodyEarned('Rs. 1,250'));
  });

  test('without l10n the fallback stays English', () {
    final RiderPushMessage m = RiderPushMessage.fromRemoteMessage(
      const RemoteMessage(data: <String, dynamic>{'type': 'withdrawal_settled'}),
    );
    expect(m.title, 'Wallet update');
  });

  test('riderPushL10n reads the saved language', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mnd_rider_locale': 'ta',
    });
    final AppLocalizations l = await riderPushL10n();
    expect(l.localeName, 'ta');
  });
}
