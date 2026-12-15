import 'package:flutter/material.dart';

import '../tokens/theme.dart';
import '../tokens/tokens.dart';

enum WalletBrand { apple, google }

extension WalletBrandText on WalletBrand {
  /// The wallet's product name as each platform asks it to be written.
  String get walletName => switch (this) {
    WalletBrand.apple => 'Apple Wallet',
    WalletBrand.google => 'Google Wallet',
  };

  /// Exact call to action from Apple's "Add to Apple Wallet" and Google's
  /// "Add to Google Wallet" brand guidelines. Neither may be reworded
  /// (no "Add to Wallet", no "Add card").
  String get callToAction => 'Add to $walletName';
}

/// The platform wallet button.
///
/// Built to the published rules from each brand's guidelines:
/// * Apple: black badge, "Add to Apple Wallet", never resized below
///   legibility, not altered or recoloured, clear space around it.
/// * Google: dark button, "Add to Google Wallet", pill shape, at least
///   48 dp high, centred content.
///
/// Production builds must swap the glyph below for the official artwork
/// (Apple's badge from developer.apple.com/wallet, Google's from
/// developers.google.com/wallet). This mock draws a neutral wallet glyph
/// so we don't redistribute trademarked logos in a take-home.
class WalletButton extends StatelessWidget {
  const WalletButton({super.key, required this.brand, required this.onPressed});

  final WalletBrand brand;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: brand.callToAction,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: c.walletButton,
          shape: RoundedRectangleBorder(
            borderRadius: brand == WalletBrand.apple ? BorderRadius.circular(WmRadius.card) : WmRadius.pillAll,
            // Both brands ask for an outline when the black button sits on
            // a dark background.
            side: isDark ? BorderSide(color: c.onWalletButton.withValues(alpha: 0.6)) : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: WmSize.button),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: WmSpace.x16, vertical: WmSpace.x8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _WalletGlyph(brand: brand),
                    const SizedBox(width: WmSpace.x12),
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          style: WmType.button.copyWith(color: c.onWalletButton, fontWeight: FontWeight.w500),
                          children: [
                            const TextSpan(text: 'Add to '),
                            TextSpan(
                              text: brand.walletName,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Neutral placeholder for the brand mark: stacked passes for Apple,
/// a single card for Google. See the note on [WalletButton].
class _WalletGlyph extends StatelessWidget {
  const _WalletGlyph({required this.brand});

  final WalletBrand brand;

  @override
  Widget build(BuildContext context) {
    const colors = [Color(0xFF4CAF7A), Color(0xFFF4B740), Color(0xFFE8604C), Color(0xFF3E8EDE)];
    return SizedBox(
      width: 28,
      height: 22,
      child: CustomPaint(painter: _GlyphPainter(brand == WalletBrand.apple ? colors : colors.reversed.toList())),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final band = size.height / (colors.length + 2);
    for (var i = 0; i < colors.length; i++) {
      final r = RRect.fromLTRBR(0, i * band, size.width, i * band + band * 3, const Radius.circular(3));
      canvas.drawRRect(r, Paint()..color = colors[i]);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => false;
}
