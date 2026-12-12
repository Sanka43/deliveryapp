import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_place.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/pages/rides_searching_page.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/ride_quotes_provider.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/rides_providers.dart';

RideTrip _trip(String status, {Duration age = Duration.zero}) => RideTrip(
      id: 't1',
      customerId: 'c1',
      contactPhone: '0770000000',
      driverNote: 'Blue gate',
      pickup: const RidePlace(lat: 6.98, lng: 81.05, label: 'Bus Stand'),
      dropoff: const RidePlace(lat: 6.99, lng: 81.06, label: 'Temple'),
      stops: const <RidePlace>[
        RidePlace(lat: 6.985, lng: 81.055, label: 'Market'),
      ],
      vehicleType: RideConstants.vehicleBike,
      distanceKm: 4,
      estimatedFareLkr: 400,
      status: status,
      paymentMethod: RideConstants.paymentCash,
      paymentStatus: 'pending',
      openForRiders: status == RideConstants.statusSearching,
      createdAt: DateTime.now().subtract(age),
    );

Future<List<String>> _pump(WidgetTester tester, RideTrip trip) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final List<String> taps = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: RideSearchingSheet(
            trip: trip,
            waitingPay: false,
            searching: trip.status == RideConstants.statusSearching,
            vehicle: RideVehicleType.bike,
            cancelling: false,
            refinding: false,
            changingVehicle: false,
            onCancel: () => taps.add('cancel'),
            onRefind: () => taps.add('refind'),
            onChangeVehicle: () => taps.add('change'),
          ),
        ),
      ),
    ),
  );
  return taps;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
}

RideFareQuote _quote(int expiresAtMs) => RideFareQuote(
      quoteId: 'q1',
      vehicleType: RideConstants.vehicleBike,
      distanceKm: 4,
      fareLkr: 400,
      expiresAtMs: expiresAtMs,
    );

void main() {
  testWidgets('vehicle can be changed while still searching', (
    WidgetTester tester,
  ) async {
    final List<String> taps =
        await _pump(tester, _trip(RideConstants.statusSearching));
    await _tap(tester, 'Choose another vehicle');
    await _tap(tester, 'Cancel ride');
    expect(taps, <String>['change', 'cancel']);
  });

  testWidgets('no driver found offers another vehicle, retry and cancel', (
    WidgetTester tester,
  ) async {
    final List<String> taps = await _pump(
      tester,
      _trip(RideConstants.statusSearching, age: const Duration(minutes: 5)),
    );
    expect(find.text('No drivers nearby'), findsOneWidget);
    await _tap(tester, 'Choose another vehicle');
    await _tap(tester, 'Search again with Bike');
    await _tap(tester, 'Cancel ride');
    expect(taps, <String>['change', 'refind', 'cancel']);
  });

  testWidgets('a cancelled ride is not shown as still searching', (
    WidgetTester tester,
  ) async {
    final List<String> taps =
        await _pump(tester, _trip(RideConstants.statusCancelled));
    expect(find.text('Ride cancelled'), findsOneWidget);
    expect(find.text('Finding a nearby driver'), findsNothing);
    expect(find.text('Cancel ride'), findsNothing);
    await _tap(tester, 'Choose another vehicle');
    expect(taps, <String>['change']);
  });

  test('route is carried over and survives choosing a vehicle', () {
    final RideBookingDraftNotifier notifier = RideBookingDraftNotifier();
    addTearDown(notifier.dispose);
    notifier
      ..loadFromTrip(_trip(RideConstants.statusCancelled))
      ..setVehicleType(RideConstants.vehicleCar);
    final RideBookingDraft draft = notifier.state;
    expect(draft.pickup?.label, 'Bus Stand');
    expect(draft.dropoff?.label, 'Temple');
    expect(draft.stops.single.label, 'Market');
    expect(draft.contactPhone, '0770000000');
    expect(draft.vehicleType, RideConstants.vehicleCar);
    expect(draft.keepPickup, isTrue);
    notifier.reset();
    expect(notifier.state.keepPickup, isFalse);
  });

  test('expired or refreshing quotes are not reused', () {
    final DateTime now = DateTime.fromMillisecondsSinceEpoch(1000);
    final AsyncValue<List<RideFareQuote>> fresh =
        AsyncData<List<RideFareQuote>>(<RideFareQuote>[_quote(2000)]);
    expect(bookableFareQuotes(fresh, now: now), hasLength(1));
    expect(
      bookableFareQuotes(
        AsyncData<List<RideFareQuote>>(<RideFareQuote>[_quote(1000)]),
        now: now,
      ),
      isNull,
    );
    expect(
      bookableFareQuotes(
        // ignore: invalid_use_of_internal_member
        const AsyncLoading<List<RideFareQuote>>().copyWithPrevious(fresh),
        now: now,
      ),
      isNull,
    );
  });
}
