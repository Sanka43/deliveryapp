import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:mnd_rider/features/payments/data/payments_repository.dart';
import 'package:mnd_rider/features/payments/domain/payment_account.dart';
import 'package:mnd_rider/features/payments/presentation/pages/rider_ride_qr_page.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';
import 'package:mnd_rider/features/trips/presentation/widgets/rider_ride_summary_sheet.dart';

RiderPassengerTrip _trip({
  String method = 'cash',
  String status = 'pending',
  Map<String, dynamic>? qr,
  String? choice,
  bool reported = false,
}) {
  return RiderPassengerTrip.fromDoc('t1', <String, dynamic>{
    'status': 'completed',
    'estimatedFareLkr': 850,
    'paymentMethod': method,
    'paymentStatus': status,
    'qrPayment': ?qr,
    'paymentChoice': ?choice,
    if (reported) 'unpaidReport': <String, dynamic>{'riderId': 'r1'},
    'riderId': 'r1',
    'riderFee': <String, dynamic>{
      'riderId': 'r1',
      'type': 'percent',
      'value': 10,
      'source': 'rate',
    },
  });
}

Future<void> _pumpSheet(
  WidgetTester tester,
  RiderPassengerTrip trip, {
  List<String>? calls,
}) {
  return tester.pumpWidget(ProviderScope(
    child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        
      home: Scaffold(
        body: SingleChildScrollView(
          child: RiderRideSummarySheet(
            trip: trip,
            onConfirmCashPayment: () async {
              calls?.add('cash');
              return null;
            },
            onReportUnpaid: () async {
              calls?.add('report');
              return null;
            },
            onQrPayment: () {},
            onDone: () {},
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

  testWidgets('a ride booked with QR still lets the rider take cash',
      (WidgetTester t) async {
    await _pumpSheet(t, _trip(choice: 'qr'));
    expect(find.text('Cash received'), findsOneWidget);
    expect(
      t.getTopLeft(find.text('QR payment')).dy,
      lessThan(t.getTopLeft(find.text('Cash received')).dy),
    );
  });

  testWidgets('no Done button until the payment is confirmed or reported',
      (WidgetTester t) async {
    await _pumpSheet(t, _trip());
    expect(find.text('Done'), findsNothing);
    await _pumpSheet(t, _trip(method: 'payhere'));
    expect(find.text('Done'), findsNothing);
    await _pumpSheet(t, _trip(status: 'paid'));
    expect(find.text('Done'), findsOneWidget);
    await _pumpSheet(t, _trip(reported: true));
    expect(find.text('Done'), findsOneWidget);
    expect(find.text("Customer didn't pay"), findsNothing);
  });

  testWidgets('a QR payment being checked warns before cash is confirmed',
      (WidgetTester t) async {
    final List<String> calls = <String>[];
    await _pumpSheet(
      t,
      _trip(qr: <String, dynamic>{'status': 'submitted'}),
      calls: calls,
    );
    expect(find.textContaining('BRUM is checking'), findsOneWidget);
    expect(find.text('QR payment'), findsNothing);
    expect(find.text("Customer didn't pay"), findsNothing);
    expect(find.text('Done'), findsNothing);

    await t.tap(find.text('Cash received'));
    await t.pumpAndSettle();
    expect(calls, isEmpty);
    await t.tap(find.text('Go back'));
    await t.pumpAndSettle();
    expect(calls, isEmpty);

    await t.tap(find.text('Cash received'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yes, I have the cash'));
    await t.pumpAndSettle();
    expect(calls, <String>['cash']);
  });

  testWidgets("\"Customer didn't pay\" asks first", (WidgetTester t) async {
    final List<String> calls = <String>[];
    await _pumpSheet(t, _trip(), calls: calls);
    await t.tap(find.text("Customer didn't pay"));
    await t.pumpAndSettle();
    expect(calls, isEmpty);
    await t.tap(find.text('Report'));
    await t.pumpAndSettle();
    expect(calls, <String>['report']);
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
              qrImageUrl: 'https://example.com/qr.png',
            ),
          ]),
        ),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        
        home: RiderRideQrPage(tripId: 't1', amountLkr: 850),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.textContaining('850'), findsOneWidget);
    expect(find.textContaining('12345678'), findsNothing);
    expect(find.textContaining('Bank of Ceylon'), findsNothing);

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
