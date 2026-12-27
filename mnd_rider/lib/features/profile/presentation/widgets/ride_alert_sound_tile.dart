import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mnd_rider/core/notifications/ride_alert_player.dart';
import 'package:mnd_rider/core/notifications/ride_alert_sound.dart';
import 'package:mnd_rider/features/profile/presentation/widgets/rider_settings_tile.dart';

/// "Ride alert sound" setting: opens a picker with a Preview per sound.
class RideAlertSoundTile extends StatefulWidget {
  const RideAlertSoundTile({super.key});

  @override
  State<RideAlertSoundTile> createState() => _RideAlertSoundTileState();
}

class _RideAlertSoundTileState extends State<RideAlertSoundTile> {
  RideAlertSound? _current;

  @override
  void initState() {
    super.initState();
    RideAlertSoundStore.read().then((RideAlertSound s) {
      if (mounted) {
        setState(() => _current = s);
      }
    });
  }

  Future<void> _openPicker() async {
    final RideAlertSound? picked = await showModalBottomSheet<RideAlertSound>(
      context: context,
      showDragHandle: true,
      builder: (_) =>
          _RideAlertSoundSheet(initial: _current ?? RideAlertSound.fallback),
    );
    if (picked == null) {
      return;
    }
    await RideAlertSoundStore.write(picked);
    if (mounted) {
      setState(() => _current = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RiderSettingsTile(
      icon: Icons.music_note_outlined,
      title: context.l10n.rideAlertSound,
      subtitle: _current?.label ?? '…',
      trailing: const Icon(Icons.chevron_right),
      onTap: _openPicker,
    );
  }
}

class _RideAlertSoundSheet extends StatefulWidget {
  const _RideAlertSoundSheet({required this.initial});

  final RideAlertSound initial;

  @override
  State<_RideAlertSoundSheet> createState() => _RideAlertSoundSheetState();
}

class _RideAlertSoundSheetState extends State<_RideAlertSoundSheet> {
  final RideAlertPlayer _player = RideAlertPlayer();
  late RideAlertSound _selected = widget.initial;

  @override
  void dispose() {
    // Leaving the sheet always silences a preview.
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              context.l10n.rideAlertSound,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          RadioGroup<RideAlertSound>(
            groupValue: _selected,
            onChanged: (RideAlertSound? v) {
              if (v != null) {
                setState(() => _selected = v);
              }
            },
            child: Column(
              children: <Widget>[
                for (final RideAlertSound s in RideAlertSound.values)
                  RadioListTile<RideAlertSound>(
                    value: s,
                    title: Text(s.label),
                    secondary: TextButton.icon(
                      onPressed: () => _player.preview(s),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(context.l10n.previewButton),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(_selected),
              child: Text(context.l10n.saveButton),
            ),
          ),
        ],
      ),
    );
  }
}
