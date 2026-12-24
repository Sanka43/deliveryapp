import 'package:flutter/material.dart';

/// Size presets for a banner button. The admin preview in
/// `mnd_web/js/app.js` (`BANNER_BTN_SIZES`) uses the same numbers.
class BannerButtonSizeSpec {
  const BannerButtonSizeSpec({
    required this.height,
    required this.paddingX,
    required this.fontSize,
  });

  final double height;
  final double paddingX;
  final double fontSize;
}

const Map<String, BannerButtonSizeSpec> kBannerButtonSizes =
    <String, BannerButtonSizeSpec>{
  's': BannerButtonSizeSpec(height: 32, paddingX: 12, fontSize: 12),
  'm': BannerButtonSizeSpec(height: 40, paddingX: 16, fontSize: 14),
  'l': BannerButtonSizeSpec(height: 48, paddingX: 20, fontSize: 16),
};

/// Inset from the banner edge before alignment/offset is applied.
const double kBannerButtonInset = 12;

/// Outline variant border width.
const double kBannerButtonBorderWidth = 1.5;

const Map<String, Alignment> kBannerButtonPositions = <String, Alignment>{
  'topLeft': Alignment.topLeft,
  'topCenter': Alignment.topCenter,
  'topRight': Alignment.topRight,
  'centerLeft': Alignment.centerLeft,
  'center': Alignment.center,
  'centerRight': Alignment.centerRight,
  'bottomLeft': Alignment.bottomLeft,
  'bottomCenter': Alignment.bottomCenter,
  'bottomRight': Alignment.bottomRight,
};

enum BannerButtonActionType { route, url }

/// Optional `button` map on a banner doc. [tryParse] returns null for
/// anything missing or invalid, so the banner just renders without a button.
class BannerButton {
  const BannerButton({
    required this.text,
    required this.actionType,
    required this.actionValue,
    required this.position,
    required this.offset,
    required this.bg,
    required this.fg,
    required this.radius,
    required this.size,
    required this.outline,
  });

  final String text;
  final BannerButtonActionType actionType;
  final String actionValue;
  final String position;
  final Offset offset;
  final Color bg;
  final Color fg;
  final double radius;
  final String size;
  final bool outline;

  Alignment get alignment => kBannerButtonPositions[position]!;
  BannerButtonSizeSpec get sizeSpec => kBannerButtonSizes[size]!;

  static BannerButton? tryParse(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    if (raw['enabled'] != true) {
      return null;
    }
    final Object? textRaw = raw['text'];
    if (textRaw is! String) {
      return null;
    }
    final String text = textRaw.trim();
    if (text.isEmpty || text.length > 40) {
      return null;
    }
    final Object? action = raw['action'];
    if (action is! Map) {
      return null;
    }
    final Object? typeRaw = action['type'];
    final Object? valueRaw = action['value'];
    if (valueRaw is! String || valueRaw.trim().isEmpty) {
      return null;
    }
    final String value = valueRaw.trim();
    final BannerButtonActionType type;
    if (typeRaw == 'route') {
      if (!value.startsWith('/')) {
        return null;
      }
      type = BannerButtonActionType.route;
    } else if (typeRaw == 'url') {
      final Uri? uri = Uri.tryParse(value);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        return null;
      }
      type = BannerButtonActionType.url;
    } else {
      return null;
    }

    final Object? posRaw = raw['position'];
    final String position =
        posRaw is String && kBannerButtonPositions.containsKey(posRaw)
            ? posRaw
            : 'bottomLeft';

    double clampOffset(Object? v) =>
        v is num && v.isFinite ? v.toDouble().clamp(-200.0, 200.0) : 0.0;
    final Object? off = raw['offset'];
    final Offset offset = off is Map
        ? Offset(clampOffset(off['x']), clampOffset(off['y']))
        : Offset.zero;

    final Object? styleRaw = raw['style'];
    final Map<Object?, Object?> style =
        styleRaw is Map ? styleRaw : const <Object?, Object?>{};
    final Object? radiusRaw = style['radius'];
    final Object? sizeRaw = style['size'];

    return BannerButton(
      text: text,
      actionType: type,
      actionValue: value,
      position: position,
      offset: offset,
      bg: _hex(style['bg']) ?? const Color(0xFFFF8A00),
      fg: _hex(style['fg']) ?? const Color(0xFFFFFFFF),
      radius: radiusRaw is num && radiusRaw.isFinite
          ? radiusRaw.toDouble().clamp(0.0, 32.0)
          : 999,
      size: sizeRaw is String && kBannerButtonSizes.containsKey(sizeRaw)
          ? sizeRaw
          : 'm',
      outline: style['variant'] == 'outline',
    );
  }

  static Color? _hex(Object? v) {
    if (v is! String) {
      return null;
    }
    final RegExpMatch? m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(v.trim());
    if (m == null) {
      return null;
    }
    return Color(int.parse('FF${m.group(1)}', radix: 16));
  }
}
