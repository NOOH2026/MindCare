import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/config/features.dart';
import 'package:mindcare/core/config/app_config.dart';
import 'package:mindcare/core/theme/app_theme.dart';
import 'package:mindcare/features/contact/contact_screen.dart';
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

  AppL10n l10nOf(WidgetTester tester) =>
      AppL10n.of(tester.element(find.byType(ContactScreen)));

  group('ContactChannel.uri', () {
    test('phone becomes a tel: URI', () {
      const ContactChannel c = ContactChannel(
        method: ContactMethod.phone,
        labelEn: 'Reception',
        labelAr: 'الاستقبال',
        value: '+96812345678',
      );
      expect(c.uri!.scheme, 'tel');
      expect(c.uri!.path, '+96812345678');
    });

    test('email becomes a mailto: URI', () {
      const ContactChannel c = ContactChannel(
        method: ContactMethod.email,
        labelEn: 'Counselling',
        labelAr: 'الإرشاد',
        value: 'counselling@example.edu',
      );
      expect(c.uri!.scheme, 'mailto');
      expect(c.uri!.path, 'counselling@example.edu');
    });

    test('a bare domain is upgraded to https, not left scheme-less', () {
      const ContactChannel c = ContactChannel(
        method: ContactMethod.website,
        labelEn: 'Student services',
        labelAr: 'خدمات الطلبة',
        value: 'example.edu/wellbeing',
      );
      expect(c.uri!.scheme, 'https');
      expect(c.uri!.host, 'example.edu');
    });

    test('an explicit scheme is left alone', () {
      const ContactChannel c = ContactChannel(
        method: ContactMethod.website,
        labelEn: 'Student services',
        labelAr: 'خدمات الطلبة',
        value: 'https://example.edu',
      );
      expect(c.uri.toString(), 'https://example.edu');
    });

    test('an office has no URI — it is copied, not opened', () {
      const ContactChannel c = ContactChannel(
        method: ContactMethod.office,
        labelEn: 'Building C, room 14',
        labelAr: 'مبنى ج، غرفة ١٤',
        value: 'Building C, room 14',
      );
      expect(c.uri, isNull);
    });

    test('every method has an icon', () {
      for (final ContactMethod m in ContactMethod.values) {
        expect(ContactScreen.iconFor(m), isNotNull, reason: 'no icon for $m');
      }
    });
  });

  group('shipped configuration', () {
    test('contact channels ship empty, like the emergency numbers', () {
      expect(AppConfig.contactChannels, isEmpty);
    });

    test('no feedback address is hardcoded', () {
      expect(AppConfig.feedbackEmail, isEmpty);
    });
  });

  group('rendering with nothing configured', () {
    testWidgets('booking follows its feature switch', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const ContactScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n = l10nOf(tester);

      expect(find.text(l10n.contactBookAction),
          Features.counselling ? findsOneWidget : findsNothing);

      expect(
        find.text(Features.counselling
            ? l10n.contactNotConfigured
            : l10n.contactNotConfiguredNoBooking),
        findsOneWidget,
      );
    });

    testWidgets('the urgent path is reachable by scrolling',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const ContactScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n = l10nOf(tester);

      await tester.scrollUntilVisible(
        find.text(l10n.contactUrgentAction),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l10n.contactUrgentAction), findsOneWidget);
      expect(find.text(l10n.contactUrgentSection), findsOneWidget);
    });

    testWidgets('it states that nobody reads this screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const ContactScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n = l10nOf(tester);

      await tester.scrollUntilVisible(
        find.text(l10n.contactResponseNote),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l10n.contactResponseNote), findsOneWidget);
    });

    testWidgets('an unset feedback address says so instead of showing a button',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const ContactScreen()));
      await tester.pumpAndSettle();
      final AppL10n l10n = l10nOf(tester);

      expect(find.text(l10n.contactFeedbackNotSet), findsOneWidget);
      expect(find.text(l10n.contactFeedbackAction), findsNothing);
    });
  });

  group('layout', () {
    for (final (String name, Locale locale) in <(String, Locale)>[
      ('English', Locale('en')),
      ('Arabic', Locale('ar')),
    ]) {
      testWidgets('$name renders at 320 px without overflow',
          (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320 * 3, 800 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(wrap(const ContactScreen(), locale: locale));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('every tap target reaches 44 dp', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const ContactScreen()));
      await tester.pumpAndSettle();

      for (final Element e in find.byType(ButtonStyleButton).evaluate()) {
        final Size size = e.size!;
        expect(size.height, greaterThanOrEqualTo(44.0),
            reason: 'a button is ${size.height} dp tall');
      }
    });
  });
}
