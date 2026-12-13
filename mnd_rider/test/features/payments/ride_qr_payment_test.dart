import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/payments/data/payments_repository.dart';
import 'package:mnd_rider/features/payments/domain/payment_account.dart';
import 'package:mnd_rider/features/payments/presentation/pages/rider_ride_qr_page.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';
import 'package:mnd_rider/features/trips/presentation/widgets/rider_ride_summary_sheet.dart';

RiderPassengerTrip _trip({
  String method = 'cash',
  String status = 'pending',
  Map<String, dynamic>? qr,
}) {
  return RiderPassengerTrip.fromDoc('t1', <String, dynamic>{
    'status': 'completed',
    'estimatedFareLkr': 850,
    'paymentMethod': method,
    'paymentStatus': status,
    'qrPayment': ?qr,
    'riderId': 'r1',
    'riderFee': <String, dynamic>{
      'riderId': 'r1',
      'type': 'percent',
      'value': 10,
      'source': 'rate',
    },
  });
}

Future<void> _pumpSheet(WidgetTester tester, RiderPassengerTrip trip) {
  return tester.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: RiderRideSummarySheet(
            trip: trip,
            onConfirmCashPayment: () async => null,
            onQrPayment: () {},
          ),
        ),
      ),
    ),
  ));
}

class _FakeQrRepository implements RideQrPaymentRepository {
  final List<String> sent = <String>[];

  @override
  Future<String?> submit({
    required String tripId,
    String reference = '',
    Uint8List? slipBytes,
  }) async {
    sent.add('$tripId:$reference');
    return null;
  }
}

void main() {
  testWidgets('an unpaid ride offers cash and QR', (WidgetTester t) async {
    await _pumpSheet(t, _trip());
    expect(find.text('Cash received'), findsOneWidget);
    expect(find.text('QR payment'), findsOneWidget);
  });

  testWidgets('a QR payment being checked hides both buttons',
      (WidgetTester t) async {
    await _pumpSheet(t, _trip(qr: <String, dynamic>{'status': 'submitted'}));
    expect(find.text('Cash received'), findsNothing);
    expect(find.text('QR payment'), findsNothing);
    expect(find.textContaining('Do not collect cash'), findsOneWidget);
  });

  testWidgets('a rejected QR payment says why and can be retried',
      (WidgetTester t) async {
    await _pumpSheet(
      t,
      _trip(qr: <String, dynamic>{
        'status': 'rejected',
        'rejectReason': 'Not in our account',
      }),
    );
    expect(find.textContaining('Not in our account'), findsOneWidget);
    expect(find.text('Cash received'), findsOneWidget);
    expect(find.text('QR payment'), findsOneWidget);
  });

  testWidgets('an approved QR payment is not called cash',
      (WidgetTester t) async {
    await _pumpSheet(t, _trip(method: 'bank_qr', status: 'paid'));
    expect(find.textContaining('QR payment confirmed'), findsOneWidget);
    expect(find.textContaining('cash'), findsNothing);
  });

  testWidgets('QR page shows the amount and needs a reference or photo',
      (WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 4000);
    addTearDown(t.view.resetPhysicalSize);
    final _FakeQrRepository repo = _FakeQrRepository();
    await t.pumpWidget(ProviderScope(
      overrides: <Override>[
        rideQrPaymentRepositoryProvider.overrideWithValue(repo),
        paymentAccountsProvider.overrideWith(
          (Ref ref) => Stream<List<PaymentAccount>>.value(const <PaymentAccount>[
            PaymentAccount(
              id: 'a',
              bankName: 'Bank of Ceylon',
              accountName: 'Test Name',
              accountNumber: '12345678',
              branch: 'Badulla',
            ),
          ]),
        ),
      ],
      child: const MaterialApp(
        home: RiderRideQrPage(tripId: 't1', amountLkr: 850),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.textContaining('850'), findsOneWidget);
    expect(find.text('12345678'), findsOneWidget);

    await t.tap(find.text('Send for checking'));
    await t.pump();
    expect(repo.sent, isEmpty);
    expect(find.textContaining('Type the reference number or'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'ab-1');
    await t.tap(find.text('Send for checking'));
    await t.pump();
    expect(repo.sent, isEmpty);

    await t.enterText(find.byType(TextField), 'FT2607');
    await t.tap(find.text('Send for checking'));
    await t.pumpAndSettle();
    expect(repo.sent, <String>['t1:FT2607']);
  });
}
