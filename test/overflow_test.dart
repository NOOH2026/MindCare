import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/theme/app_theme.dart';
import 'package:mindcare/features/auth/forgot_password_screen.dart';
import 'package:mindcare/features/auth/sign_in_screen.dart';
import 'package:mindcare/features/auth/sign_up_screen.dart';
import 'package:mindcare/features/onboarding/onboarding_screen.dart';
import 'package:mindcare/features/splash/splash_screen.dart';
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

  final Map<String, Widget Function()> screens = <String, Widget Function()>{
    'splash': () => const SplashScreen(),
    'onboarding': () => const OnboardingScreen(),
    'sign in': () => const SignInScreen(),
    'sign up': () => const SignUpScreen(),
    'forgot password': () => const ForgotPasswordScreen(),
  };

  const List<(String, Size)> sizes = <(String, Size)>[
    ('320x568 (smallest)', Size(320, 568)),
    ('360x640 (common Android)', Size(360, 640)),
    ('390x844 (iPhone)', Size(390, 844)),
  ];

  for (final (String label, Size size) in sizes) {
    group(label, () {
      for (final MapEntry<String, Widget Function()> entry
          in screens.entries) {
        for (final Locale locale in <Locale>[
          const Locale('en'),
          const Locale('ar'),
        ]) {
          testWidgets('${entry.key} · ${locale.languageCode}',
              (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            await tester.pumpWidget(wrap(entry.value(), locale: locale));
            await tester.pump();

            expect(tester.takeException(), isNull,
                reason: '${entry.key} overflows at ${size.width.toInt()}px '
                    'in ${locale.languageCode}');
          });
        }
      }
    });
  }

  testWidgets('page scrolling stays vertical at the smallest width',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrap(const SignInScreen()));
    await tester.pump();

    final Iterable<SingleChildScrollView> pages =
        tester.widgetList<SingleChildScrollView>(
            find.byType(SingleChildScrollView));
    expect(pages, isNotEmpty);
    for (final SingleChildScrollView v in pages) {
      expect(v.scrollDirection, Axis.vertical,
          reason: 'the page scroll view turned horizontal');
    }
  });
}
