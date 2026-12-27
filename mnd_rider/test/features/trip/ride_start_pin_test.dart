import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:mnd_rider/features/earnings/domain/rider_unpaid_ride.dart';
import 'package:mnd_rider/features/earnings/presentation/providers/rider_cash_hold_provider.dart';
import 'package:mnd_rider/features/earnings/presentation/widgets/rider_cash_hold_banner.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';

void main() {
  test('a trip says when it needs a Start PIN', () {
    RiderPassengerTrip trip(Map<String, dynamic> extra) =>
        RiderPassengerTrip.fromDoc('t', <String, dynamic>{
          'status': 'arrived',
          ...extra,
        });
    expect(trip(<String, dynamic>{}).startPinRequired, isFalse);
    expect(
      trip(<String, dynamic>{'startPinRequired': true}).startPinRequired,
      isTrue,
    );
  });

  test('only a finished, unsettled ride waits for payment', () {
    bool waits(String status, String pay, {bool reported = false}) =>
        RiderPassengerTrip.fromDoc('t', <String, dynamic>{
          'status': status,
          'paymentStatus': pay,
          if (reported) 'unpaidReport': <String, dynamic>{},
        }).isWaitingForPayment;
    expect(waits('completed', 'pending'), isTrue);
    expect(waits('completed', 'failed'), isTrue);
    expect(waits('completed', 'paid'), isFalse);
    expect(waits('completed', 'refunded'), isFalse);
    expect(waits('completed', 'pending', reported: true), isFalse);
    expect(waits('in_progress', 'pending'), isFalse);
  });

  test('unpaid rides are read from the rider document', () {
    expect(hasUnpaidRide(null), isFalse);
    expect(hasUnpaidRide(<String, dynamic>{'unpaidTripIds': <dynamic>[]}),
        isFalse);
    expect(hasUnpaidRide(<String, dynamic>{'unpaidTripIds': <dynamic>['a']}),
        isTrue);
  });

  testWidgets('the banner opens the unpaid ride', (WidgetTester t) async {
    final GoRouter router = GoRouter(routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: RiderUnpaidRideBanner()),
      ),
      GoRoute(
        path: '/ride/:id',
        builder: (_, GoRouterState s) => Text('ride ${s.pathParameters['id']}'),
      ),
    ]);
    await t.pumpWidget(ProviderScope(
      overrides: <Override>[
        riderUnpaidTripIdProvider.overrideWithValue('t9'),
      ],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router),
    ));
    await t.tap(find.textContaining('Payment not confirmed'));
    await t.pumpAndSettle();
    expect(find.text('ride t9'), findsOneWidget);
  });
}
