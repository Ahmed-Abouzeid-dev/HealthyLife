import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_palette.dart';

/// The light palette is the one the app shows by default, and its colours are
/// read as small text on white. These tests hold the numbers that make that
/// readable: 4.5:1 for text, and enough separation between the surfaces that a
/// card, a field and an empty progress bar are not lost in the page.
double _luminance(Color color) {
  double channel(double value) => value <= 0.03928
      ? value / 12.92
      : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double contrast(Color a, Color b) {
  final double first = _luminance(a);
  final double second = _luminance(b);
  final double lighter = math.max(first, second);
  final double darker = math.min(first, second);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  final AppPalette palette = AppPalette.light;

  /// Every colour the app paints text in, on the two backgrounds text sits on.
  final Map<String, Color> textColors = <String, Color>{
    'text': palette.text,
    'muted': palette.muted,
    'accent': palette.accent,
    'primary': palette.primary,
    'chevron': palette.chevron,
    'green': palette.green,
    'waterBlue': palette.waterBlue,
    'orange': palette.orange,
    'purple': palette.purple,
    'warning': palette.warning,
    'red': palette.red,
  };

  group('light mode text is readable', () {
    for (final MapEntry<String, Color> entry in textColors.entries) {
      test('${entry.key} on a card and on the page', () {
        expect(
          contrast(entry.value, palette.surface),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} on surface',
        );
        expect(
          contrast(entry.value, palette.background),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} on the page background',
        );
      });
    }

    test('a coloured label stays readable on its own tint', () {
      for (final MapEntry<String, Color> entry in <String, Color>{
        'green': palette.green,
        'waterBlue': palette.waterBlue,
        'orange': palette.orange,
        'purple': palette.purple,
        'warning': palette.warning,
        'red': palette.red,
        'accent': palette.accent,
      }.entries) {
        final Color tinted = Color.alphaBlend(
          palette.tint(entry.value),
          palette.surface,
        );
        expect(
          contrast(entry.value, tinted),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} on its own tint',
        );
      }
    });

    test('white text on the filled blues', () {
      expect(contrast(palette.onPrimary, palette.primary),
          greaterThanOrEqualTo(4.5));
      expect(contrast(palette.onPrimary, palette.waterBlue),
          greaterThanOrEqualTo(4.5));
      expect(contrast(palette.onPrimary, palette.primaryDark),
          greaterThanOrEqualTo(4.5));
    });
  });

  group('light mode surfaces are told apart', () {
    test('the page is not the same white as a card', () {
      expect(contrast(palette.background, palette.surface),
          greaterThanOrEqualTo(1.08));
    });

    test('a field fill is visible on a card and on the page', () {
      expect(contrast(palette.fieldFill, palette.surface),
          greaterThanOrEqualTo(1.15));
      expect(contrast(palette.fieldFill, palette.background),
          greaterThanOrEqualTo(1.05));
    });

    test('a card border and an empty track are visible on white', () {
      expect(contrast(palette.border, palette.surface),
          greaterThanOrEqualTo(1.25));
      expect(contrast(palette.track, palette.surface),
          greaterThanOrEqualTo(1.25));
    });
  });
}
