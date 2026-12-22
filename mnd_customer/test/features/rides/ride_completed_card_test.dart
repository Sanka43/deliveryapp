import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_network_image.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/payment_account.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_place.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_distance.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/ride_payment_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/ride_completed_card.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/ride_qr_pay_sheet.dart';

RideTrip _trip({
  String paymentMethod = RideConstants.paymentCash,
  String paymentStatus = 'paid',
  List<RidePlace> stops = const <RidePlace>[],
  int waitingMins = 0,
  int waitingFareLkr = 0,
  String qrStatus = '',
  String qrRejectReason = '',
}) {
  return RideTrip(
    id: 't1',
    customerId: 'c1',
    contactPhone: '0770000000',
    pickup: const RidePlace(lat: 6.98, lng: 81.05, label: 'Badulla Bus Stand'),
    dropoff: const RidePlace(lat: 6.99, lng: 81.06, label: 'Muthiyangana Road'),
    stops: stops,
    vehicleType: RideConstants.vehicleBike,
    distanceKm: 4.25,
    estimatedFareLkr: 403,
    status: RideConstants.statusCompleted,
    paymentMethod: paymentMethod,
    paymentStatus: paymentStatus,
    openForRiders: false,
    qrStatus: qrStatus,
    qrRejectReason: qrRejectReason,
    waitingMins: waitingMins,
    waitingFareLkr: waitingFareLkr,
  );
}

Future<void> _pump(
  WidgetTester tester,
  RideTrip trip, {
  bool payHere = true,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RideCompletedCard(
          trip: trip,
          payingOnline: false,
          onPayOnline: payHere ? () {} : null,
          onPayByQr: () {},
          onDone: () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows both addresses, distance, vehicle and fare', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _trip());

    expect(find.text('Ride completed'), findsOneWidget);
    expect(find.text('Pick-up'), findsOneWidget);
    expect(find.text('Badulla Bus Stand'), findsOneWidget);
    expect(find.text('Drop-off'), findsOneWidget);
    expect(find.text('Muthiyangana Road'), findsOneWidget);
    expect(find.text('4.3 km'), findsOneWidget);
    expect(find.text('Bike'), findsOneWidget);
    expect(find.text('LKR 403'), findsOneWidget);
    expect(find.text('Paid in cash to the driver'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('lists every stop between pick-up and drop-off', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _trip(
        stops: const <RidePlace>[
          RidePlace(lat: 6.985, lng: 81.055, label: 'Hospital Junction'),
        ],
      ),
    );

    expect(find.text('Stop 1'), findsOneWidget);
    expect(find.text('Hospital Junction'), findsOneWidget);
    expect(find.text('Stops'), findsOneWidget);
  });

  testWidgets('unpaid online ride offers the pay button', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _trip(
        paymentMethod: RideConstants.paymentPayHere,
        paymentStatus: 'pending',
      ),
    );

    expect(find.text('Pay LKR 403 now'), findsOneWidget);
    expect(
      find.text('Payment pending — pay online to settle this ride'),
      findsOneWidget,
    );
  });

  testWidgets('cash ride the driver has not confirmed still reads pending', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _trip(paymentStatus: 'pending'));

    expect(find.text('Pay LKR 403 now'), findsNothing);
    expect(
      find.text('Waiting for the driver to confirm your payment'),
      findsOneWidget,
    );
    expect(find.text('Pay by BRUM QR'), findsOneWidget);
  });

  testWidgets('PayHere switched off leaves QR as the way to pay', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _trip(
        paymentMethod: RideConstants.paymentPayHere,
        paymentStatus: 'pending',
      ),
      payHere: false,
    );

    expect(find.text('Pay LKR 403 now'), findsNothing);
    expect(find.text('Pay by BRUM QR'), findsOneWidget);
  });

  testWidgets('a QR payment being checked offers no second payment', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _trip(
        paymentMethod: RideConstants.paymentPayHere,
        paymentStatus: 'pending',
        qrStatus: 'submitted',
      ),
    );

    expect(find.text('QR payment sent — BRUM is checking it'), findsOneWidget);
    expect(find.text('Pay LKR 403 now'), findsNothing);
    expect(find.text('Pay by BRUM QR'), findsNothing);
  });

  testWidgets('a rejected QR payment says why and can be paid again', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _trip(
        paymentStatus: 'pending',
        qrStatus: 'rejected',
        qrRejectReason: 'Not in our account',
      ),
    );

    expect(find.textContaining('Not in our account'), findsOneWidget);
    expect(find.text('Pay by BRUM QR'), findsOneWidget);
  });

  testWidgets('an approved QR payment reads as paid by QR', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _trip(paymentMethod: RideConstants.paymentBankQr));

    expect(find.text('Paid by QR'), findsOneWidget);
    expect(find.text('Pay by BRUM QR'), findsNothing);
  });

  testWidgets('the pay sheet shows the QR and no bank details', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          paymentAccountsProvider.overrideWith(
            (Ref ref) =>
                Stream<List<PaymentAccount>>.value(const <PaymentAccount>[
              PaymentAccount(
                id: 'a',
                bankName: 'Bank of Ceylon',
                accountName: 'Test Name',
                accountNumber: '12345678',
                branch: 'Badulla',
                qrImageUrl: 'https://example.com/qr.png',
              ),
            ]),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: RideQrPaySheet(amountLkr: 403)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('LKR 403'), findsOneWidget);
    expect(find.byType(MndNetworkImage), findsOneWidget);
    expect(find.textContaining('12345678'), findsNothing);
    expect(find.textContaining('Bank of Ceylon'), findsNothing);
    expect(find.textContaining('Test Name'), findsNothing);
  });

  testWidgets('shows waiting fee breakdown when waitingFareLkr > 0', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _trip(waitingMins: 4, waitingFareLkr: 12));

    expect(find.text('Includes LKR 12 for 4 mins waiting'), findsOneWidget);
  });

  test('RideDistance charges mid-ride waiting from minute 1', () {
    final int withoutMidWait = RideDistance.estimateFareLkr('wheel', 5.0);
    final int withMidWait = RideDistance.estimateFareLkr(
      'wheel',
      5.0,
      waitingMins: 2, // within 3 free pickup mins
      midRideWaitingMins: 3, // 3 * 4 = 12 LKR
    );
    expect(withMidWait - withoutMidWait, 12);
  });
}
