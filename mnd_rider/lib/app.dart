import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/app/providers/theme_mode_provider.dart';
import 'package:mnd_rider/app/widgets/app_update_gate.dart';
import 'package:mnd_rider/core/router/app_router.dart';
import 'package:mnd_rider/core/theme/app_theme.dart';
import 'package:mnd_rider/features/orders/presentation/providers/rider_active_order_provider.dart';
import 'package:mnd_rider/features/shell/presentation/widgets/rider_location_tracking_lifecycle.dart';

class MndRiderApp extends ConsumerWidget {
  const MndRiderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(appRouterProvider);
    final AsyncValue<ThemeMode> themeAsync = ref.watch(themeModeProvider);
    final ThemeMode themeMode = themeAsync.valueOrNull ?? ThemeMode.light;

    return MaterialApp.router(
      title: 'Brum Driver',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (BuildContext context, Widget? child) {
        return AppUpdateGate(
          isBusy: () => ref.read(riderIsBusyProvider),
          child: RiderLocationTrackingLifecycle(
            child: child ?? const SizedBox.shrink(),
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
