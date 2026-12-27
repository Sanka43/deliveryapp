import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every message key in the English template must exist in si and ta with
/// the same placeholders; no stray keys may exist only in a translation.
void main() {
  const String dir = 'lib/l10n';
  final Map<String, dynamic> en = _read('$dir/app_en.arb');
  final Set<String> enKeys = _messageKeys(en);

  for (final String locale in <String>['si', 'ta']) {
    group('app_$locale.arb', () {
      final Map<String, dynamic> tr = _read('$dir/app_$locale.arb');
      final Set<String> trKeys = _messageKeys(tr);

      test('@@locale is $locale', () {
        expect(tr['@@locale'], locale);
      });

      test('has every key in app_en.arb', () {
        expect(enKeys.difference(trKeys), isEmpty,
            reason: 'Missing in app_$locale.arb');
      });

      test('has no keys absent from app_en.arb', () {
        expect(trKeys.difference(enKeys), isEmpty,
            reason: 'Extra keys in app_$locale.arb');
      });

      test('placeholders match English', () {
        final List<String> problems = <String>[];
        for (final String key in enKeys.intersection(trKeys)) {
          final Set<String> want = _placeholders(en[key] as String);
          final Set<String> got = _placeholders(tr[key] as String);
          if (want.length != got.length || !want.containsAll(got)) {
            problems.add('$key: en=$want $locale=$got');
          }
        }
        expect(problems, isEmpty);
      });

      test('no empty translations', () {
        final List<String> empty = trKeys
            .where((String k) => (tr[k] as String).trim().isEmpty)
            .toList();
        expect(empty, isEmpty);
      });
    });
  }
}

Map<String, dynamic> _read(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Set<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((String k) => !k.startsWith('@')).toSet();

/// Placeholder names: `{name}` and `{name, plural|select, ...}`, including
/// ones repeated inside plural/select branches.
Set<String> _placeholders(String message) => RegExp(r'\{\s*([A-Za-z_]\w*)\s*[,}]')
    .allMatches(message)
    .map((RegExpMatch m) => m.group(1)!)
    .toSet();
