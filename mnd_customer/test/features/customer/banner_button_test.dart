import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/customer/domain/banner_button.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_banners_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/widgets/home/banner_overlay_button.dart';

Map<String, dynamic> _valid() => <String, dynamic>{
      'enabled': true,
      'text': 'Order now',
      'action': <String, dynamic>{'type': 'route', 'value': '/customer/food'},
      'position': 'bottomRight',
      'offset': <String, dynamic>{'x': 10, 'y': -20},
      'style': <String, dynamic>{
        'bg': '#112233',
        'fg': '#FFFFFF',
        'radius': 8,
        'size': 'l',
        'variant': 'outline',
      },
    };

void main() {
  group('BannerButton.tryParse', () {
    test('parses a full valid map', () {
      final BannerButton b = BannerButton.tryParse(_valid())!;
      expect(b.text, 'Order now');
      expect(b.actionType, BannerButtonActionType.route);
      expect(b.alignment, Alignment.bottomRight);
      expect(b.offset, const Offset(10, -20));
      expect(b.bg, const Color(0xFF112233));
      expect(b.radius, 8);
      expect(b.sizeSpec.height, 48);
      expect(b.outline, isTrue);
    });

    test('null / disabled / empty / bad action -> no button', () {
      expect(BannerButton.tryParse(null), isNull);
      expect(BannerButton.tryParse('x'), isNull);
      expect(BannerButton.tryParse(_valid()..['enabled'] = false), isNull);
      expect(BannerButton.tryParse(_valid()..['text'] = '  '), isNull);
      expect(BannerButton.tryParse(_valid()..['text'] = 'a' * 41), isNull);
      expect(BannerButton.tryParse(_valid()..remove('action')), isNull);
      expect(
        BannerButton.tryParse(_valid()
          ..['action'] = <String, dynamic>{
            'type': 'url',
            'value': 'http://x.lk'
          }),
        isNull,
      );
      expect(
        BannerButton.tryParse(_valid()
          ..['action'] = <String, dynamic>{'type': 'route', 'value': 'food'}),
        isNull,
      );
      expect(
        BannerButton.tryParse(_valid()
          ..['action'] = <String, dynamic>{'type': 'js', 'value': '/x'}),
        isNull,
      );
    });

    test('https url accepted; bad style fields fall back and clamp', () {
      final BannerButton b = BannerButton.tryParse(<String, dynamic>{
        'enabled': true,
        'text': 'Visit',
        'action': <String, dynamic>{'type': 'url', 'value': 'https://mnd.lk'},
        'position': 'nowhere',
        'offset': <String, dynamic>{'x': 999, 'y': 'a'},
        'style': <String, dynamic>{'bg': 'red', 'radius': 99, 'size': 'xl'},
      })!;
      expect(b.actionType, BannerButtonActionType.url);
      expect(b.position, 'bottomLeft');
      expect(b.offset, const Offset(200, 0));
      expect(b.bg, const Color(0xFFFF8A00));
      expect(b.radius, 32);
      expect(b.size, 'm');
      expect(b.outline, isFalse);
    });

    test('old banner docs load with no button', () {
      final CustomerBanner banner =
          CustomerBanner.fromMap(<String, dynamic>{'title': 'Hi'});
      expect(banner.button, isNull);
      expect(banner.title, 'Hi');
      expect(
        CustomerBanner.fromMap(<String, dynamic>{'button': _valid()}).button,
        isNotNull,
      );
    });
  });

  testWidgets('renders at position + offset with size spec, taps', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    final BannerButton b = BannerButton.tryParse(_valid())!;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 360,
            height: 270,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: BannerOverlayButton(
                    button: b,
                    onPressed: () => taps++,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final Finder btn =
        find.byKey(const ValueKey<String>('banner-overlay-button'));
    expect(find.text('Order now'), findsOneWidget);
    final Rect stage = tester.getRect(find.byType(Stack).last);
    final Rect r = tester.getRect(btn);
    expect(r.height, 48);
    expect(r.right, closeTo(stage.right - kBannerButtonInset + 10, 0.01));
    expect(r.bottom, closeTo(stage.bottom - kBannerButtonInset - 20, 0.01));
    await tester.tap(btn);
    expect(taps, 1);
  });
}
