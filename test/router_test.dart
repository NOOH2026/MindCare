import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindcare/core/config/features.dart';
import 'package:mindcare/core/router/app_router.dart';
import 'package:mindcare/data/local/app_database.dart';

void main() {
  const List<(String, String)> namedRoutes = <(String, String)>[
    ('splash', AppRoutes.splash),
    ('onboarding', AppRoutes.onboarding),
    ('signIn', AppRoutes.signIn),
    ('signUp', AppRoutes.signUp),
    ('forgot', AppRoutes.forgot),
    ('home', AppRoutes.home),
    ('moodLog', AppRoutes.moodLog),
    ('moodHistory', AppRoutes.moodHistory),
    ('assessments', AppRoutes.assessments),
    ('chat', AppRoutes.chat),
    ('safety', AppRoutes.safety),
    ('library', AppRoutes.library),
    ('appointments', AppRoutes.appointments),
    ('bookAppointment', AppRoutes.bookAppointment),
    ('settings', AppRoutes.settings),
    ('focus', AppRoutes.focus),
    ('deadlines', AppRoutes.deadlines),
    ('contact', AppRoutes.contact),
    ('games', AppRoutes.games),
    ('gameMemory', AppRoutes.gameMemory),
    ('gameStroop', AppRoutes.gameStroop),
    ('gameGrounding', AppRoutes.gameGrounding),
    ('gameSequence', AppRoutes.gameSequence),
    ('counsellorHome', AppRoutes.counsellorHome),
    ('adminHome', AppRoutes.adminHome),
  ];

  const List<(String, String)> paramRoutes = <(String, String)>[
    ('assessment run', '/assessment/run/academic_stress_v1'),
    ('assessment result', '/assessment/result/abc-123'),
    ('article', '/library/art_deadline_pile'),
    ('relax exercise', '/relax/box_breathing'),
    ('counsellor student', '/counsellor/student/abc-123'),
  ];

  bool resolves(List<RouteBase> routes, String location, [String prefix = '']) {
    for (final RouteBase route in routes) {
      if (route is! GoRoute) {
        if (resolves(route.routes, location, prefix)) return true;
        continue;
      }

      final String full = route.path.startsWith('/')
          ? route.path
          : '$prefix/${route.path}'.replaceAll('//', '/');

      if (_patternMatches(full, location)) return true;
      if (resolves(route.routes, location, full)) return true;
    }
    return false;
  }

  late List<RouteBase> routes;

  setUp(() {
    routes = buildAppRoutes();
  });

  group('every declared route resolves', () {
    for (final (String name, String path) in namedRoutes) {
      test('$name -> $path', () {
        expect(resolves(routes, path), isTrue,
            reason: 'AppRoutes.$name ("$path") is not registered');
      });
    }
  });

  group('parameterised routes resolve', () {
    for (final (String name, String path) in paramRoutes) {
      test('$name -> $path', () {
        expect(resolves(routes, path), isTrue,
            reason: '"$path" is not registered');
      });
    }
  });

  group('switched-off features are not reachable by route', () {

    void expectGated(String path, bool featureOn) {
      expect(
        featureGateRedirect(path),
        featureOn ? isNull : AppRoutes.home,
        reason: path,
      );
    }

    test('the student feature areas follow their flags', () {
      expectGated(AppRoutes.assessments, Features.assessments);
      expectGated(AppRoutes.library, Features.tips);
      expectGated(AppRoutes.focus, Features.study);
      expectGated(AppRoutes.deadlines, Features.study);
      expectGated(AppRoutes.appointments, Features.counselling);
      expectGated(AppRoutes.contact, Features.counselling);
    });

    test('a child path is gated with its parent', () {
      expectGated('/assessment/run/academic_stress_v1', Features.assessments);
      expectGated('/library/art_deadline_pile', Features.tips);
      expectGated('/appointments/book', Features.counselling);
    });

    test('what is always on is never gated', () {
      for (final String path in <String>[
        AppRoutes.home,
        AppRoutes.moodLog,
        AppRoutes.moodHistory,
        AppRoutes.chat,
        AppRoutes.journal,
        AppRoutes.games,
        AppRoutes.safety,
        AppRoutes.settings,
        '/relax/box_breathing',
      ]) {
        expect(featureGateRedirect(path), isNull, reason: path);
      }
    });

    test('a prefix match does not catch an unrelated path', () {
      expect(featureGateRedirect('/focused'), isNull);
      expect(featureGateRedirect('/libraryx'), isNull);
    });

    test('the role landing screens are left alone', () {
      expect(featureGateRedirect(AppRoutes.counsellorHome), isNull);
      expect(featureGateRedirect(AppRoutes.adminHome), isNull);
    });
  });

  test('an unknown path does not resolve', () {
    expect(resolves(routes, '/definitely-not-a-route'), isFalse);
    expect(resolves(routes, '/library/x/y/z'), isFalse);
  });

  test('no two routes declare the same full path', () {
    final List<String> all = <String>[];

    void walk(List<RouteBase> rs, String prefix) {
      for (final RouteBase r in rs) {
        if (r is! GoRoute) {
          walk(r.routes, prefix);
          continue;
        }
        final String full = r.path.startsWith('/')
            ? r.path
            : '$prefix/${r.path}'.replaceAll('//', '/');
        all.add(full);
        walk(r.routes, full);
      }
    }

    walk(routes, '');
    expect(all.toSet().length, all.length,
        reason: 'duplicate paths: $all');
  });

  group('every screen has a way in', () {

    String librarySource() {
      final StringBuffer out = StringBuffer();
      for (final FileSystemEntity f
          in Directory('lib').listSync(recursive: true)) {
        if (f is File && f.path.endsWith('.dart')) {
          out.write(f.readAsStringSync());
        }
      }
      return out.toString();
    }

    test('nothing is declared and registered but never navigated to', () {
      final String code = librarySource();

      bool navigatesTo(String route) =>
          code.contains('context.go($route)') ||
          code.contains('context.push($route)') ||
          code.contains('return $route;');

      const List<String> reachable = <String>[
        'AppRoutes.onboarding',
        'AppRoutes.signIn',
        'AppRoutes.signUp',
        'AppRoutes.forgot',
        'AppRoutes.moodLog',
        'AppRoutes.moodHistory',
        'AppRoutes.assessments',
        'AppRoutes.safety',
        'AppRoutes.library',
        'AppRoutes.appointments',
        'AppRoutes.bookAppointment',
        'AppRoutes.settings',
        'AppRoutes.focus',
        'AppRoutes.deadlines',
        if (Features.counselling) 'AppRoutes.contact',
        'AppRoutes.journal',
      ];

      for (final String route in reachable) {
        expect(navigatesTo(route), isTrue,
            reason: '$route is declared and registered, but nothing '
                'navigates to it — a screen with no door');
      }

      for (final String screen in <String>['ChatScreen()', 'GamesListScreen()']) {
        expect(code.contains('_Tab(const $screen'), isTrue,
            reason: '$screen is not a tab and nothing pushes it either');
      }
    });

    test('the check can fail', () {
      final String code = librarySource();
      expect(code.contains('context.go(AppRoutes.nowhere)'), isFalse);
      expect(code.contains('context.push(AppRoutes.nowhere)'), isFalse);
    });

    test('the introduction is shown before sign-in on a first run', () {
      final String router =
          File('lib/core/router/app_router.dart').readAsStringSync();
      expect(router, contains('onboardingSeenProvider'));
      expect(router, contains('return AppRoutes.onboarding'));
    });

    test('the administrator role has an account that can reach it', () {
      expect(
        AppDatabase.demoAccounts
            .map(((String, String, String) r) => r.$3)
            .toSet(),
        containsAll(<String>['student', 'counsellor', 'admin']),
      );
    });
  });
}

bool _patternMatches(String pattern, String location) {
  final List<String> p =
      pattern.split('/').where((String s) => s.isNotEmpty).toList();
  final List<String> l =
      location.split('/').where((String s) => s.isNotEmpty).toList();

  if (p.length != l.length) return false;
  for (int i = 0; i < p.length; i++) {
    if (p[i].startsWith(':')) continue;
    if (p[i] != l[i]) return false;
  }
  return true;
}
