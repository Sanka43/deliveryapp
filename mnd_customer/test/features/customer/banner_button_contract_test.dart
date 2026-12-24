@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/customer/domain/banner_button.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_banners_provider.dart';

/// Same fixture the rules contract test writes through the emulator
/// (tools/firestore_rules_tests/banner_button_contract.test.mjs).
const String _fixturePath =
    '../tools/firestore_rules_tests/fixtures/banner_button_admin_save.json';

void main() {
  final Map<String, dynamic> fixture =
      jsonDecode(File(_fixturePath).readAsStringSync()) as Map<String, dynamic>;
  final List<dynamic> cases = fixture['cases'] as List<dynamic>;

  test(
      'fixture has cases', () => expect(cases.length, greaterThanOrEqualTo(4)));

  for (final dynamic raw in cases) {
    final Map<String, dynamic> c = raw as Map<String, dynamic>;
    test('admin save "${c['id']}" parses to the same values', () {
      final Map<String, dynamic> docMap = c['doc'] as Map<String, dynamic>;
      final BannerButton? b = CustomerBanner.fromMap(docMap).button;
      final Map<String, dynamic>? e = c['expected'] as Map<String, dynamic>?;
      if (e == null) {
        expect(b, isNull);
        return;
      }
      expect(b, isNotNull);
      expect(b!.text, e['text']);
      expect(b.actionType.name, e['actionType']);
      expect(b.actionValue, e['actionValue']);
      expect(b.position, e['position']);
      expect(b.alignment, kBannerButtonPositions[e['position']]);
      expect(
        b.offset,
        Offset(
            (e['offsetX'] as num).toDouble(), (e['offsetY'] as num).toDouble()),
      );
      expect(b.bg, Color(int.parse(e['bg'] as String, radix: 16)));
      expect(b.fg, Color(int.parse(e['fg'] as String, radix: 16)));
      expect(b.radius, (e['radius'] as num).toDouble());
      expect(b.size, e['size']);
      expect(b.sizeSpec.height, (e['height'] as num).toDouble());
      expect(b.outline, e['outline']);
    });
  }
}
