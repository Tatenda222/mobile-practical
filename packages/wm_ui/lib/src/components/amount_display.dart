import 'package:flutter/material.dart';

import '../tokens/theme.dart';
import '../tokens/tokens.dart';

/// Tabular text. Poppins ships no `tnum` OpenType feature (checked with
/// fontTools: its GSUB has ss01-ss04 and Devanagari features only) and its
/// digits are proportional ("1" is 362 units wide, "0" is 646). So
/// `FontFeature.tabularFigures()` silently does nothing.
///
/// Instead we measure the widest digit once for the given style and text
/// scale, and put every digit in a cell of that width. Columns of amounts
/// line up and a changing balance doesn't jiggle.
class TabularText extends StatelessWidget {
  const TabularText(this.text, {super.key, required this.style, this.textAlign});

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  static final Map<(TextStyle, double), double> _digitWidthCache = {};

  static double _digitWidth(TextStyle style, TextScaler scaler) {
    final key = (style, scaler.scale(100));
    return _digitWidthCache.putIfAbsent(key, () {
      var maxW = 0.0;
      for (var d = 0; d <= 9; d++) {
        final tp = TextPainter(
          text: TextSpan(text: '$d', style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout();
        if (tp.width > maxW) maxW = tp.width;
        tp.dispose();
      }
      return maxW;
    });
  }

  static bool _isDigit(int unit) => unit >= 48 && unit <= 57;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final w = _digitWidth(style, scaler);
    final spans = <InlineSpan>[];
    final buffer = StringBuffer();

    void flush() {
      if (buffer.isEmpty) return;
      spans.add(TextSpan(text: buffer.toString()));
      buffer.clear();
    }

    for (final unit in text.codeUnits) {
      if (_isDigit(unit)) {
        flush();
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: SizedBox(
              width: w,
              child: Text(String.fromCharCode(unit), style: style, textAlign: TextAlign.center),
            ),
          ),
        );
      } else {
        buffer.writeCharCode(unit);
      }
    }
    flush();

    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(style: style, children: spans),
        textAlign: textAlign,
      ),
    );
  }
}

enum AmountSize { display, heading, body }

/// A money amount: currency code, then the figure in tabular digits.
///
/// [formatted] is the number already formatted (for example "1,240.50").
/// Formatting stays in the app's shared formatters so this widget has no
/// locale logic. When [hidden] is true the figure is replaced with dots and
/// screen readers hear "hidden".
class AmountDisplay extends StatelessWidget {
  const AmountDisplay({
    super.key,
    required this.currency,
    required this.formatted,
    this.size = AmountSize.display,
    this.hidden = false,
    this.color,
    this.prefix = '',
    this.semanticPrefix,
    this.textAlign,
  });

  final String currency;
  final String formatted;
  final AmountSize size;
  final bool hidden;
  final Color? color;

  /// Shown before the currency, for example "+" or "−" in activity rows.
  final String prefix;

  /// What the screen reader says before the amount, for example "Balance".
  final String? semanticPrefix;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final base = switch (size) {
      AmountSize.display => WmType.display,
      AmountSize.heading => WmType.heading.copyWith(fontWeight: FontWeight.w600),
      AmountSize.body => WmType.body.copyWith(fontWeight: FontWeight.w500),
    };
    final style = base.copyWith(color: color ?? context.wm.textPrimary);

    final spoken = hidden
        ? '${semanticPrefix ?? 'Amount'} hidden'
        : '${semanticPrefix != null ? '$semanticPrefix ' : ''}$prefix$currency $formatted';

    return Semantics(
      label: spoken,
      child: AnimatedSwitcher(
        duration: WmMotion.of(context),
        switchInCurve: WmMotion.curve,
        child: hidden
            ? ExcludeSemantics(
                key: const ValueKey('hidden'),
                child: Text('$currency ••••••', style: style, textAlign: textAlign),
              )
            : TabularText(key: ValueKey(formatted), '$prefix$currency $formatted', style: style, textAlign: textAlign),
      ),
    );
  }
}
