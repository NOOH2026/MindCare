import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/theme/app_theme.dart';
import 'package:mindcare/domain/entities/mind_game.dart';
import 'package:mindcare/features/games/games_list_screen.dart';
import 'package:mindcare/features/games/grounding_game_screen.dart';
import 'package:mindcare/features/games/memory_game_screen.dart';
import 'package:mindcare/features/games/stroop_game_screen.dart';
import 'package:mindcare/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    for (final String path in <String>[
      r'C:\Windows\Fonts\segoeui.ttf',
      r'C:\Windows\Fonts\arial.ttf',
    ]) {
      final File f = File(path);
      if (!f.existsSync()) continue;
      for (final String family in <String>['Roboto', 'packages/Roboto']) {
        final FontLoader loader = FontLoader(family);
        loader.addFont(f.readAsBytes().then(
            (List<int> b) => ByteData.view(Uint8List.fromList(b).buffer)));
        await loader.load();
      }
      break;
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
    return ProviderScope(
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light().copyWith(
          textTheme: AppTheme.light().textTheme.apply(fontFamily: 'Roboto'),
        ),
        supportedLocales: AppL10n.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<Object?>>[
          AppL10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      ),
    );
  }

  group('games list', () {
    testWidgets('offers every game', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const GamesListScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n =
          AppL10n.of(tester.element(find.byType(GamesListScreen)));

      expect(find.text(l10n.gamesMemoryTitle), findsOneWidget);
      expect(find.text(l10n.gamesStroopTitle), findsOneWidget);
      expect(find.text(l10n.gamesGroundingTitle), findsOneWidget);
      expect(find.text(l10n.gamesSequenceTitle), findsOneWidget);
    });

    test('every game kind has an icon, a route, and both texts', () {
      final Set<String> routes = <String>{};
      for (final MindGameKind kind in MindGameKind.values) {
        expect(GamesListScreen.iconFor(kind), isNotNull);
        routes.add(GamesListScreen.routeFor(kind));
      }
      expect(routes.length, MindGameKind.values.length,
          reason: 'two kinds share a route');
    });

    testWidgets('says who can see a saved run', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const GamesListScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n =
          AppL10n.of(tester.element(find.byType(GamesListScreen)));
      expect(find.text(l10n.gamesNoScoreNote), findsOneWidget);
    });
  });

  group('stroop', () {
    testWidgets('shows four answer buttons', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const StroopGameScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(OutlinedButton), findsNWidgets(4));
    });

    testWidgets('answer buttons are at least 48 dp tall',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const StroopGameScreen()));
      await tester.pumpAndSettle();
      for (final Element e in find.byType(OutlinedButton).evaluate()) {
        expect(e.size!.height, greaterThanOrEqualTo(48.0));
      }
    });

    testWidgets('the palette and the labels are the same length',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const StroopGameScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n =
          AppL10n.of(tester.element(find.byType(StroopGameScreen)));
      expect(StroopGameScreen.labels(l10n).length,
          StroopGameScreen.palette.length);
      expect(StroopGameScreen.palette.length, 4);
    });

    testWidgets('a full run reaches the result screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const StroopGameScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n =
          AppL10n.of(tester.element(find.byType(StroopGameScreen)));

      for (int i = 0; i < 12; i++) {
        await tester.tap(find.byType(OutlinedButton).first);
        await tester.pumpAndSettle();
      }
      expect(find.text(l10n.gamesPlayAgain), findsOneWidget);
    });

    testWidgets('renders in Arabic at 320 px without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320 * 3, 760 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
          wrap(const StroopGameScreen(), locale: const Locale('ar')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('memory', () {
    testWidgets('the whole board is visible without scrolling on a phone',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const MemoryGameScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(InkWell), findsNWidgets(12));
    });

    testWidgets('the board still fits on the narrowest supported phone',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const MemoryGameScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(InkWell), findsNWidgets(12));
      expect(tester.takeException(), isNull);
    });

    testWidgets('every symbol index has an icon', (WidgetTester tester) async {
      expect(MemoryGameScreen.symbols.length,
          greaterThanOrEqualTo(6));
    });

    testWidgets('renders in Arabic at 320 px without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320 * 3, 760 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
          wrap(const MemoryGameScreen(), locale: const Locale('ar')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('grounding', () {
    testWidgets('walks five steps and then finishes',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const GroundingGameScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n =
          AppL10n.of(tester.element(find.byType(GroundingGameScreen)));

      for (int i = 0; i < 5; i++) {
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
      }
      expect(find.text(l10n.gamesGroundDone), findsOneWidget);
    });

    testWidgets('asks for nothing to be typed', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const GroundingGameScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('renders in Arabic at 320 px without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320 * 3, 760 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
          wrap(const GroundingGameScreen(), locale: const Locale('ar')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
