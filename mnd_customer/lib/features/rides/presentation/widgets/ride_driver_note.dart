import 'package:flutter/material.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';

/// "+ Add note for driver" until tapped; then a 2-line field. A saved note
/// shows as a one-line preview on the button.
class RideDriverNote extends StatelessWidget {
  const RideDriverNote({
    super.key,
    required this.controller,
    required this.open,
    required this.onOpen,
    required this.onDone,
  });

  final TextEditingController controller;
  final bool open;
  final VoidCallback onOpen;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    if (!open) {
      final String note = controller.text.trim();
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: onOpen,
          icon: Icon(
            note.isEmpty ? Icons.add_rounded : Icons.edit_note_rounded,
            size: 18,
            color: RidesColors.accentDark,
          ),
          label: Text(
            note.isEmpty ? 'Add note for driver' : 'Note: $note',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: RidesColors.accentDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      );
    }
    final BorderRadius radius = BorderRadius.circular(RidesSheet.buttonRadius);
    return TextField(
      controller: controller,
      autofocus: controller.text.isEmpty,
      minLines: 2,
      maxLines: 2,
      maxLength: 200,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onDone(),
      style: textTheme.bodyMedium?.copyWith(
        color: RidesColors.ink,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: RidesColors.tile,
        counterText: '',
        hintText: 'Note for driver (optional)',
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: RidesColors.muted,
          fontWeight: FontWeight.w500,
        ),
        suffixIcon: IconButton(
          tooltip: 'Done',
          onPressed: onDone,
          icon: const Icon(Icons.check_rounded, color: RidesColors.accentDark),
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: RidesColors.accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(12),
      ),
    );
  }
}
