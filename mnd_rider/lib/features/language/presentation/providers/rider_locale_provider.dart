import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/features/language/data/rider_locale_remote.dart';
import 'package:mnd_rider/features/language/domain/rider_language.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kRiderLocalePrefKey = 'mnd_rider_locale';
const String kRiderLanguagePromptSeenKey = 'mnd_rider_language_prompt_seen';

/// Phone locales; overridable in tests.
final Provider<List<Locale>> phoneLocalesProvider = Provider<List<Locale>>(
  (Ref ref) => WidgetsBinding.instance.platformDispatcher.locales,
);

class RiderLocaleState {
  const RiderLocaleState({required this.language, required this.followsPhone});

  final RiderLanguage language;

  /// True when nothing is saved and the phone language decides.
  final bool followsPhone;
}

final AsyncNotifierProvider<RiderLocaleNotifier, RiderLocaleState>
    localeProvider =
    AsyncNotifierProvider<RiderLocaleNotifier, RiderLocaleState>(
      RiderLocaleNotifier.new,
    );

class RiderLocaleNotifier extends AsyncNotifier<RiderLocaleState> {
  @override
  Future<RiderLocaleState> build() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return _state(prefs.getString(kRiderLocalePrefKey));
  }

  RiderLocaleState _state(String? saved) => RiderLocaleState(
    language: resolveRiderLanguage(saved, ref.read(phoneLocalesProvider)),
    followsPhone: RiderLanguage.fromCode(saved) == null,
  );

  Future<void> setLanguage(RiderLanguage language) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(kRiderLocalePrefKey, language.code);
    state = AsyncData<RiderLocaleState>(_state(language.code));
    await _pushRemote();
  }

  /// Back to the phone default: removes the saved value (never writes '').
  Future<void> followPhone() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(kRiderLocalePrefKey);
    state = AsyncData<RiderLocaleState>(_state(null));
    // Rules deny deleting `locale`: write the resolved phone language instead.
    await _pushRemote();
  }

  /// Once after sign-in: write only if the doc value differs.
  Future<void> syncAfterSignIn() async {
    final RiderLocaleState s = await future;
    try {
      final String? remote = await ref.read(riderLocaleRemoteProvider).read();
      if (remote != s.language.code) {
        await ref.read(riderLocaleRemoteProvider).write(s.language);
      }
    } catch (_) {
      // Offline or denied: the local choice still applies; retried next sign-in.
    }
  }

  Future<void> _pushRemote() async {
    final RiderLanguage? lang = state.valueOrNull?.language;
    if (lang == null) return;
    try {
      await ref.read(riderLocaleRemoteProvider).write(lang);
    } catch (_) {
      // Best effort; syncAfterSignIn repairs it later.
    }
  }
}

/// Whether the one-time first-run language screen should show.
final AsyncNotifierProvider<LanguagePromptNotifier, bool>
    languagePromptPendingProvider =
    AsyncNotifierProvider<LanguagePromptNotifier, bool>(
      LanguagePromptNotifier.new,
    );

class LanguagePromptNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(kRiderLanguagePromptSeenKey) ?? false);
  }

  Future<void> markSeen() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kRiderLanguagePromptSeenKey, true);
    state = const AsyncData<bool>(false);
  }
}
