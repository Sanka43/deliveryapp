import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mnd_rider/core/theme/app_theme.dart';
import 'package:mnd_rider/features/auth/domain/rider_vehicle_type.dart';
import 'package:mnd_rider/features/delivery_requests/domain/rider_delivery_request.dart';
import 'package:mnd_rider/features/delivery_requests/presentation/widgets/rider_order_request_card.dart';
import 'package:mnd_rider/features/earnings/domain/rider_delivery_stats.dart';
import 'package:mnd_rider/features/earnings/presentation/providers/rider_cash_hold_provider.dart';
import 'package:mnd_rider/features/earnings/presentation/widgets/rider_cash_hold_banner.dart';
import 'package:mnd_rider/features/earnings/presentation/widgets/rider_earnings_stats_grid.dart';
import 'package:mnd_rider/features/profile/data/rider_profile_repository.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile.dart';
import 'package:mnd_rider/features/profile/presentation/pages/rider_renew_documents_page.dart';
import 'package:mnd_rider/l10n/l10n.dart';

/// Golden screens in Sinhala and Tamil, rendered with bundled Noto fonts so
/// the script shapes instead of tofu boxes. Goldens are generated on the CI
/// Linux image (workflow_dispatch update_goldens) and compared only there;
/// other platforms skip, because font rasterising differs per OS.
///
/// Screens show English until their strings move to ARB (T5); the harness is
/// in place so each migration shows up as a golden diff.
const String _latin = 'GoldenLatin';
const String _sinhala = 'GoldenSinhala';
const String _tamil = 'GoldenTamil';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final FontLoader loader = FontLoader(family);
    for (final String f in files) {
      final Uint8List bytes = File('test/l10n/fonts/$f').readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load(_latin, <String>[
    '../../../google_fonts/PlusJakartaSans-Regular.ttf',
    '../../../google_fonts/PlusJakartaSans-Bold.ttf',
    '../../../google_fonts/PlusJakartaSans-ExtraBold.ttf',
  ]);
  // Icons render as boxes unless the SDK's MaterialIcons font is loaded.
  final FontLoader icons = FontLoader('MaterialIcons');
  icons.addFont(
    Future<ByteData>.value(
      ByteData.sublistView(_materialIconsFile().readAsBytesSync()),
    ),
  );
  await icons.load();
  await load(_sinhala, <String>['NotoSansSinhala-Regular.ttf']);
  await load(_tamil, <String>['NotoSansTamil-Regular.ttf']);
}

/// Mirrors the device: Plus Jakarta Sans first, Sinhala/Tamil glyphs from
/// the script font as fallback (Android does the same with its Noto fonts).
/// MaterialIcons from the Flutter SDK: FLUTTER_ROOT (set by `flutter test`),
/// else walk up from flutter_tester (bin/cache/artifacts/engine/...).
File _materialIconsFile() {
  const String rel =
      'bin/cache/artifacts/material_fonts/materialicons-regular.otf';
  final String? root = Platform.environment['FLUTTER_ROOT'];
  final List<Directory> candidates = <Directory>[
    if (root != null) Directory(root),
  ];
  Directory d = File(Platform.resolvedExecutable).parent;
  for (int i = 0; i < 8; i++) {
    candidates.add(d);
    d = d.parent;
  }
  for (final Directory c in candidates) {
    for (final String name in <String>[
      rel,
      rel.replaceFirst('materialicons-regular', 'MaterialIcons-Regular'),
    ]) {
      final File f = File('${c.path}/$name');
      if (f.existsSync()) return f;
    }
  }
  throw StateError('MaterialIcons font not found; set FLUTTER_ROOT');
}

ThemeData _theme(Locale locale) {
  final ThemeData base = AppTheme.light;
  final List<String> fallback = locale.languageCode == 'ta'
      ? const <String>[_tamil, _sinhala]
      : const <String>[_sinhala, _tamil];
  TextTheme apply(TextTheme t) =>
      t.apply(fontFamily: _latin, fontFamilyFallback: fallback);
  // AppBar and button themes hold their own GoogleFonts styles (family
  // `PlusJakartaSans_700` etc.), which are not loaded here and render as
  // Ahem boxes; point them at the bundled fonts too.
  TextStyle? fix(TextStyle? t) =>
      t?.copyWith(fontFamily: _latin, fontFamilyFallback: fallback);
  ButtonStyle? button(ButtonStyle? b) => b?.copyWith(
    textStyle: b.textStyle == null
        ? null
        : WidgetStateProperty.resolveWith(
            (Set<WidgetState> s) => fix(b.textStyle!.resolve(s)),
          ),
  );
  return base.copyWith(
    textTheme: apply(base.textTheme),
    primaryTextTheme: apply(base.primaryTextTheme),
    appBarTheme: base.appBarTheme.copyWith(
      titleTextStyle: fix(base.appBarTheme.titleTextStyle),
      toolbarTextStyle: fix(base.appBarTheme.toolbarTextStyle),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: button(base.filledButtonTheme.style),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: button(base.elevatedButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button(base.outlinedButtonTheme.style),
    ),
    textButtonTheme: TextButtonThemeData(
      style: button(base.textButtonTheme.style),
    ),
    listTileTheme: base.listTileTheme.copyWith(
      titleTextStyle: fix(base.listTileTheme.titleTextStyle),
      subtitleTextStyle: fix(base.listTileTheme.subtitleTextStyle),
    ),
  );
}

Widget _host(
  Locale locale,
  Widget child, {
  List<Override> overrides = const <Override>[],
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _theme(locale),
      home: child,
    ),
  );
}

final RiderDeliveryRequest _offer = RiderDeliveryRequest(
  orderId: 'golden-order',
  vendorName: 'Colombo Bakers',
  deliveryType: RiderDeliveryType.cashOnDelivery,
  pickupAddress: '12 Galle Road, Colombo 03',
  customerAddress: '45 Temple Road, Nugegoda',
  estimatedEarningsLkr: 480,
  distanceToPickupKm: 1.2,
  routeKm: 6.4,
  itemsSummary: '3 items',
);

const RiderProfile _profile = RiderProfile(
  uid: 'golden-rider',
  fullName: 'Golden Rider',
  email: 'rider@example.com',
  phone: '+94770000000',
  nicNumber: '200012345678',
  city: 'Colombo',
  vehicleType: RiderVehicleType.bike,
  vehicleNumber: 'WP BAA-1234',
);

final bool _goldensEnabled =
    Platform.isLinux || Platform.environment['FORCE_GOLDENS'] == 'true';

/// Until a golden is committed, the compare run skips it; the update run
/// (`--update-goldens`) always renders and writes it.
bool _goldenReady(String name) =>
    autoUpdateGoldenFiles || File('test/l10n/goldens/$name.png').existsSync();

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await _loadFonts();
  });

  final Map<String, Widget Function()> screens = <String, Widget Function()>{
    'offer_card': () => Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: RiderOrderRequestCard(
          request: _offer,
          secondsRemaining: 22,
          totalSeconds: 30,
          onAccept: () {},
          onReject: () {},
        ),
      ),
    ),
    'earnings_stats': () => const Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: RiderEarningsStatsGrid(
          stats: RiderDeliveryStats(
            totalDeliveries: 128,
            todayDeliveries: 6,
            weekDeliveries: 31,
            monthDeliveries: 104,
            avgEarningPerTripLkr: 412.5,
            bestDayEarningsLkr: 5200,
            bestDayLabel: 'Sat',
          ),
          weekGrowthPercent: 12.4,
        ),
      ),
    ),
    'cash_settlement_banner': () => const Scaffold(
      // In the app it sits in a Column (unbounded height); a bounded body
      // would stretch it to the full screen.
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(children: <Widget>[RiderCashHoldBanner()]),
      ),
    ),
    'documents': () => const RiderRenewDocumentsPage(),
  };

  final List<Override> overrides = <Override>[
    // The banner renders nothing unless the hold is on.
    riderCashHoldActiveProvider.overrideWithValue(true),
    riderCashOwedProvider.overrideWithValue(7500),
    riderProfileStreamProvider.overrideWith(
      (Ref ref) => Stream<RiderProfile?>.value(_profile),
    ),
  ];

  for (final String lang in <String>['si', 'ta']) {
    for (final MapEntry<String, Widget Function()> s in screens.entries) {
      testWidgets('${s.key} [$lang]', (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _host(Locale(lang), s.value(), overrides: overrides),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${s.key}_$lang.png'),
        );
      }, skip: !_goldensEnabled || !_goldenReady('${s.key}_$lang'));
    }
  }
}
