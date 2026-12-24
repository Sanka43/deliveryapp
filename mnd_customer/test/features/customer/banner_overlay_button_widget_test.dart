import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/features/customer/domain/banner_button.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_banners_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/widgets/home/banner_overlay_button.dart';
import 'package:mnd_delivery_app/features/customer/presentation/widgets/home/home_dispatch_hero.dart';
import 'package:mnd_delivery_app/features/offers/presentation/providers/customer_offers_provider.dart';
import 'package:mnd_delivery_app/features/offers/domain/customer_offer.dart';

final Finder _btn = find.byKey(const ValueKey<String>('banner-overlay-button'));

BannerButton _make({
  String position = 'center',
  String size = 'm',
  String variant = 'filled',
  String type = 'route',
  String value = '/customer/food',
}) =>
    BannerButton.tryParse(<String, dynamic>{
      'enabled': true,
      'text': 'Tap me',
      'action': <String, dynamic>{'type': type, 'value': value},
      'position': position,
      'offset': <String, dynamic>{'x': 0, 'y': 0},
      'style': <String, dynamic>{
        'bg': '#112233',
        'fg': '#FFFFFF',
        'radius': 8,
        'size': size,
        'variant': variant,
      },
    })!;

Widget _stage(BannerButton b) => MaterialApp(
      home: Center(
        child: SizedBox(
          width: 360,
          height: 270,
          child: Stack(
            children: <Widget>[
              Positioned.fill(child: BannerOverlayButton(button: b)),
            ],
          ),
        ),
      ),
    );

void main() {
  group('positions', () {
    const double w = 360, h = 270, inset = kBannerButtonInset;
    final Map<String, Alignment> want = <String, Alignment>{
      'topLeft': Alignment.topLeft,
      'topCenter': Alignment.topCenter,
      'topRight': Alignment.topRight,
      'centerLeft': Alignment.centerLeft,
      'center': Alignment.center,
      'centerRight': Alignment.centerRight,
      'bottomLeft': Alignment.bottomLeft,
      'bottomCenter': Alignment.bottomCenter,
      'bottomRight': Alignment.bottomRight,
    };
    test('all 9 keys map to the right Alignment', () {
      expect(kBannerButtonPositions.length, 9);
      want.forEach((String k, Alignment a) {
        expect(_make(position: k).alignment, a, reason: k);
      });
    });
    for (final MapEntry<String, Alignment> e in want.entries) {
      testWidgets('${e.key} is placed on screen at that alignment',
          (WidgetTester tester) async {
        await tester.pumpWidget(_stage(_make(position: e.key)));
        final Rect stage = tester.getRect(find.byType(Stack).last);
        final Rect r = tester.getRect(_btn);
        // Expected top-left inside the inset box, per Alignment maths.
        final double innerW = w - 2 * inset, innerH = h - 2 * inset;
        final double ex =
            stage.left + inset + (innerW - r.width) * (e.value.x + 1) / 2;
        final double ey =
            stage.top + inset + (innerH - r.height) * (e.value.y + 1) / 2;
        expect(r.left, closeTo(ex, 0.01), reason: e.key);
        expect(r.top, closeTo(ey, 0.01), reason: e.key);
      });
    }
  });

  for (final MapEntry<String, double> s
      in <String, double>{'s': 32, 'm': 40, 'l': 48}.entries) {
    testWidgets('size ${s.key} height ${s.value}', (WidgetTester tester) async {
      await tester.pumpWidget(_stage(_make(size: s.key)));
      expect(tester.getSize(_btn).height, s.value);
    });
  }

  testWidgets('outline has border + transparent fill; filled has bg',
      (WidgetTester tester) async {
    await tester.pumpWidget(_stage(_make(variant: 'outline')));
    Material m = tester.widget<Material>(_btn);
    RoundedRectangleBorder shape = m.shape! as RoundedRectangleBorder;
    expect(m.color, Colors.transparent);
    expect(shape.side.style, BorderStyle.solid);
    expect(shape.side.color, const Color(0xFF112233));
    expect(shape.side.width, kBannerButtonBorderWidth);

    await tester.pumpWidget(_stage(_make()));
    m = tester.widget<Material>(_btn);
    shape = m.shape! as RoundedRectangleBorder;
    expect(m.color, const Color(0xFF112233));
    expect(shape.side, BorderSide.none);
  });

  testWidgets('route tap pushes via go_router', (WidgetTester tester) async {
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
            body: SizedBox(
              width: 360,
              height: 270,
              child: Stack(children: <Widget>[
                Positioned.fill(
                  child: BannerOverlayButton(button: _make()),
                ),
              ]),
            ),
          ),
        ),
        GoRoute(
          path: '/customer/food',
          builder: (_, __) => const Scaffold(body: Text('FOOD PAGE')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(_btn);
    await tester.pumpAndSettle();
    expect(find.text('FOOD PAGE'), findsOneWidget);
    // push (not go): back returns to the banner.
    expect(router.canPop(), isTrue);
  });

  testWidgets('https tap launches externally', (WidgetTester tester) async {
    final List<MethodCall> calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (MethodCall call) async {
        calls.add(call);
        return true;
      },
    );
    await tester.pumpWidget(
      _stage(_make(type: 'url', value: 'https://mnd.lk/promo')),
    );
    await tester.tap(_btn);
    await tester.pump();
    final MethodCall launch =
        calls.firstWhere((MethodCall c) => c.method == 'launch');
    final Map<Object?, Object?> args =
        launch.arguments as Map<Object?, Object?>;
    expect(args['url'], 'https://mnd.lk/promo');
    // externalApplication: no in-app browser / web view.
    expect(args['useSafariVC'], isFalse);
    expect(args['useWebView'], isFalse);
  });

  group('HomeDispatchHero', () {
    Future<void> pumpHero(WidgetTester tester, CustomerBanner banner) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            customerBannersProvider.overrideWith(
              (Ref ref) => Stream<List<CustomerBanner>>.value(
                <CustomerBanner>[banner],
              ),
            ),
            customerLiveOffersProvider.overrideWith(
              (Ref ref) => Stream<List<CustomerOffer>>.value(
                const <CustomerOffer>[],
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(child: HomeDispatchHero())),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    Future<void> disposeHero(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    }

    testWidgets('banner without button renders as before (CTA, no overlay)',
        (WidgetTester tester) async {
      await pumpHero(
        tester,
        CustomerBanner.fromMap(<String, dynamic>{
          'title': 'Legacy promo',
          'ctaLabel': 'Shop now',
          'active': true,
        }),
      );
      expect(find.text('Legacy promo'), findsOneWidget);
      expect(find.text('Shop now'), findsOneWidget);
      expect(find.byType(BannerOverlayButton), findsNothing);
      await disposeHero(tester);
    });

    testWidgets('banner with button shows overlay and hides legacy CTA',
        (WidgetTester tester) async {
      await pumpHero(
        tester,
        CustomerBanner.fromMap(<String, dynamic>{
          'title': 'New promo',
          'ctaLabel': 'Shop now',
          'active': true,
          'button': <String, dynamic>{
            'enabled': true,
            'text': 'Order now',
            'action': <String, dynamic>{'type': 'route', 'value': '/x'},
            'position': 'bottomRight',
            'offset': <String, dynamic>{'x': 0, 'y': 0},
            'style': <String, dynamic>{
              'bg': '#FF8A00',
              'fg': '#FFFFFF',
              'radius': 12,
              'size': 'm',
              'variant': 'filled',
            },
          },
        }),
      );
      expect(find.byType(BannerOverlayButton), findsOneWidget);
      expect(find.text('Order now'), findsOneWidget);
      expect(find.text('Shop now'), findsNothing);
      await disposeHero(tester);
    });
  });
}
