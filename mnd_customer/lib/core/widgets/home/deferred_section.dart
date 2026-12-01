import 'dart:async';

import 'package:flutter/material.dart';

/// Builds [child] only after [delay], so heavy below-the-fold sections don't
/// start their Firestore listeners / image loads while the first screen and
/// the Jobs / Rides taps are still competing for the network and UI thread.
class DeferredSection extends StatefulWidget {
  const DeferredSection({
    required this.child,
    this.delay = const Duration(milliseconds: 1500),
    super.key,
  });

  final Widget child;
  final Duration delay;

  @override
  State<DeferredSection> createState() => _DeferredSectionState();
}

class _DeferredSectionState extends State<DeferredSection> {
  Timer? _timer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) {
        setState(() => _ready = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _ready ? widget.child : const SizedBox.shrink();
  }
}
