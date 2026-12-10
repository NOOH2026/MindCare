import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/theme/app_theme.dart';
import 'package:mindcare/core/widgets/common.dart';
import 'package:mindcare/core/widgets/mood_visuals.dart';
import 'package:mindcare/domain/entities/mood_entry.dart';
import 'package:mindcare/features/mood/mood_week_chart.dart';
import 'package:mindcare/l10n/generated/app_localizations.dart';

Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    theme: AppTheme.light(),
    supportedLocales: AppL10n.supportedLocales,
    localizationsDelegates: const <LocalizationsDelegate<Object?>>[
      AppL10n.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  );
}

MoodEntry entryFor(MoodType mood, int daysAgo) {
  final DateTime day =
      MoodEntry.dayOf(DateTime.now().subtract(Duration(days: daysAgo)));
  return MoodEntry(
    id: 'e$daysAgo',
    userId: 'u1',
    mood: mood,
    entryDate: day,
    createdAt: day,
  );
}

void main() {
  group('localisation', () {
    testWidgets('English and Arabic both resolve', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(Builder(
        builder: (BuildContext c) => Text(AppL10n.of(c).moodHappy),
      )));
      expect(find.text('Happy'), findsOneWidget);

      await tester.pumpWidget(wrap(
        Builder(builder: (BuildContext c) => Text(AppL10n.of(c).moodHappy)),
        locale: const Locale('ar'),
      ));
      await tester.pumpAndSettle();
      expect(find.text('سعيد'), findsOneWidget);
    });

    testWidgets('an Arabic locale lays out right-to-left',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(
        Builder(
          builder: (BuildContext c) =>
              Text(Directionality.of(c) == TextDirection.rtl ? 'rtl' : 'ltr'),
        ),
        locale: const Locale('ar'),
      ));
      await tester.pumpAndSettle();
      expect(find.text('rtl'), findsOneWidget);
    });

    testWidgets('plural forms resolve in both languages',
        (WidgetTester tester) async {
      for (final (Locale locale, int count) in <(Locale, int)>[
        (const Locale('en'), 0),
        (const Locale('en'), 1),
        (const Locale('en'), 5),
        (const Locale('ar'), 0),
        (const Locale('ar'), 1),
        (const Locale('ar'), 2),
        (const Locale('ar'), 5),
        (const Locale('ar'), 20),
      ]) {
        await tester.pumpWidget(wrap(
          Builder(
            builder: (BuildContext c) =>
                Text(AppL10n.of(c).homeStreakDays(count)),
          ),
          locale: locale,
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: '${locale.languageCode} / $count');
      }
    });
  });

  group('EmptyState', () {
    testWidgets('shows its title, body and action',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(EmptyState(
        icon: Icons.mood_outlined,
        title: 'No entries',
        body: 'Log how you feel.',
        action: FilledButton(onPressed: () {}, child: const Text('Add')),
      )));

      expect(find.text('No entries'), findsOneWidget);
      expect(find.text('Log how you feel.'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
    });

    testWidgets('works with no body and no action',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'Nothing here',
      )));
      expect(find.text('Nothing here'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('MoodChoice', () {
    testWidgets('reports the tap', (WidgetTester tester) async {
      MoodType? tapped;
      await tester.pumpWidget(wrap(MoodChoice(
        mood: MoodType.calm,
        selected: false,
        onTap: () => tapped = MoodType.calm,
      )));

      await tester.tap(find.byType(MoodChoice));
      expect(tapped, MoodType.calm);
    });

    testWidgets('every mood has a distinct icon', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(Column(
        children: MoodType.values
            .map((MoodType m) =>
                MoodChoice(mood: m, selected: false, onTap: () {}))
            .toList(),
      )));

      for (final MoodType m in MoodType.values) {
        expect(find.byIcon(MoodVisuals.icon(m)), findsOneWidget,
            reason: 'duplicate or missing icon for ${m.name}');
      }
    });

    test('every mood has a distinct colour', () {
      final Set<int> colours = MoodType.values
          .map((MoodType m) => MoodVisuals.color(m).toARGB32())
          .toSet();
      expect(colours.length, MoodType.values.length);
    });
  });

  group('MoodWeekChart', () {
    testWidgets('renders a placeholder when there is no data',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(
        const SizedBox(
            width: 360, child: MoodWeekChart(entries: <MoodEntry>[])),
      ));
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('renders a full week without error',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(SizedBox(
        width: 360,
        child: MoodWeekChart(entries: <MoodEntry>[
          entryFor(MoodType.happy, 0),
          entryFor(MoodType.calm, 1),
          entryFor(MoodType.stressed, 2),
          entryFor(MoodType.sad, 3),
          entryFor(MoodType.tired, 4),
          entryFor(MoodType.anxious, 5),
          entryFor(MoodType.calm, 6),
        ]),
      )));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders with gaps in the week', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(SizedBox(
        width: 360,
        child: MoodWeekChart(entries: <MoodEntry>[
          entryFor(MoodType.happy, 0),
          entryFor(MoodType.sad, 4),
        ]),
      )));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('ignores entries older than the window',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(SizedBox(
        width: 360,
        child: MoodWeekChart(entries: <MoodEntry>[entryFor(MoodType.sad, 40)]),
      )));
      await tester.pumpAndSettle();
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('a pinned window draws entries from that same week',
        (WidgetTester tester) async {
      final DateTime pinned = DateTime(2026, 11, 12);

      MoodEntry on(MoodType mood, int daysBefore) {
        final DateTime day =
            MoodEntry.dayOf(pinned.subtract(Duration(days: daysBefore)));
        return MoodEntry(
          id: 'p$daysBefore',
          userId: 'u1',
          mood: mood,
          entryDate: day,
          createdAt: day,
        );
      }

      await tester.pumpWidget(wrap(SizedBox(
        width: 360,
        child: MoodWeekChart(
          today: pinned,
          entries: <MoodEntry>[on(MoodType.calm, 0), on(MoodType.happy, 3)],
        ),
      )));
      await tester.pumpAndSettle();

      expect(find.text('—'), findsNothing,
          reason: 'entries inside the pinned window must be drawn, however '
              'far the real clock has moved past it');
      expect(tester.takeException(), isNull);
    });

    testWidgets('the same entries fall outside the clock-based window',
        (WidgetTester tester) async {
      final DateTime pinned = DateTime(2026, 11, 12);

      await tester.pumpWidget(wrap(SizedBox(
        width: 360,
        child: MoodWeekChart(
          entries: <MoodEntry>[
            MoodEntry(
              id: 'p0',
              userId: 'u1',
              mood: MoodType.calm,
              entryDate: pinned,
              createdAt: pinned,
            ),
          ],
        ),
      )));
      await tester.pumpAndSettle();
      expect(find.text('—'), findsOneWidget);
    });
  });

  group('theme', () {
    test('light and dark both build', () {
      expect(AppTheme.light().brightness, Brightness.light);
      expect(AppTheme.dark().brightness, Brightness.dark);
    });

    test('body text stays readable on its surface in both themes', () {
      for (final ThemeData theme in <ThemeData>[
        AppTheme.light(),
        AppTheme.dark(),
      ]) {
        final Color? body = theme.textTheme.bodyMedium?.color;
        expect(body, isNotNull);
        final double ratio = _contrast(body!, theme.colorScheme.surface);
        expect(ratio, greaterThan(4.5),
            reason: '${theme.brightness.name}: contrast ${ratio.toStringAsFixed(2)}');
      }
    });
  });
}

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

  return 0.2126 * channel(c.r) +
      0.7152 * channel(c.g) +
      0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final double la = _luminance(a);
  final double lb = _luminance(b);
  final double hi = math.max(la, lb);
  final double lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}
