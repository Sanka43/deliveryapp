import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/features/language/domain/rider_language.dart';
import 'package:mnd_rider/features/language/presentation/providers/rider_locale_provider.dart';
import 'package:mnd_rider/features/language/presentation/widgets/language_options.dart';
import 'package:mnd_rider/features/profile/presentation/widgets/rider_settings_tile.dart';
import 'package:mnd_rider/l10n/l10n.dart';

class LanguageSettingTile extends ConsumerWidget {
  const LanguageSettingTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RiderLocaleState? s = ref.watch(localeProvider).valueOrNull;
    final String subtitle = s == null
        ? ''
        : s.followsPhone
        ? '${context.l10n.languageFollowPhone} · ${s.language.nativeName}'
        : s.language.nativeName;
    return RiderSettingsTile(
      key: const ValueKey<String>('language-setting-tile'),
      icon: Icons.translate_rounded,
      title: context.l10n.languageSettingTitle,
      subtitle: subtitle,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(context, ref, s),
    );
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    RiderLocaleState? s,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              title: Text(
                sheet.l10n.languageSettingTitle,
                style: Theme.of(sheet).textTheme.titleMedium,
              ),
            ),
            ListTile(
              key: const ValueKey<String>('language-follow-phone'),
              leading: const Icon(Icons.smartphone_outlined),
              title: Text(sheet.l10n.languageFollowPhone),
              trailing: (s?.followsPhone ?? true)
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                ref.read(localeProvider.notifier).followPhone();
                Navigator.of(sheet).pop();
              },
            ),
            LanguageOptions(
              selected: (s?.followsPhone ?? true) ? null : s?.language,
              onSelected: (RiderLanguage l) {
                ref.read(localeProvider.notifier).setLanguage(l);
                Navigator.of(sheet).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
