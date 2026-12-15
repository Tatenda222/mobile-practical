import 'package:flutter/widgets.dart';

/// Typography from the brief. Poppins is bundled in this package (see
/// pubspec.yaml), never fetched at runtime. Line heights are expressed as
/// `height = lineHeight / fontSize`.
abstract final class WmType {
  static const String family = 'Poppins';
  static const String package = 'wm_ui';

  static const TextStyle _base = TextStyle(
    fontFamily: family,
    package: package,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 32/40 SemiBold. Amounts and balances. Poppins has no `tnum` feature,
  /// so AmountDisplay lays digits out in fixed-width cells instead.
  static final TextStyle display = _base.copyWith(fontSize: 32, height: 40 / 32, fontWeight: FontWeight.w600);

  /// 22/28 SemiBold. Screen titles and liveness prompts.
  static final TextStyle title = _base.copyWith(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w600);

  /// 17/24 Medium. Section headings and app bar.
  static final TextStyle heading = _base.copyWith(fontSize: 17, height: 24 / 17, fontWeight: FontWeight.w500);

  /// 15/22 Regular. Default text.
  static final TextStyle body = _base.copyWith(fontSize: 15, height: 22 / 15, fontWeight: FontWeight.w400);

  /// 13/18 Regular. Hints, labels, metadata.
  static final TextStyle caption = _base.copyWith(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w400);

  /// 15/20 SemiBold. Buttons.
  static final TextStyle button = _base.copyWith(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w600);
}

/// 4 pt grid. Use these names, never literal numbers, for gaps and padding.
abstract final class WmSpace {
  static const double x4 = 4;
  static const double x8 = 8;
  static const double x12 = 12;
  static const double x16 = 16;
  static const double x24 = 24;
  static const double x32 = 32;

  /// Horizontal padding for every screen.
  static const double screen = 20;
}

abstract final class WmRadius {
  static const double input = 8;
  static const double card = 12;
  static const double pill = 999;

  static const BorderRadius inputAll = BorderRadius.all(Radius.circular(input));
  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

abstract final class WmSize {
  /// Minimum touch target for anything tappable.
  static const double touchTarget = 48;

  /// Primary and secondary button height.
  static const double button = 52;
  static const double icon = 24;
  static const double iconStroke = 1.5;
}

abstract final class WmMotion {
  static const Duration duration = Duration(milliseconds: 200);
  static const Curve curve = Curves.easeOut;

  /// True when the person has asked the system to reduce motion.
  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// 200 ms, or zero when reduce motion is on. Use for every implicit
  /// animation so the whole app respects the setting from one place.
  static Duration of(BuildContext context) => reduced(context) ? Duration.zero : duration;
}
