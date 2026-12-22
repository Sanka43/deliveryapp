import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mnd_delivery_app/core/services/app_update_service.dart';
import 'package:mnd_delivery_app/core/widgets/app_update_dialog.dart';

/// Blocks the whole app behind an update popup while a newer version is
/// available.
///
/// It sits above the router, so a redirect cannot drop the popup. A failed
/// check (offline, not installed from Play) never blocks the app.
class AppUpdateGate extends StatefulWidget {
  const AppUpdateGate({
    required this.child,
    super.key,
    this.check = checkForAppUpdate,
    this.isBusy,
  });

  final Widget child;
  final Future<RequiredAppUpdate?> Function() check;

  /// True during a ride or delivery. Coming back to an app that is already
  /// open then does not check, so the popup cannot interrupt the job.
  final bool Function()? isBusy;

  /// How long an open app goes before it is checked again on return.
  static const Duration recheckAfter = Duration(hours: 6);

  @override
  State<AppUpdateGate> createState() => _AppUpdateGateState();
}

class _AppUpdateGateState extends State<AppUpdateGate>
    with WidgetsBindingObserver {
  RequiredAppUpdate? _update;
  DateTime? _lastCheck;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final DateTime? last = _lastCheck;
    if (last != null &&
        DateTime.now().difference(last) < AppUpdateGate.recheckAfter) {
      return;
    }
    if (widget.isBusy?.call() ?? false) return;
    _check();
  }

  /// Back leaves the app instead of moving the screens behind the popup.
  @override
  Future<bool> didPopRoute() async {
    if (_update == null) return false;
    await SystemNavigator.pop();
    return true;
  }

  Future<void> _check() async {
    if (_checking || _update != null) return;
    _checking = true;
    try {
      final RequiredAppUpdate? update = await widget.check();
      _lastCheck = DateTime.now();
      if (update != null && mounted) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _update = update);
      }
    } catch (e) {
      debugPrint('App update check skipped: $e');
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final RequiredAppUpdate? update = _update;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ExcludeFocus(excluding: update != null, child: widget.child),
        if (update != null) ...<Widget>[
          const ModalBarrier(dismissible: false, color: Colors.black54),
          AppUpdateDialog(message: update.message, onUpdate: update.start),
        ],
      ],
    );
  }
}
