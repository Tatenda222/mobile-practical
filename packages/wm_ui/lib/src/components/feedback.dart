import 'package:flutter/material.dart';

import '../icons/wm_icon.dart';
import '../tokens/theme.dart';
import '../tokens/tokens.dart';
import 'status_chip.dart';
import 'wm_button.dart';

/// Skeleton placeholder. Shimmers gently, or sits still when reduce motion
/// is on. All skeletons in a subtree share one animation via
/// [SkeletonScope] so they pulse together instead of out of step.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = WmRadius.input});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final t = SkeletonScope.maybeOf(context);
    Widget box(double v) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Color.lerp(c.surfaceMuted, c.divider, v),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    if (t == null) return box(0);
    return AnimatedBuilder(animation: t, builder: (_, _) => box(t.value));
  }
}

/// Provides the shared shimmer animation for [Skeleton]s and marks the
/// subtree as "Loading" for screen readers.
class SkeletonScope extends StatefulWidget {
  const SkeletonScope({super.key, required this.child, this.label = 'Loading'});

  final Widget child;
  final String label;

  static Animation<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SkeletonInherited>()?.animation;

  @override
  State<SkeletonScope> createState() => _SkeletonScopeState();
}

class _SkeletonScopeState extends State<SkeletonScope> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (WmMotion.reduced(context)) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.label,
      liveRegion: true,
      child: ExcludeSemantics(
        child: _SkeletonInherited(
          animation: CurvedAnimation(parent: _c, curve: Curves.easeInOut),
          child: widget.child,
        ),
      ),
    );
  }
}

class _SkeletonInherited extends InheritedWidget {
  const _SkeletonInherited({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_SkeletonInherited old) => old.animation != animation;
}

/// Empty and error states: icon, title, message and an optional action.
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.tone = StatusTone.neutral,
  });

  const StateView.error({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel = 'Try again',
    this.onAction,
  }) : icon = WmIcons.alert,
       tone = StatusTone.error;

  final WmIcons icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final accent = tone == StatusTone.error ? c.error : c.textSecondary;
    return Semantics(
      liveRegion: tone == StatusTone.error,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: WmSpace.screen, vertical: WmSpace.x32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: tone == StatusTone.error ? c.tint(c.error) : c.surfaceMuted,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: WmIcon(icon, color: accent, size: 28),
            ),
            const SizedBox(height: WmSpace.x16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: WmType.heading.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: WmSpace.x8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: WmType.body.copyWith(color: c.textSecondary),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: WmSpace.x24),
              WmButton.secondary(
                label: actionLabel!,
                onPressed: onAction,
                icon: tone == StatusTone.error ? WmIcons.refresh : null,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Section heading with an optional trailing text action ("See all").
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: WmType.heading.copyWith(color: context.wm.textPrimary)),
          ),
        ),
        if (actionLabel != null)
          WmButton.text(label: actionLabel!, onPressed: onAction, semanticLabel: '$actionLabel: $title'),
      ],
    );
  }
}

/// A 48 high checkbox row whose whole width toggles. The label can carry a
/// link (for terms) via [labelSpan].
class WmCheckboxTile extends StatelessWidget {
  const WmCheckboxTile({super.key, required this.value, required this.onChanged, required this.label, this.labelSpan});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  /// Rich label. [label] is still used for screen readers.
  final InlineSpan? labelSpan;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return MergeSemantics(
      child: Semantics(
        checked: value,
        label: label,
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          borderRadius: WmRadius.inputAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: WmSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: WmSpace.x8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: WmMotion.of(context),
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: BoxDecoration(
                      color: value ? c.primary : c.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: value ? c.primary : c.border, width: 1.5),
                    ),
                    child: value ? WmIcon(WmIcons.check, size: 18, color: c.onPrimary) : null,
                  ),
                  const SizedBox(width: WmSpace.x12),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Text.rich(
                        labelSpan ?? TextSpan(text: label),
                        style: WmType.caption.copyWith(color: c.textPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quiet info line with an icon: privacy notes, hints.
class InfoNote extends StatelessWidget {
  const InfoNote({super.key, required this.text, this.icon = WmIcons.lock});

  final String text;
  final WmIcons icon;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WmIcon(icon, size: 18, color: c.textSecondary),
        const SizedBox(width: WmSpace.x8),
        Expanded(
          child: Text(text, style: WmType.caption.copyWith(color: c.textSecondary)),
        ),
      ],
    );
  }
}

/// The big round icon at the top of result screens (Card added, Liveness
/// failed, Submitted). Same shape for success and failure so the system
/// feels like one family; colour and icon change.
class ResultBadge extends StatelessWidget {
  const ResultBadge({super.key, required this.icon, required this.tone});

  final WmIcons icon;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final fg = switch (tone) {
      StatusTone.success => c.success,
      StatusTone.error => c.error,
      StatusTone.warning => c.warning,
      _ => c.textSecondary,
    };
    return ExcludeSemantics(
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(color: c.tint(fg), shape: BoxShape.circle),
        alignment: Alignment.center,
        child: WmIcon(icon, size: 44, color: fg),
      ),
    );
  }
}
