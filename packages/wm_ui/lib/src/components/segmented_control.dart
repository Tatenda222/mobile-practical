import 'package:flutter/material.dart';

import '../tokens/theme.dart';
import '../tokens/tokens.dart';

class WmSegment<T> {
  const WmSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// Pill segmented control (document type, theme choice, activity filter).
/// Each segment is a 48 high target. At large text sizes the segments wrap
/// onto more lines instead of clipping their labels.
class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.semanticLabel,
  });

  final List<WmSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(WmSpace.x4),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: WmRadius.pillAll,
          border: Border.all(color: c.border),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final children = [
              for (final s in segments)
                _Segment(
                  label: s.label,
                  selected: s.value == selected,
                  index: segments.indexOf(s),
                  count: segments.length,
                  onTap: onChanged == null ? null : () => onChanged!(s.value),
                ),
            ];
            // If the labels fit side by side, share the width equally.
            // Otherwise (200% text, narrow phones) let them wrap.
            final scale = MediaQuery.textScalerOf(context).scale(1);
            if (scale <= 1.3) {
              return Row(children: [for (final w in children) Expanded(child: w)]);
            }
            return Wrap(spacing: WmSpace.x4, runSpacing: WmSpace.x4, children: children);
          },
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.index,
    required this.count,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final int index;
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '$label, ${index + 1} of $count',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: WmMotion.of(context),
          curve: WmMotion.curve,
          constraints: const BoxConstraints(minHeight: WmSize.touchTarget - 8),
          padding: const EdgeInsets.symmetric(horizontal: WmSpace.x12, vertical: WmSpace.x8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.textPrimary : Colors.transparent,
            borderRadius: WmRadius.pillAll,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: WmType.caption.copyWith(
              color: selected ? c.background : c.textPrimary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
