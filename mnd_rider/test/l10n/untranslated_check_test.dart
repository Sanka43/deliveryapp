import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `flutter gen-l10n` writes keys missing from si/ta to
/// build/l10n_untranslated.json (see l10n.yaml). CI runs gen-l10n first;
/// locally the test skips when the file has not been generated.
void main() {
  test('build/l10n_untranslated.json lists no keys', () {
    final File f = File('build/l10n_untranslated.json');
    if (!f.existsSync()) {
      markTestSkipped('Run flutter gen-l10n first');
      return;
    }
    final String raw = f.readAsStringSync().trim();
    final Map<String, dynamic> data = raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    final Map<String, Object> missing = <String, Object>{
      for (final MapEntry<String, dynamic> e in data.entries)
        if ((e.value as List<dynamic>).isNotEmpty) e.key: e.value as Object,
    };
    expect(missing, isEmpty, reason: 'Untranslated keys: $missing');
  });
}
