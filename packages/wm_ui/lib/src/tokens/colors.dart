import 'package:flutter/material.dart';

/// Semantic colour tokens. Screens and components never use raw colours:
/// they ask for a role (primary, textSecondary, warning, ...) and the theme
/// answers for light or dark.
///
/// Every text/background pair is checked against WCAG AA (4.5:1) in
/// test/theme/contrast_test.dart, so changing a value here that breaks
/// contrast fails the build.
@immutable
class WmColors extends ThemeExtension<WmColors> {
  const WmColors({
    required this.primary,
    required this.primaryPressed,
    required this.onPrimary,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.divider,
    required this.success,
    required this.warning,
    required this.error,
    required this.cardFace,
    required this.onCardFace,
    required this.walletButton,
    required this.onWalletButton,
  });

  /// Brand action colour: filled buttons, links, selected states.
  final Color primary;
  final Color primaryPressed;

  /// Text and icons placed on [primary].
  final Color onPrimary;

  /// Screen background.
  final Color background;

  /// Cards, sheets, inputs.
  final Color surface;

  /// Quiet containers (balance card, skeletons, unselected segments).
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;

  /// Input and outline borders. Meets 3:1 against surface (WCAG 1.4.11).
  final Color border;

  /// Decorative separators only. Not used to convey state.
  final Color divider;
  final Color success;
  final Color warning;
  final Color error;

  /// The physical card artwork. Dark in both themes, like the real card.
  final Color cardFace;
  final Color onCardFace;

  /// Apple and Google both require a black wallet button on light
  /// backgrounds; on dark backgrounds the button keeps black with a
  /// light outline (see WalletButton).
  final Color walletButton;
  final Color onWalletButton;

  static const light = WmColors(
    primary: Color(0xFF146C3A),
    primaryPressed: Color(0xFF0E5229),
    onPrimary: Color(0xFFFFFFFF),
    background: Color(0xFFF5F7F6),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFECF0EE),
    textPrimary: Color(0xFF111814),
    textSecondary: Color(0xFF4D5A53),
    border: Color(0xFF7C8A83),
    divider: Color(0xFFDCE3DF),
    success: Color(0xFF15703C),
    warning: Color(0xFF8A5300),
    error: Color(0xFFB42318),
    cardFace: Color(0xFF10261A),
    onCardFace: Color(0xFFF2F6F3),
    walletButton: Color(0xFF000000),
    onWalletButton: Color(0xFFFFFFFF),
  );

  static const dark = WmColors(
    primary: Color(0xFF5CCB8A),
    primaryPressed: Color(0xFF46B476),
    onPrimary: Color(0xFF06210F),
    background: Color(0xFF0D1210),
    surface: Color(0xFF171E1A),
    surfaceMuted: Color(0xFF212A25),
    textPrimary: Color(0xFFEDF2EF),
    textSecondary: Color(0xFFA7B3AD),
    border: Color(0xFF6E7C75),
    divider: Color(0xFF2C3631),
    success: Color(0xFF6BD69A),
    warning: Color(0xFFF0B95A),
    error: Color(0xFFFF8E84),
    cardFace: Color(0xFF1C3D2B),
    onCardFace: Color(0xFFF2F6F3),
    walletButton: Color(0xFF000000),
    onWalletButton: Color(0xFFFFFFFF),
  );

  /// A soft background tint for a status colour (chips, banners).
  /// 14% of the status colour over surface keeps the status text above 4.5:1.
  Color tint(Color c) => Color.alphaBlend(c.withValues(alpha: 0.14), surface);

  @override
  WmColors copyWith({
    Color? primary,
    Color? primaryPressed,
    Color? onPrimary,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? divider,
    Color? success,
    Color? warning,
    Color? error,
    Color? cardFace,
    Color? onCardFace,
    Color? walletButton,
    Color? onWalletButton,
  }) {
    return WmColors(
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      onPrimary: onPrimary ?? this.onPrimary,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      cardFace: cardFace ?? this.cardFace,
      onCardFace: onCardFace ?? this.onCardFace,
      walletButton: walletButton ?? this.walletButton,
      onWalletButton: onWalletButton ?? this.onWalletButton,
    );
  }

  @override
  WmColors lerp(WmColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return WmColors(
      primary: l(primary, other.primary),
      primaryPressed: l(primaryPressed, other.primaryPressed),
      onPrimary: l(onPrimary, other.onPrimary),
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      border: l(border, other.border),
      divider: l(divider, other.divider),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      error: l(error, other.error),
      cardFace: l(cardFace, other.cardFace),
      onCardFace: l(onCardFace, other.onCardFace),
      walletButton: l(walletButton, other.walletButton),
      onWalletButton: l(onWalletButton, other.onWalletButton),
    );
  }
}
