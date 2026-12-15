import 'package:flutter/material.dart';

import '../icons/wm_icon.dart';
import '../tokens/theme.dart';
import '../tokens/tokens.dart';

/// The tone of a status. The mapping from the brief:
/// Pending = warning, Paid or Active = success, Failed = error,
/// Cancelled = text secondary. [neutral] covers states like "Not in wallet".
enum StatusTone { warning, success, error, cancelled, neutral }

/// A pill showing a status. Never colour alone: the label always carries
/// the meaning, so it still reads in greyscale and for colour-blind people.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone, this.icon});

  final String label;
  final StatusTone tone;
  final WmIcons? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final fg = switch (tone) {
      StatusTone.warning => c.warning,
      StatusTone.success => c.success,
      StatusTone.error => c.error,
      StatusTone.cancelled => c.textSecondary,
      StatusTone.neutral => c.textPrimary,
    };
    final bg = tone == StatusTone.neutral ? c.surface : c.tint(fg);

    return Semantics(
      label: 'Status: $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: WmSpace.x12, vertical: WmSpace.x4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: WmRadius.pillAll,
          border: tone == StatusTone.neutral ? Border.all(color: c.border) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[WmIcon(icon!, size: 16, color: fg), const SizedBox(width: WmSpace.x4)],
            Flexible(
              child: Text(
                label,
                style: WmType.caption.copyWith(color: fg, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
