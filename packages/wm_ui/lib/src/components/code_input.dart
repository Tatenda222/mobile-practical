import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/theme.dart';
import '../tokens/tokens.dart';

/// One-time code input: [length] boxes backed by a single hidden text
/// field. One field (not six) means paste, SMS autofill
/// (`AutofillHints.oneTimeCode`), backspace and screen readers all behave
/// like a normal text field.
class CodeInput extends StatefulWidget {
  const CodeInput({
    super.key,
    this.length = 6,
    required this.onChanged,
    this.onCompleted,
    this.errorText,
    this.enabled = true,
    this.controller,
    this.label = 'Verification code',
    this.autofocus = false,
  });

  final int length;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;

  /// Shown below the boxes, as the design language asks for inputs.
  final String? errorText;
  final bool enabled;
  final TextEditingController? controller;
  final String label;
  final bool autofocus;

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_rebuild);
    _focus.addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_rebuild);
    if (widget.controller == null) _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final text = _controller.text;
    final hasError = widget.errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            // The boxes are pictures of the field; the real field sits on
            // top, transparent, so taps and accessibility go to it.
            ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const gap = WmSpace.x8;
                  final box = ((constraints.maxWidth - gap * (widget.length - 1)) / widget.length).clamp(36.0, 56.0);
                  return Row(
                    children: [
                      for (var i = 0; i < widget.length; i++) ...[
                        if (i > 0) const SizedBox(width: gap),
                        _Box(
                          width: box,
                          char: i < text.length ? text[i] : '',
                          active:
                              _focus.hasFocus &&
                              (i == text.length || (i == widget.length - 1 && text.length == widget.length)),
                          error: hasError,
                          enabled: widget.enabled,
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
            Positioned.fill(
              child: Semantics(
                label: widget.label,
                hint: 'Enter the ${widget.length}-digit code',
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.length),
                  ],
                  showCursor: false,
                  enableInteractiveSelection: false,
                  style: const TextStyle(color: Colors.transparent, fontSize: 1),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    counterText: '',
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (v) {
                    widget.onChanged(v);
                    if (v.length == widget.length) widget.onCompleted?.call(v);
                  },
                ),
              ),
            ),
          ],
        ),
        if (hasError) ...[
          const SizedBox(height: WmSpace.x8),
          Semantics(
            liveRegion: true,
            child: Text(widget.errorText!, style: WmType.caption.copyWith(color: c.error)),
          ),
        ],
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.width,
    required this.char,
    required this.active,
    required this.error,
    required this.enabled,
  });

  final double width;
  final String char;
  final bool active;
  final bool error;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final borderColor = error
        ? c.error
        : active
        ? c.primary
        : c.border;
    return AnimatedContainer(
      duration: WmMotion.of(context),
      curve: WmMotion.curve,
      width: width,
      constraints: BoxConstraints(minHeight: width * 1.15),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: enabled ? c.surface : c.surfaceMuted,
        borderRadius: WmRadius.inputAll,
        border: Border.all(color: borderColor, width: active || error ? 2 : 1),
      ),
      child: Text(
        char,
        style: WmType.title.copyWith(color: c.textPrimary),
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
      ),
    );
  }
}
