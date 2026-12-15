import 'package:flutter/material.dart';

import '../icons/wm_icon.dart';
import '../tokens/theme.dart';
import '../tokens/tokens.dart';

enum WmButtonVariant { primary, secondary, text }

/// Pill buttons from the design language.
///
/// * primary: filled with the primary colour, 52 high
/// * secondary: outline pill, 52 high
/// * text: no container, still a 48 x 48 minimum touch target
///
/// Disabled when [onPressed] is null. [loading] keeps the size stable and
/// announces "Loading" to screen readers.
class WmButton extends StatefulWidget {
  const WmButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = WmButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.semanticLabel,
  });

  const WmButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.semanticLabel,
  }) : variant = WmButtonVariant.secondary;

  const WmButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = false,
    this.semanticLabel,
  }) : variant = WmButtonVariant.text;

  final String label;
  final VoidCallback? onPressed;
  final WmButtonVariant variant;
  final WmIcons? icon;
  final bool loading;

  /// Fill the available width (default for primary and secondary).
  final bool expand;
  final String? semanticLabel;

  @override
  State<WmButton> createState() => _WmButtonState();
}

class _WmButtonState extends State<WmButton> {
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final isText = widget.variant == WmButtonVariant.text;

    Color bg;
    Color fg;
    Color? borderColor;
    switch (widget.variant) {
      case WmButtonVariant.primary:
        bg = _pressed ? c.primaryPressed : c.primary;
        fg = c.onPrimary;
        if (!_enabled && !widget.loading) {
          bg = c.surfaceMuted;
          fg = c.textSecondary;
        }
      case WmButtonVariant.secondary:
        bg = _pressed ? c.surfaceMuted : Colors.transparent;
        fg = _enabled || widget.loading ? c.primary : c.textSecondary;
        borderColor = _enabled || widget.loading ? c.primary : c.border;
      case WmButtonVariant.text:
        bg = _pressed ? c.surfaceMuted : Colors.transparent;
        fg = _enabled || widget.loading ? c.primary : c.textSecondary;
    }

    final style = WmType.button.copyWith(
      color: fg,
      decoration: isText ? TextDecoration.underline : null,
      decorationColor: fg,
    );

    final Widget content = widget.loading
        ? SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                WmIcon(widget.icon!, color: fg, size: 20),
                const SizedBox(width: WmSpace.x8),
              ],
              Flexible(
                child: Text(widget.label, style: style, textAlign: TextAlign.center),
              ),
            ],
          );

    final box = AnimatedContainer(
      duration: WmMotion.of(context),
      curve: WmMotion.curve,
      constraints: BoxConstraints(minHeight: isText ? WmSize.touchTarget : WmSize.button, minWidth: WmSize.touchTarget),
      padding: EdgeInsets.symmetric(horizontal: isText ? WmSpace.x12 : WmSpace.x24, vertical: WmSpace.x8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: WmRadius.pillAll,
        border: borderColor != null
            ? Border.all(color: borderColor, width: 1.5)
            : _focused
            ? Border.all(color: c.textPrimary, width: 2)
            : null,
      ),
      alignment: Alignment.center,
      child: content,
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.loading ? '${widget.semanticLabel ?? widget.label}, loading' : widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: _enabled,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled ? () => _setPressed(false) : null,
          onTap: _enabled ? widget.onPressed : null,
          child: widget.expand ? SizedBox(width: double.infinity, child: box) : box,
        ),
      ),
    );
  }
}

/// A 48 x 48 icon-only button. [semanticLabel] is required because an icon
/// alone says nothing to a screen reader.
class WmIconButton extends StatelessWidget {
  const WmIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.color,
    this.filled = false,
  });

  final WmIcons icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final Color? color;

  /// Circular muted background, as in the card action row.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: semanticLabel,
        excludeFromSemantics: true,
        child: InkResponse(
          onTap: onPressed,
          radius: WmSize.touchTarget / 2,
          highlightColor: Colors.transparent,
          child: Container(
            width: WmSize.touchTarget,
            height: WmSize.touchTarget,
            alignment: Alignment.center,
            decoration: filled ? BoxDecoration(color: c.surfaceMuted, shape: BoxShape.circle) : null,
            child: WmIcon(icon, color: onPressed == null ? c.textSecondary : (color ?? c.textPrimary)),
          ),
        ),
      ),
    );
  }
}
