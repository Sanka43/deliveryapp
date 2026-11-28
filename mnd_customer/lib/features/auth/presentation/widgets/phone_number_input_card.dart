import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';

/// A unified single-container phone number input card matching the reference UI.
///
/// Features:
/// - Fixed Sri Lanka country badge (`🇱🇰 +94`) locked for local operations.
/// - Sleek vertical divider.
/// - Clean text field with custom hint, formatting, and clear button.
/// - Unified focus, hover, and error highlights.
class PhoneNumberInputCard extends StatefulWidget {
  const PhoneNumberInputCard({
    super.key,
    required this.controller,
    required this.focusNode,
    this.selectedDialCode = '+94',
    this.onDialCodeChanged,
    this.validator,
    this.onSubmitted,
    this.enabled = true,
    this.hintText = 'Enter your phone number',
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String selectedDialCode;
  final ValueChanged<String>? onDialCodeChanged;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final String hintText;

  @override
  State<PhoneNumberInputCard> createState() => _PhoneNumberInputCardState();
}

class _PhoneNumberInputCardState extends State<PhoneNumberInputCard> {
  bool _hasFocus = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasFocus = widget.focusNode.hasFocus;
    _hasText = widget.controller.text.isNotEmpty;

    widget.focusNode.addListener(_handleFocusChange);
    widget.controller.addListener(_handleTextChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_handleFocusChange);
    widget.controller.removeListener(_handleTextChange);
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() {
        _hasFocus = widget.focusNode.hasFocus;
      });
    }
  }

  void _handleTextChange() {
    final bool hasText = widget.controller.text.isNotEmpty;
    if (_hasText != hasText && mounted) {
      setState(() {
        _hasText = hasText;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: widget.validator,
      initialValue: widget.controller.text,
      builder: (FormFieldState<String> field) {
        final bool hasError = field.hasError;

        Color borderColor;
        if (hasError) {
          borderColor = AppColors.error;
        } else if (_hasFocus) {
          borderColor = AppColors.brandPrimary;
        } else {
          borderColor = const Color(0xFFEADFC8);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  width: _hasFocus || hasError ? 1.6 : 1.0,
                ),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  // ── Locked Country Badge (Sri Lanka) ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text(
                          '🇱🇰',
                          style: TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.selectedDialCode,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Vertical Divider ──
                  Container(
                    width: 1,
                    height: 28,
                    color: const Color(0xFFEADFC8),
                  ),

                  // ── Phone Input Field ──
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12, right: 6),
                      child: TextField(
                        key: const ValueKey<String>('loginPhoneField'),
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        enabled: widget.enabled,
                        keyboardType: TextInputType.phone,
                        autofillHints: const <String>[
                          AutofillHints.telephoneNumberNational,
                        ],
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                          letterSpacing: 0.3,
                        ),
                        cursorColor: AppColors.brandPrimary,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        onChanged: (String value) {
                          field.didChange(value);
                        },
                        onSubmitted: (String value) {
                          if (widget.onSubmitted != null) {
                            widget.onSubmitted!(value);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: widget.hintText,
                          hintStyle: const TextStyle(
                            color: Color(0xFFA89A93),
                            fontWeight: FontWeight.w400,
                            fontSize: 13.5,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                          suffixIcon: _hasText
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.cancel_rounded,
                                    size: 18,
                                    color: Color(0xFFA89A93),
                                  ),
                                  onPressed: widget.enabled
                                      ? () {
                                          widget.controller.clear();
                                          field.didChange('');
                                        }
                                      : null,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (field.errorText != null) ...<Widget>[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Text(
                  field.errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
