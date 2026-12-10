import 'dart:math' as math;

import 'package:flutter/material.dart';

class AccessibleTint {
  const AccessibleTint._();

  static Color on(
    Color tint,
    Color background, {
    double minRatio = 3.0,
  }) {
    if (contrast(tint, background) >= minRatio) return tint;

    final HSLColor base = HSLColor.fromColor(tint);
    final bool darken = luminance(background) > luminance(tint);

    Color best = tint;
    double bestRatio = contrast(tint, background);

    for (double step = 0.02; step <= 1.0; step += 0.02) {
      final double l = darken
          ? (base.lightness - step).clamp(0.0, 1.0)
          : (base.lightness + step).clamp(0.0, 1.0);

      final Color candidate = base.withLightness(l).toColor();
      final double ratio = contrast(candidate, background);

      if (ratio > bestRatio) {
        bestRatio = ratio;
        best = candidate;
      }
      if (ratio >= minRatio) return candidate;
      if (l == 0.0 || l == 1.0) break;
    }

    return best;
  }

  static Color composite(Color foreground, Color background) {
    final double a = foreground.a;
    return Color.from(
      alpha: 1,
      red: foreground.r * a + background.r * (1 - a),
      green: foreground.g * a + background.g * (1 - a),
      blue: foreground.b * a + background.b * (1 - a),
    );
  }

  static double luminance(Color c) {
    double channel(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  static double contrast(Color a, Color b) {
    final double la = luminance(a);
    final double lb = luminance(b);
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }
}

extension TintedChipColors on Color {
  Color chipFill(Color surface, {double alpha = 0.16}) =>
      AccessibleTint.composite(withValues(alpha: alpha), surface);

  Color chipLabel(Color surface, {double alpha = 0.16, double minRatio = 3.0}) =>
      AccessibleTint.on(
        this,
        chipFill(surface, alpha: alpha),
        minRatio: minRatio,
      );
}
