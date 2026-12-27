import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/features/language/domain/rider_language.dart';
import 'package:mnd_rider/features/language/presentation/providers/rider_locale_provider.dart';
import 'package:mnd_rider/features/language/presentation/widgets/language_options.dart';
import 'package:mnd_rider/l10n/l10n.dart';

/// Shows a skippable language screen once, on top of the app, then never again.
class FirstRunLanguageGate extends ConsumerWidget {
  const FirstRunLanguageGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool pending =
        ref.watch(languagePromptPendingProvider).valueOrNull ?? false;
    if (!pending) return child;
    return const FirstRunLanguageScreen();
  }
}

class FirstRunLanguageScreen extends ConsumerWidget {
  const FirstRunLanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RiderLanguage current =
        ref.watch(localeProvider).valueOrNull?.language ?? RiderLanguage.en;
    final LanguagePromptNotifier prompt = ref.read(
      languagePromptPendingProvider.notifier,
    );
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: prompt.markSeen,
                  child: Text(context.l10n.skipButton),
                ),
              ),
              const SizedBox(height: 16),
              const Icon(Icons.translate_rounded, size: 48),
              const SizedBox(height: 16),
              Text(
                context.l10n.languagePickerTitle,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.languagePickerSubtitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              LanguageOptions(
                selected: current,
                onSelected: (RiderLanguage l) =>
                    ref.read(localeProvider.notifier).setLanguage(l),
              ),
              const Spacer(),
              FilledButton(
                onPressed: prompt.markSeen,
                child: Text(context.l10n.continueButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
