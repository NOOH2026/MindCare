@Tags(<String>['screenshots'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/config/features.dart';
import 'package:mindcare/core/theme/app_theme.dart';
import 'package:mindcare/data/local/app_database.dart';
import 'package:mindcare/data/local/auth_repository_local.dart';
import 'package:mindcare/data/providers.dart';
import 'package:mindcare/core/widgets/common.dart';
import 'package:mindcare/core/widgets/mood_visuals.dart';
import 'package:mindcare/data/seed/articles_seed.dart';
import 'package:mindcare/domain/services/chat_engine.dart';
import 'package:mindcare/features/contact/contact_screen.dart';
import 'package:mindcare/domain/services/recommendation_engine.dart';
import 'package:mindcare/features/relaxation/now_card.dart';
import 'package:mindcare/features/relaxation/relax_tab.dart';
import 'package:mindcare/features/games/games_list_screen.dart';
import 'package:mindcare/features/games/memory_game_screen.dart';
import 'package:mindcare/features/games/stroop_game_screen.dart';
import 'package:mindcare/features/settings/settings_screen.dart';
import 'package:mindcare/data/seed/assessments_seed.dart';
import 'package:mindcare/data/seed/relaxation_seed.dart';
import 'package:mindcare/domain/entities/article.dart';
import 'package:mindcare/domain/entities/assessment.dart';
import 'package:mindcare/domain/entities/mood_entry.dart';
import 'package:mindcare/domain/entities/relaxation.dart';
import 'package:mindcare/domain/entities/student_life.dart';
import 'package:mindcare/features/auth/sign_in_screen.dart';
import 'package:mindcare/features/journal/journal_screen.dart';
import 'package:mindcare/features/assessment/band_visuals.dart';
import 'package:mindcare/features/mood/mood_week_chart.dart';
import 'package:mindcare/l10n/generated/app_localizations.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadSystemFont();
    await _loadIconFont();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<Widget> withProviders(Widget child) async => ProviderScope(
        overrides: <Override>[
          sharedPrefsProvider
              .overrideWithValue(await SharedPreferences.getInstance()),
          authRepositoryProvider
              .overrideWithValue(AuthRepositoryLocal(AppDatabase.instance)),
        ],
        child: child,
      );

  const Size phone = Size(390, 844);

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget child, {
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    Size size = phone,
    double scrollBy = 0,
  }) async {
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_Frame(
      locale: locale,
      brightness: brightness,
      child: child,
    ));
    await tester.pumpAndSettle();

    if (scrollBy != 0) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, -scrollBy));
      await tester.pumpAndSettle();
    }

    await tester.runAsync(() async {
      for (final Element e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(_Frame),
      matchesGoldenFile('screenshots/$name.png'),
    );
  }

  testWidgets('01 mood picker', (WidgetTester tester) async {
    await shoot(tester, '01_mood_picker', const _MoodPickerDemo());
  });

  testWidgets('02 weekly chart', (WidgetTester tester) async {
    await shoot(tester, '02_weekly_chart', const _ChartDemo());
  });

  testWidgets('03 assessment question', (WidgetTester tester) async {
    await shoot(tester, '03_assessment', const _AssessmentDemo());
  });

  testWidgets('04 assessment result', (WidgetTester tester) async {
    await shoot(tester, '04_result', const _ResultDemo());
  });

  testWidgets('05 deadlines', (WidgetTester tester) async {
    await shoot(tester, '05_deadlines', const _DeadlinesDemo());
  });

  testWidgets('06 library', (WidgetTester tester) async {
    await shoot(tester, '06_library', const _LibraryDemo());
  });

  testWidgets('07 exercises', (WidgetTester tester) async {
    await shoot(tester, '07_exercises', const _ExercisesDemo());
  });

  testWidgets('08 dark mode', (WidgetTester tester) async {
    await shoot(tester, '08_dark_mode', const _ChartDemo(),
        brightness: Brightness.dark);
  });

  testWidgets('09 focus', (WidgetTester tester) async {
    await shoot(tester, '09_exercises_dark', const _ExercisesDemo(),
        brightness: Brightness.dark);
  });

  testWidgets('10 empty state', (WidgetTester tester) async {
    await shoot(tester, '10_empty_state', const _EmptyDemo());
  });

  testWidgets('11 arabic mood', (WidgetTester tester) async {
    if (!Features.arabic) return;
    await shoot(tester, '11_arabic_mood', const _MoodPickerDemo(),
        locale: const Locale('ar'));
  });

  testWidgets('12 arabic chart', (WidgetTester tester) async {
    if (!Features.arabic) return;
    await shoot(tester, '12_arabic_chart', const _ChartDemo(),
        locale: const Locale('ar'));
  });

  testWidgets('13 arabic deadlines', (WidgetTester tester) async {
    if (!Features.arabic) return;
    await shoot(tester, '13_arabic_deadlines', const _DeadlinesDemo(),
        locale: const Locale('ar'));
  });

  testWidgets('14 contact', (WidgetTester tester) async {
    await shoot(tester, '14_contact', const ContactScreen());
  });

  testWidgets('15 arabic contact', (WidgetTester tester) async {
    if (!Features.arabic) return;
    await shoot(tester, '15_arabic_contact', const ContactScreen(),
        locale: const Locale('ar'));
  });

  testWidgets('16 about', (WidgetTester tester) async {
    await shoot(tester, '16_about',
        await withProviders(const SettingsScreen()),
        scrollBy: 1500);
  });

  testWidgets('24 now card', (WidgetTester tester) async {
    const RecommendationEngine engine = RecommendationEngine();
    final List<Recommendation> recs = engine.evaluate(RecommendationInput(
      recentMoods: const <MoodEntry>[],
      lastAttempt: null,
      recentSessions: const <RelaxationSession>[],
      deadlines: const <Deadline>[],
      focusSessions: const <FocusSession>[],
      now: DateTime(2026, 11, 12, 10),
    ));

    await shoot(
      tester,
      '24_now_card',
      ProviderScope(
        overrides: <Override>[
          sharedPrefsProvider
              .overrideWithValue(await SharedPreferences.getInstance()),
          recommendationsProvider.overrideWith((Ref ref) async => recs),
          exercisesProvider
              .overrideWith((Ref ref) async => RelaxationSeed.all()),
        ],
        child: const _NowDemo(),
      ),
    );
  });

  testWidgets('25 sign in', (WidgetTester tester) async {
    await shoot(tester, '25_sign_in', await withProviders(const SignInScreen()));
  });

  testWidgets('26 arabic sign in', (WidgetTester tester) async {
    if (!Features.arabic) return;
    await shoot(
      tester,
      '26_arabic_sign_in',
      await withProviders(const SignInScreen()),
      locale: const Locale('ar'),
    );
  });

  testWidgets('27 journal', (WidgetTester tester) async {
    await shoot(tester, '27_journal', await withProviders(const JournalScreen()));
  });

  testWidgets('20 games list', (WidgetTester tester) async {
    await shoot(tester, '20_games', const GamesListScreen());
  });

  testWidgets('21 stroop', (WidgetTester tester) async {
    await shoot(tester, '21_stroop', const StroopGameScreen(seed: 7));
  });

  testWidgets('22 memory', (WidgetTester tester) async {
    await shoot(tester, '22_memory', const MemoryGameScreen());
  });

  testWidgets('23 arabic games', (WidgetTester tester) async {
    if (!Features.arabic) return;
    await shoot(tester, '23_arabic_games', const GamesListScreen(),
        locale: const Locale('ar'));
  });

  testWidgets('18 chat topics', (WidgetTester tester) async {
    await shoot(tester, '18_chat_topics', const _ChatDemo());
  });

  testWidgets('19 arabic chat topics', (WidgetTester tester) async {
    if (!Features.arabic) return;
    await shoot(tester, '19_arabic_chat_topics', const _ChatDemo(),
        locale: const Locale('ar'));
  });

  testWidgets('17 arabic about', (WidgetTester tester) async {
    if (!Features.arabic) return;
    await shoot(tester, '17_arabic_about',
        await withProviders(const SettingsScreen()),
        locale: const Locale('ar'), scrollBy: 1500);
  });
}

Future<void> _loadIconFont() async {
  for (final String path in <String>[
    'C:/flutter/bin/cache/dart-sdk/bin/resources/devtools/assets/fonts/'
        'MaterialIcons-Regular.otf',
    'C:/flutter/engine/src/flutter/tools/font_subset/fixtures/'
        'MaterialIcons-Regular.ttf',
  ]) {
    final File f = File(path);
    if (!f.existsSync()) continue;
    final FontLoader loader = FontLoader('MaterialIcons');
    loader.addFont(f.readAsBytes().then(
        (List<int> b) => ByteData.view(Uint8List.fromList(b).buffer)));
    await loader.load();
    return;
  }
}

Future<void> _loadSystemFont() async {
  for (final String path in <String>[
    r'C:\Windows\Fonts\segoeui.ttf',
    r'C:\Windows\Fonts\tahoma.ttf',
    r'C:\Windows\Fonts\arial.ttf',
  ]) {
    final File f = File(path);
    if (!f.existsSync()) continue;
    final FontLoader loader = FontLoader('AppFont');
    loader.addFont(
      f.readAsBytes().then((List<int> b) => ByteData.view(
            Uint8List.fromList(b).buffer,
          )),
    );
    await loader.load();
    return;
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.child,
    required this.locale,
    required this.brightness,
  });

  final Widget child;
  final Locale locale;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final ThemeData base = brightness == Brightness.dark
        ? AppTheme.dark()
        : AppTheme.light();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      theme: _withFont(base),
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<Object?>>[
        AppL10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    );
  }
}

ThemeData _withFont(ThemeData base) {
  const String f = 'AppFont';
  final TextTheme text = base.textTheme.apply(fontFamily: f);
  final TextStyle label = (base.textTheme.labelLarge ?? const TextStyle())
      .copyWith(fontFamily: f);

  return base.copyWith(
    textTheme: text,
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: f),
    appBarTheme: base.appBarTheme.copyWith(titleTextStyle: text.titleLarge),
    filledButtonTheme: FilledButtonThemeData(
      style: (base.filledButtonTheme.style ?? const ButtonStyle())
          .copyWith(textStyle: WidgetStatePropertyAll<TextStyle>(label)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: (base.outlinedButtonTheme.style ?? const ButtonStyle())
          .copyWith(textStyle: WidgetStatePropertyAll<TextStyle>(label)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: (base.textButtonTheme.style ?? const ButtonStyle())
          .copyWith(textStyle: WidgetStatePropertyAll<TextStyle>(label)),
    ),
  );
}

class _MoodPickerDemo extends StatelessWidget {
  const _MoodPickerDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moodTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(l10n.moodHowFeel, style: theme.textTheme.titleLarge),
          const SizedBox(height: 24),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
            children: MoodType.values
                .map((MoodType m) => MoodChoice(
                      mood: m,
                      selected: m == MoodType.calm,
                      onTap: () {},
                    ))
                .toList(),
          ),
          const SizedBox(height: 24),
          Text(l10n.moodNoteLabel, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(hintText: l10n.moodNoteHint),
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          DisclaimerNote(text: l10n.settingsDisclaimerBody),
          const SizedBox(height: 24),
          FilledButton(onPressed: () {}, child: Text(l10n.commonSave)),
        ],
      ),
    );
  }
}

class _ChartDemo extends StatelessWidget {
  const _ChartDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final DateTime today = DateTime(2026, 11, 12);

    List<MoodEntry> seed() {
      const List<MoodType> week = <MoodType>[
        MoodType.calm, MoodType.happy, MoodType.stressed, MoodType.tired,
        MoodType.anxious, MoodType.calm, MoodType.happy,
      ];
      return <MoodEntry>[
        for (int i = 0; i < 7; i++)
          MoodEntry(
            id: '$i',
            userId: 'u',
            mood: week[i],
            entryDate: today.subtract(Duration(days: 6 - i)),
            createdAt: today,
          ),
      ];
    }

    final List<MoodEntry> entries = seed();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.progressTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.progressWeeklyMood,
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 16),
                MoodWeekChart(entries: entries, today: today),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(child: _Stat(value: '3.9', label: l10n.progressAvgMood)),
              const SizedBox(width: 12),
              Expanded(child: _Stat(value: '7', label: l10n.progressEntries)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(child: _Stat(value: '5', label: l10n.progressSessions)),
              const SizedBox(width: 12),
              Expanded(
                  child: _Stat(value: '2', label: l10n.progressAssessments)),
            ],
          ),
          const SizedBox(height: 24),
          SectionCard(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(l10n.progressMostCommon,
                      style: theme.textTheme.titleMedium),
                ),
                const MoodBadge(mood: MoodType.calm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.show_chart, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(value, style: theme.textTheme.displaySmall),
          const SizedBox(height: 4),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _AssessmentDemo extends StatelessWidget {
  const _AssessmentDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool ar = Localizations.localeOf(context).languageCode == 'ar';
    final Assessment a = AssessmentsSeed.academicStress;
    final AssessmentQuestion q = a.questions[2];

    return Scaffold(
      appBar: AppBar(title: Text(ar ? a.titleAr : a.titleEn)),
      body: Column(
        children: <Widget>[
          const LinearProgressIndicator(value: 3 / 8, minHeight: 4),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(l10n.assessQuestionOf(3, 8),
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                Text(ar ? q.textAr : q.textEn,
                    style: theme.textTheme.titleLarge),
                const SizedBox(height: 32),
                ...q.options.map((AnswerOption o) {
                  final bool sel = o.value == 2;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: sel
                            ? theme.colorScheme.primary.withValues(alpha: 0.12)
                            : theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: sel
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            sel
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: sel
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline,
                          ),
                          const SizedBox(width: 16),
                          Text(ar ? o.labelAr : o.labelEn,
                              style: theme.textTheme.bodyLarge),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                      onPressed: () {}, child: Text(l10n.commonBack)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                      onPressed: () {}, child: Text(l10n.commonNext)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultDemo extends StatelessWidget {
  const _ResultDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.assessResultTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const SizedBox(height: 16),
          const Center(child: BandChip(band: ScoreBand.mild, large: true)),
          const SizedBox(height: 16),
          Center(
            child: Text(l10n.assessScore(9, 24),
                style: theme.textTheme.displaySmall),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: 9 / 24,
              minHeight: 10,
              backgroundColor:
                  theme.colorScheme.outline.withValues(alpha: 0.3),
              valueColor: AlwaysStoppedAnimation<Color>(
                  BandVisuals.color(ScoreBand.mild)),
            ),
          ),
          const SizedBox(height: 24),
          DisclaimerNote(
              text: l10n.assessNotDiagnosis, icon: Icons.shield_outlined),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.assessSuggestions),
          ...(Localizations.localeOf(context).languageCode == 'ar'
                  ? const <String>[
                      'جرّب تمرين تنفّسٍ قصيرًا في الأيّام المزدحمة.',
                      'اقرأ شيئًا قصيرًا عن إدارة الضغط الدراسي.',
                      'انتبِه لنومك — فهو أوّل ما يتأثّر وآخر ما نلاحظه.',
                    ]
                  : const <String>[
                      'Try a short breathing exercise on busy days.',
                      'Read something short about managing study pressure.',
                      'Watch your sleep — it is the first thing affected and '
                          'the last thing noticed.',
                    ])
              .map(
            (String t) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.check_circle_outline,
                      size: 19, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(t, style: theme.textTheme.bodyMedium)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeadlinesDemo extends StatelessWidget {
  const _DeadlinesDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool ar = Localizations.localeOf(context).languageCode == 'ar';
    final List<(String, String, DeadlineKind, int)> items = ar
        ? <(String, String, DeadlineKind, int)>[
            ('امتحان التفاضل النصفي', 'MATH 201', DeadlineKind.exam, 2),
            ('تقرير معمل الفيزياء', 'PHYS 105', DeadlineKind.assignment, 5),
            ('عرض مشروع التخرج', 'CS 492', DeadlineKind.presentation, 12),
          ]
        : <(String, String, DeadlineKind, int)>[
            ('Calculus midterm', 'MATH 201', DeadlineKind.exam, 2),
            ('Physics lab report', 'PHYS 105', DeadlineKind.assignment, 5),
            ('Final project presentation', 'CS 492',
                DeadlineKind.presentation, 12),
          ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.deadlinesTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: items.map((
          (String, String, DeadlineKind, int) it,
        ) {
          final int days = it.$4;
          final Color tint = days <= 3
              ? const Color(0xFFD1664A)
              : (days <= 7
                  ? theme.colorScheme.primary
                  : const Color(0xFF8E8A9C));
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SectionCard(
              child: Row(
                children: <Widget>[
                  Container(
                    width: 56,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: <Widget>[
                        Text('$days',
                            style: theme.textTheme.headlineSmall
                                ?.copyWith(color: tint)),
                        Text(l10n.deadlineDays,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: tint, fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(it.$1, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(it.$2, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  Icon(Icons.check_circle_outline,
                      color: theme.colorScheme.outline),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _LibraryDemo extends StatelessWidget {
  const _LibraryDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final List<Article> list = ArticlesSeed.all().take(4).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.libraryTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: list
            .map((Article a) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          a.category.name,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? a.titleAr
                              : a.titleEn,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? a.summaryAr
                              : a.summaryEn,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _ExercisesDemo extends StatelessWidget {
  const _ExercisesDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final List<RelaxationExercise> list = RelaxationSeed.all();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.relaxTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(l10n.relaxSubtitle, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          ...list.map((RelaxationExercise e) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SectionCard(
                  child: Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary
                              .withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          e.kind == RelaxationKind.breathing
                              ? Icons.air_outlined
                              : Icons.spa_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              Localizations.localeOf(context)
                                          .languageCode ==
                                      'ar'
                                  ? e.titleAr
                                  : e.titleEn,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.relaxDuration(
                                  (e.durationSeconds / 60).ceil()),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.play_circle_outline,
                          color: theme.colorScheme.primary, size: 28),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class _EmptyDemo extends StatelessWidget {
  const _EmptyDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.deadlinesTitle)),
      body: EmptyState(
        icon: Icons.event_note_outlined,
        title: l10n.deadlinesEmpty,
        body: l10n.deadlinesEmptyBody,
        action: FilledButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.add),
          label: Text(l10n.deadlineAdd),
        ),
      ),
    );
  }
}

class _ChatDemo extends StatelessWidget {
  const _ChatDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.chatTitle)),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: DisclaimerNote(
              text: l10n.chatDisclaimer,
              icon: Icons.smart_toy_outlined,
            ),
          ),
          const Spacer(),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.6)),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  height: 56,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    itemCount: ChatEngine.suggestions.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (BuildContext context, int i) => Center(
                      child: ActionChip(
                        label: Text(
                            ChatEngine.suggestions[i].starter(arabic)),
                        side: BorderSide(
                          color: theme.colorScheme.outline
                              .withValues(alpha: 0.8),
                        ),
                        onPressed: () {},
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: l10n.chatHint,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      IconButton.filled(
                        onPressed: () {},
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NowDemo extends StatelessWidget {
  const _NowDemo();

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navRecharge)),
      body: Padding(
        padding: AppSpacing.screen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.relaxTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.relaxSubtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.xl),
            const NowCard(),
          ],
        ),
      ),
    );
  }
}
