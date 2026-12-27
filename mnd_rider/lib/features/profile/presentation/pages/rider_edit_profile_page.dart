import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/features/auth/presentation/rider_auth_issue_text.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/auth/domain/rider_vehicle_type.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_photo_picker_tile.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile_edit_form.dart';
import 'package:mnd_rider/features/profile/presentation/providers/rider_profile_edit_provider.dart';

class RiderEditProfilePage extends ConsumerStatefulWidget {
  const RiderEditProfilePage({super.key, required this.initialProfile});

  final RiderProfile initialProfile;

  @override
  ConsumerState<RiderEditProfilePage> createState() =>
      _RiderEditProfilePageState();
}

class _RiderEditProfilePageState extends ConsumerState<RiderEditProfilePage> {
  late final RiderProfileEditForm _seed;
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _nic;
  late final TextEditingController _city;
  late final TextEditingController _vehicleNumber;
  RiderVehicleType _vehicleType = RiderVehicleType.bike;
  Uint8List? _profileBytes;

  @override
  void initState() {
    super.initState();
    _seed = RiderProfileEditForm.fromProfile(widget.initialProfile);
    _vehicleType = _seed.vehicleType;
    _name = TextEditingController(text: _seed.fullName);
    _phone = TextEditingController(text: _seed.phoneLocal);
    _nic = TextEditingController(text: _seed.nicNumber);
    _city = TextEditingController(text: _seed.city);
    _vehicleNumber = TextEditingController(text: _seed.vehicleNumber);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _nic.dispose();
    _city.dispose();
    _vehicleNumber.dispose();
    super.dispose();
  }

  RiderProfileEditForm _buildForm() {
    return RiderProfileEditForm(
      fullName: _name.text,
      phoneLocal: _phone.text,
      nicNumber: _nic.text,
      city: _city.text,
      vehicleType: _vehicleType,
      vehicleNumber: _vehicleNumber.text,
      newProfilePhotoBytes: _profileBytes,
    );
  }

  String? _fieldError(String key) {
    final RiderAuthIssueCode? code = ref
        .watch(riderProfileEditProvider(_seed))
        .fieldErrors[key];
    return code == null ? null : context.l10n.authIssueCode(code);
  }

  Future<void> _save() async {
    ref.read(riderProfileEditProvider(_seed).notifier).updateForm(_buildForm());
    final bool ok = await ref
        .read(riderProfileEditProvider(_seed).notifier)
        .submit();
    if (!mounted) {
      return;
    }
    if (ok) {
      showRiderSnackBar(context, context.l10n.profileUpdated);
      context.pop();
      return;
    }
    final String? err = ref.read(riderProfileEditProvider(_seed)).errorMessage;
    if (err != null) {
      showRiderSnackBar(context, err);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final RiderProfileEditState editState = ref.watch(
      riderProfileEditProvider(_seed),
    );
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.editProfileTitle),
        actions: <Widget>[
          TextButton(
            onPressed: editState.isLoading ? null : _save,
            child: editState.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    context.l10n.saveButton,
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          12,
          AppSpacing.screenPadding,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (_profileBytes == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Center(
                      child: Container(
                        width: 88,
                        height: 88,
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.primary, width: 2),
                        ),
                        child: CircleAvatar(
                          backgroundColor: cs.primaryContainer,
                          backgroundImage:
                              (widget
                                      .initialProfile
                                      .profilePhotoUrl
                                      ?.isNotEmpty ??
                                  false)
                              ? NetworkImage(
                                  widget.initialProfile.profilePhotoUrl!,
                                )
                              : null,
                          child:
                              (widget
                                      .initialProfile
                                      .profilePhotoUrl
                                      ?.isNotEmpty ??
                                  false)
                              ? null
                              : Icon(
                                  Icons.person_rounded,
                                  size: 40,
                                  color: cs.primary,
                                ),
                        ),
                      ),
                    ),
                  ),
                RiderPhotoPickerTile(
                  label: context.l10n.profilePhotoLabel,
                  hint: context.l10n.tapToChangePhoto,
                  bytes: _profileBytes,
                  icon: Icons.person_outline,
                  onPicked: (Uint8List data) =>
                      setState(() => _profileBytes = data),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  context.l10n.personalDetails,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: context.l10n.fullNameLabel,
                    errorText: _fieldError('fullName'),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '+94',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _phone,
                        readOnly: true,
                        enableInteractiveSelection: false,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: context.l10n.mobileVerifiedLabel,
                          hintText: '771234567',
                          suffixIcon: Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: cs.onSurfaceVariant,
                          ),
                          helperText: context.l10n.phoneChangeNeedsOtp,
                          helperMaxLines: 2,
                          errorText: _fieldError('phone'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nic,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: context.l10n.nicNumberLabel,
                    errorText: _fieldError('nicNumber'),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _city,
                  decoration: InputDecoration(
                    labelText: context.l10n.cityLabel,
                    errorText: _fieldError('city'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  context.l10n.vehicleDetails,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: RiderVehicleType.values.map((
                    RiderVehicleType type,
                  ) {
                    final bool selected = _vehicleType == type;
                    return ChoiceChip(
                      label: Text(
                        type.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected ? cs.onPrimary : cs.onSurface,
                        ),
                      ),
                      selected: selected,
                      selectedColor: cs.primary,
                      backgroundColor: cs.surfaceContainerLow,
                      side: BorderSide(
                        color: selected ? cs.primary : cs.outlineVariant,
                      ),
                      onSelected: (_) => setState(() => _vehicleType = type),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _vehicleNumber,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: context.l10n.vehicleNumberLabel,
                    errorText: _fieldError('vehicleNumber'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          RiderPrimaryCta(
            label: editState.isLoading
                ? context.l10n.savingEllipsis
                : context.l10n.saveChanges,
            icon: Icons.check_rounded,
            busy: editState.isLoading,
            color: cs.primary,
            foregroundColor: cs.onPrimary,
            height: AppSpacing.touchMin,
            onPressed: editState.isLoading ? null : _save,
          ),
        ],
      ),
    );
  }
}
