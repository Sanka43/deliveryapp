import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/app/providers/rider_auth_state_provider.dart';
import 'package:mnd_rider/app/providers/theme_mode_provider.dart';
import 'package:mnd_rider/app/widgets/app_update_gate.dart';
import 'package:mnd_rider/core/router/app_router.dart';
import 'package:mnd_rider/core/theme/app_theme.dart';
import 'package:mnd_rider/features/language/presentation/providers/rider_locale_provider.dart';
import 'package:mnd_rider/features/language/presentation/widgets/first_run_language_gate.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:mnd_rider/features/orders/presentation/providers/rider_active_order_provider.dart';
import 'package:mnd_rider/features/shell/presentation/widgets/rider_location_tracking_lifecycle.dart';

class MndRiderApp extends ConsumerWidget {
  const MndRiderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(appRouterProvider);
    final AsyncValue<ThemeMode> themeAsync = ref.watch(themeModeProvider);
    final ThemeMode themeMode = themeAsync.valueOrNull ?? ThemeMode.light;
    final Locale? locale = ref.watch(localeProvider).valueOrNull?.language.locale;
    // Once per sign-in: bring riders/{uid}.locale in line with the app language.
    ref.listen<AsyncValue<User?>>(riderAuthStateProvider, (
      AsyncValue<User?>? prev,
      AsyncValue<User?> next,
    ) {
      final String? uid = next.valueOrNull?.uid;
      if (uid != null && uid != prev?.valueOrNull?.uid) {
        ref.read(localeProvider.notifier).syncAfterSignIn();
      }
    });

    return MaterialApp.router(
      title: 'Brum Driver',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? child) {
        return AppUpdateGate(
          isBusy: () => ref.read(riderIsBusyProvider),
          child: RiderLocationTrackingLifecycle(
            child: FirstRunLanguageGate(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}

void runMndRiderApp() {
  runApp(
    const ProviderScope(
      child: MndRiderApp(),
    ),
  );
}
