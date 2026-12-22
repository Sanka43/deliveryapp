import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';

/// Inline 4-digit Start PIN entry shown after "Arrived". Submits on its own
/// once the 4th digit is typed; there is no Start button.
class RideStartPinField extends StatefulWidget {
  const RideStartPinField({
    super.key,
    required this.onSubmit,
    this.lockDuration = const Duration(minutes: 2),
  });

  /// Sends the PIN to the server. Return the outcome to drive the UI.
  final Future<RideStartOutcome> Function(String pin) onSubmit;
  final Duration lockDuration;

  @override
  State<RideStartPinField> createState() => _RideStartPinFieldState();
}

class _RideStartPinFieldState extends State<RideStartPinField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _busy = false;
  String? _error;
  Timer? _lockTimer;

  bool get _locked => _lockTimer?.isActive ?? false;

  @override
  void dispose() {
    _lockTimer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _onChanged(String value) async {
    if (_error != null) {
      setState(() => _error = null);
    }
    if (value.length != 4 || _busy || _locked) {
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    final RideStartOutcome outcome = await widget.onSubmit(value);
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      if (outcome.isSuccess) {
        return;
      }
      _controller.clear();
      if (outcome.isLocked) {
        _error = 'Too many wrong PINs. Try again in 2 minutes.';
        _lockTimer?.cancel();
        _lockTimer = Timer(widget.lockDuration, () {
          if (mounted) {
            setState(() => _error = null);
          }
        });
      } else if (outcome.requiresPin) {
        _error = 'Wrong PIN. Ask the passenger to check their BRUM app.';
      } else {
        _error = outcome.error;
      }
    });
    if (!outcome.isSuccess && !_locked) {
      _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool enabled = !_busy && !_locked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Enter the 4-digit Start PIN',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Ask the passenger for the PIN in their BRUM app. '
          'The trip starts when it matches.',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('ride_start_pin_input'),
          controller: _controller,
          focusNode: _focus,
          enabled: enabled,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 4,
          autofillHints: const <String>[AutofillHints.oneTimeCode],
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          style: const TextStyle(
            fontSize: 28,
            letterSpacing: 16,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: '••••',
            errorText: _error,
            errorMaxLines: 2,
            border: const OutlineInputBorder(),
            suffixIcon: _busy
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
          onChanged: _onChanged,
        ),
      ],
    );
  }
}
