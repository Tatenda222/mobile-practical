import 'package:flutter/material.dart';

import '../icons/wm_icon.dart';
import '../tokens/theme.dart';
import '../tokens/tokens.dart';

/// Initials in a circle, as in the wireframes ("RM", "TM").
class WmAvatar extends StatelessWidget {
  const WmAvatar({super.key, required this.initials, this.size = 40, this.icon});

  final String initials;
  final double size;

  /// Show an icon instead of initials (merchants, top-ups).
  final WmIcons? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.surfaceMuted, shape: BoxShape.circle),
        child: icon != null
            ? WmIcon(icon!, size: 20, color: c.textSecondary)
            : Text(
                initials,
                style: WmType.caption.copyWith(color: c.textPrimary, fontWeight: FontWeight.w600),
                // Avatars are fixed-size art: cap scaling so initials never
                // overflow the circle. The name next to it still scales.
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
              ),
      ),
    );
  }
}

/// A list row: leading, title + subtitle, trailing. At least 48 high and
/// grows with text scaling. When [onTap] is set the whole row is the
/// target (Fitts's law), not just the trailing chevron.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.trailingBelow,
    this.onTap,
    this.semanticLabel,
    this.padding = const EdgeInsets.symmetric(vertical: WmSpace.x12),
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  /// Second trailing line (for example a status chip under an amount).
  final Widget? trailingBelow;
  final VoidCallback? onTap;

  /// One sentence read by screen readers instead of the parts.
  final String? semanticLabel;
  final EdgeInsets padding;

  /// Above this text scale the trailing part moves under the title, so
  /// at 200% an amount never has to squeeze in beside a name.
  static const double stackAboveScale = 1.5;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > stackAboveScale;
    final hasTrailing = trailing != null || trailingBelow != null;

    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: WmType.body.copyWith(color: c.textPrimary)),
        if (subtitle != null) Text(subtitle!, style: WmType.caption.copyWith(color: c.textSecondary)),
      ],
    );

    Widget trailingPart(CrossAxisAlignment align) => Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        ?trailing,
        if (trailingBelow != null) ...[const SizedBox(height: WmSpace.x4), trailingBelow!],
      ],
    );

    final Widget content;
    if (stacked && hasTrailing) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: WmSpace.x12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                texts,
                const SizedBox(height: WmSpace.x4),
                trailingPart(CrossAxisAlignment.start),
              ],
            ),
          ),
        ],
      );
    } else {
      // The trailing part takes its natural width (capped at half the row)
      // and the title gets the rest. Expanded + Flexible would split the
      // row 50/50 by flex and leave amounts floating mid-row.
      content = LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: WmSpace.x12)],
            Expanded(child: texts),
            if (hasTrailing) ...[
              const SizedBox(width: WmSpace.x12),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
                child: trailingPart(CrossAxisAlignment.end),
              ),
            ],
          ],
        ),
      );
    }

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: WmSize.touchTarget),
      child: Padding(padding: padding, child: content),
    );

    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      excludeSemantics: semanticLabel != null,
      child: onTap == null ? row : InkWell(onTap: onTap, borderRadius: WmRadius.inputAll, child: row),
    );
  }
}
