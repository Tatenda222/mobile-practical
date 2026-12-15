import 'package:flutter/material.dart';

import '../tokens/theme.dart';
import 'amount_display.dart';
import '../tokens/tokens.dart';

/// The physical card artwork. Shows only what it is given: the app passes
/// a masked number unless the customer has unlocked "Show details".
class CardArt extends StatelessWidget {
  const CardArt({
    super.key,
    required this.numberText,
    required this.holderName,
    required this.expiry,
    this.network = 'VISA',
    this.frozen = false,
    this.footer,
  });

  final String numberText;
  final String holderName;
  final String expiry;
  final String network;
  final bool frozen;

  /// Optional extra line (for example the CVV when revealed).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final on = c.onCardFace;
    return AnimatedOpacity(
      duration: WmMotion.of(context),
      opacity: frozen ? 0.6 : 1,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 180),
        padding: const EdgeInsets.all(WmSpace.x16),
        decoration: BoxDecoration(
          color: c.cardFace,
          borderRadius: WmRadius.cardAll,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.cardFace, Color.alphaBlend(Colors.black26, c.cardFace)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'wiremit',
                    style: WmType.heading.copyWith(color: on, fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  network,
                  style: WmType.heading.copyWith(color: on, fontWeight: FontWeight.w600, fontStyle: FontStyle.italic),
                ),
              ],
            ),
            const SizedBox(height: WmSpace.x32),
            TabularLikeNumber(text: numberText, color: on),
            const SizedBox(height: WmSpace.x24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(holderName.toUpperCase(), style: WmType.caption.copyWith(color: on, letterSpacing: 1)),
                ),
                Text(expiry, style: WmType.caption.copyWith(color: on)),
              ],
            ),
            if (footer != null) ...[const SizedBox(height: WmSpace.x8), footer!],
          ],
        ),
      ),
    );
  }
}

/// Card numbers in tabular digits, so a masked and a revealed number take
/// the same width and the card doesn't reflow when details are shown.
class TabularLikeNumber extends StatelessWidget {
  const TabularLikeNumber({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: text.contains('•') ? 'Card number ending ${text.replaceAll(RegExp(r'[^0-9]'), '')}' : 'Card number $text',
      child: TabularText(text, style: WmType.heading.copyWith(color: color, letterSpacing: 1)),
    );
  }
}

/// Compact card row for lists: mini card, name, masked number, status.
class CardTile extends StatelessWidget {
  const CardTile({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.semanticLabel,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final body = Container(
      padding: const EdgeInsets.all(WmSpace.x12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: WmRadius.cardAll,
        border: Border.all(color: c.divider),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Container(
              width: 56,
              height: 36,
              decoration: BoxDecoration(color: c.cardFace, borderRadius: BorderRadius.circular(6)),
            ),
            const SizedBox(width: WmSpace.x12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: WmType.body.copyWith(color: c.textPrimary)),
                  Text(subtitle, style: WmType.caption.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: WmSpace.x8),
              // Natural width, capped at half: see ListRow for why not Flexible.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
                child: trailing!,
              ),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: onTap == null ? body : InkWell(onTap: onTap, borderRadius: WmRadius.cardAll, child: body),
    );
  }
}
