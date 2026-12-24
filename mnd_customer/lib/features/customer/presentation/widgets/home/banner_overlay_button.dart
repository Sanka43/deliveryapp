import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/features/customer/domain/banner_button.dart';
import 'package:url_launcher/url_launcher.dart';

/// Admin-placed button drawn over a home banner (see [BannerButton]).
/// Place inside a `Stack` that fills the banner.
class BannerOverlayButton extends StatelessWidget {
  const BannerOverlayButton({super.key, required this.button, this.onPressed});

  final BannerButton button;

  /// Test hook; defaults to route push / external URL launch.
  final VoidCallback? onPressed;

  Future<void> _open(BuildContext context) async {
    if (button.actionType == BannerButtonActionType.route) {
      context.push(button.actionValue);
      return;
    }
    await launchUrl(
      Uri.parse(button.actionValue),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final BannerButtonSizeSpec spec = button.sizeSpec;
    final BorderRadius radius = BorderRadius.circular(button.radius);
    // Outline: transparent fill with a `bg`-coloured border; text is `fg`.
    final Color fill = button.outline ? Colors.transparent : button.bg;
    return Padding(
      padding: const EdgeInsets.all(kBannerButtonInset),
      child: Align(
        alignment: button.alignment,
        child: Transform.translate(
          offset: button.offset,
          child: Semantics(
            button: true,
            label: button.text,
            excludeSemantics: true,
            child: Material(
              key: const ValueKey<String>('banner-overlay-button'),
              color: fill,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: button.outline
                    ? BorderSide(
                        color: button.bg,
                        width: kBannerButtonBorderWidth,
                      )
                    : BorderSide.none,
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed ?? () => _open(context),
                child: Container(
                  height: spec.height,
                  padding: EdgeInsets.symmetric(horizontal: spec.paddingX),
                  alignment: Alignment.center,
                  child: Text(
                    button.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: button.fg,
                      fontSize: spec.fontSize,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
