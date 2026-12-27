import 'package:flutter/material.dart';
import 'package:mnd_rider/features/language/domain/rider_language.dart';

/// Radio list of the three languages. [selected] null = none highlighted.
class LanguageOptions extends StatelessWidget {
  const LanguageOptions({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final RiderLanguage? selected;
  final ValueChanged<RiderLanguage> onSelected;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<RiderLanguage>(
      groupValue: selected,
      onChanged: (RiderLanguage? v) {
        if (v != null) onSelected(v);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final RiderLanguage l in RiderLanguage.values)
            RadioListTile<RiderLanguage>(
              key: ValueKey<String>('language-${l.code}'),
              value: l,
              title: Text(l.nativeName),
            ),
        ],
      ),
    );
  }
}
