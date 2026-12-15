import 'package:flutter/material.dart';

import '../tokens/theme.dart';
import '../tokens/tokens.dart';

/// Segmented progress bar with "Step 2 of 3: Liveness" underneath, as in
/// wireframes 4 to 6. [current] is zero-based.
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.steps, required this.current});

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final label = 'Step ${current + 1} of ${steps.length}: ${steps[current]}';
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(width: WmSpace.x4),
                Expanded(
                  child: AnimatedContainer(
                    duration: WmMotion.of(context),
                    curve: WmMotion.curve,
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= current ? c.textPrimary : c.divider,
                      borderRadius: WmRadius.pillAll,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: WmSpace.x8),
          Text(label, style: WmType.caption.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}
