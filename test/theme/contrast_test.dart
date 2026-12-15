import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wm_ui/wm_ui.dart';

/// WCAG 2.1 contrast ratio.
double contrast(Color a, Color b) {
  double lum(Color c) {
    double ch(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
  }

  final l1 = lum(a), l2 = lum(b);
  return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05);
}

void main() {
  // The palette is a design decision; this test is what keeps it honest.
  // Change a token and break AA, and CI goes red.
  for (final (name, c) in [('light', WmColors.light), ('dark', WmColors.dark)]) {
    group('$name palette meets WCAG AA', () {
      final backgrounds = {'background': c.background, 'surface': c.surface, 'surfaceMuted': c.surfaceMuted};
      final texts = {
        'textPrimary': c.textPrimary,
        'textSecondary': c.textSecondary,
        'primary': c.primary,
        'success': c.success,
        'warning': c.warning,
        'error': c.error,
      };

      for (final t in texts.entries) {
        for (final bg in backgrounds.entries) {
          test('${t.key} on ${bg.key} >= 4.5', () {
            expect(contrast(t.value, bg.value), greaterThanOrEqualTo(4.5));
          });
        }
      }

      test('button text on primary and pressed >= 4.5', () {
        expect(contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onPrimary, c.primaryPressed), greaterThanOrEqualTo(4.5));
      });

      test('status chip text on its own tint >= 4.5', () {
        for (final s in [c.success, c.warning, c.error, c.textSecondary]) {
          expect(contrast(s, c.tint(s)), greaterThanOrEqualTo(4.5));
        }
      });

      test('text on the card artwork >= 4.5', () {
        expect(contrast(c.onCardFace, c.cardFace), greaterThanOrEqualTo(4.5));
      });

      test('selected segment (background on textPrimary) >= 4.5', () {
        expect(contrast(c.background, c.textPrimary), greaterThanOrEqualTo(4.5));
      });

      test('snack bar text >= 4.5', () {
        expect(contrast(c.background, c.textPrimary), greaterThanOrEqualTo(4.5));
      });

      test('input borders >= 3 (WCAG 1.4.11 non-text contrast)', () {
        expect(contrast(c.border, c.surface), greaterThanOrEqualTo(3));
        expect(contrast(c.border, c.background), greaterThanOrEqualTo(3));
      });
    });
  }
}
