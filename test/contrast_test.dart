import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/theme/accessible_tint.dart';
import 'package:mindcare/core/theme/app_colors.dart';
import 'package:mindcare/core/theme/app_theme.dart';
import 'package:mindcare/domain/entities/assessment.dart';
import 'package:mindcare/domain/entities/mood_entry.dart';
import 'package:mindcare/features/assessment/band_visuals.dart';

void main() {
  group('body text on surface', () {
    for (final ThemeData theme in <ThemeData>[
      AppTheme.light(),
      AppTheme.dark(),
    ]) {
      final String mode = theme.brightness.name;

      test('$mode: bodyMedium >= 4.5:1', () {
        final double r =
            contrast(theme.textTheme.bodyMedium!.color!, theme.colorScheme.surface);
        expect(r, greaterThanOrEqualTo(4.5), reason: '$mode ${r.toStringAsFixed(2)}:1');
      });

      test('$mode: bodySmall (secondary text) >= 4.5:1', () {
        final double r =
            contrast(theme.textTheme.bodySmall!.color!, theme.colorScheme.surface);
        expect(r, greaterThanOrEqualTo(4.5), reason: '$mode ${r.toStringAsFixed(2)}:1');
      });

      test('$mode: text on primary fill >= 4.5:1', () {
        final double r =
            contrast(theme.colorScheme.onPrimary, theme.colorScheme.primary);
        expect(r, greaterThanOrEqualTo(4.5), reason: '$mode ${r.toStringAsFixed(2)}:1');
      });

      test('$mode: outline is visible against surface >= 1.4:1', () {
        final double r =
            contrast(theme.colorScheme.outline, theme.colorScheme.surface);
        expect(r, greaterThan(1.4), reason: '$mode ${r.toStringAsFixed(2)}:1');
      });
    }
  });

  group('mood colours as chip text', () {
    for (final ThemeData theme in <ThemeData>[
      AppTheme.light(),
      AppTheme.dark(),
    ]) {
      final String mode = theme.brightness.name;
      for (final MoodType mood in MoodType.values) {
        test('$mode: ${mood.name} badge label >= 3.0:1', () {
          final Color tint = moodColor(mood);
          final Color bg = tint.chipFill(theme.colorScheme.surface);
          final double r = contrast(tint.chipLabel(theme.colorScheme.surface), bg);
          expect(r, greaterThanOrEqualTo(3.0),
              reason: '$mode ${mood.name} ${r.toStringAsFixed(2)}:1');
        });
      }
    }
  });

  group('assessment band chips', () {
    for (final ThemeData theme in <ThemeData>[
      AppTheme.light(),
      AppTheme.dark(),
    ]) {
      final String mode = theme.brightness.name;
      for (final ScoreBand band in ScoreBand.values) {
        test('$mode: ${band.name} chip label >= 3.0:1', () {
          final Color tint = BandVisuals.color(band);
          final Color bg = tint.chipFill(theme.colorScheme.surface);
          final double r = contrast(tint.chipLabel(theme.colorScheme.surface), bg);
          expect(r, greaterThanOrEqualTo(3.0),
              reason: '$mode ${band.name} ${r.toStringAsFixed(2)}:1');
        });
      }
    }
  });

  test('the crisis colour is distinguishable from the brand colour', () {
    final double gap = hueGap(AppColors.crisis, AppColors.primary);
    expect(gap, greaterThan(60),
        reason: 'hue gap ${gap.toStringAsFixed(0)}°');
  });

  test('no two mood colours are confusable', () {
    final List<MoodType> moods = MoodType.values;
    for (int i = 0; i < moods.length; i++) {
      for (int j = i + 1; j < moods.length; j++) {
        final HSLColor a = HSLColor.fromColor(moodColor(moods[i]));
        final HSLColor b = HSLColor.fromColor(moodColor(moods[j]));

        final bool bothVivid = a.saturation > 0.25 && b.saturation > 0.25;
        final double hue = bothVivid
            ? hueGap(moodColor(moods[i]), moodColor(moods[j]))
            : 0;

        final bool separated = hue > 20 ||
            (a.saturation - b.saturation).abs() > 0.22 ||
            (a.lightness - b.lightness).abs() > 0.18;

        expect(separated, isTrue,
            reason: '${moods[i].name} vs ${moods[j].name}: '
                'hue ${hue.toStringAsFixed(0)}° · '
                'sat ${(a.saturation - b.saturation).abs().toStringAsFixed(2)} · '
                'light ${(a.lightness - b.lightness).abs().toStringAsFixed(2)}');
      }
    }
  });
}

Color moodColor(MoodType mood) => switch (mood) {
      MoodType.happy => AppColors.moodHappy,
      MoodType.calm => AppColors.moodCalm,
      MoodType.stressed => AppColors.moodStressed,
      MoodType.anxious => AppColors.moodAnxious,
      MoodType.sad => AppColors.moodSad,
      MoodType.tired => AppColors.moodTired,
    };

Color composite(Color fg, Color bg) {
  final double a = fg.a;
  return Color.from(
    alpha: 1,
    red: fg.r * a + bg.r * (1 - a),
    green: fg.g * a + bg.g * (1 - a),
    blue: fg.b * a + bg.b * (1 - a),
  );
}

double luminance(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final double la = luminance(a);
  final double lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double hueGap(Color a, Color b) {
  final double ha = HSLColor.fromColor(a).hue;
  final double hb = HSLColor.fromColor(b).hue;
  final double d = (ha - hb).abs();
  return d > 180 ? 360 - d : d;
}
