import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/config/features.dart';
import 'package:mindcare/core/theme/app_theme.dart';
import 'package:mindcare/data/local/app_database.dart';
import 'package:mindcare/data/local/auth_repository_local.dart';
import 'package:mindcare/data/providers.dart';
import 'package:mindcare/domain/entities/app_user.dart';
import 'package:mindcare/features/auth/sign_up_screen.dart';
import 'package:mindcare/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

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

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    db = AppDatabase.instance;
    await db.openInMemory();
    await db.clearAll();
  });

  tearDown(() async => db.close());

  Future<Widget> wrap(Widget child) async => ProviderScope(
        overrides: <Override>[
          sharedPrefsProvider
              .overrideWithValue(await SharedPreferences.getInstance()),
          databaseProvider.overrideWithValue(db),
          authRepositoryProvider.overrideWithValue(AuthRepositoryLocal(db)),
        ],
        child: MaterialApp(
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

  Future<void> fillForm(
    WidgetTester tester, {
    String name = 'Sara Al Harthy',
    String email = 'sara@student.local',
    String password = 'password123',
    String? confirm,
  }) async {
    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), name);
    await tester.enterText(fields.at(1), email);
    await tester.enterText(fields.at(2), password);
    await tester.enterText(fields.at(3), confirm ?? password);
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
  }

  Future<List<Map<String, Object?>>> users(
    WidgetTester tester, {
    String? email,
  }) async {
    List<Map<String, Object?>> rows = <Map<String, Object?>>[];
    await tester.runAsync(() async {
      final Database raw = await db.database;
      rows = await raw.query(
        'users',
        where: email == null ? null : 'email = ?',
        whereArgs: email == null ? null : <Object?>[email],
      );
    });
    return rows;
  }

  testWidgets('the form creates an account that exists afterwards',
      (WidgetTester tester) async {
    await tester.pumpWidget(await wrap(const SignUpScreen()));
    await tester.pumpAndSettle();

    await fillForm(tester);
    await submit(tester);

    final List<Map<String, Object?>> rows =
        await users(tester, email: 'sara@student.local');
    expect(rows, hasLength(1), reason: 'the form did not reach the database');
    expect(rows.single['name'], 'Sara Al Harthy');
    expect(rows.single['role'], 'student');
  });

  testWidgets('the password is hashed on the way in',
      (WidgetTester tester) async {
    await tester.pumpWidget(await wrap(const SignUpScreen()));
    await tester.pumpAndSettle();

    await fillForm(tester, email: 'hash@student.local');
    await submit(tester);

    final List<Map<String, Object?>> rows =
        await users(tester, email: 'hash@student.local');
    expect(rows.single['password_hash'], isNot(contains('password123')));
  });

  testWidgets('the new account is signed in, not just stored',
      (WidgetTester tester) async {
    await tester.pumpWidget(await wrap(const SignUpScreen()));
    await tester.pumpAndSettle();

    await fillForm(tester, email: 'session@student.local');
    await submit(tester);

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(SignUpScreen)),
    );
    final AppUser? user = container.read(currentUserProvider);
    expect(user?.email, 'session@student.local');
  });

  testWidgets('mismatched passwords stop before the database',
      (WidgetTester tester) async {
    await tester.pumpWidget(await wrap(const SignUpScreen()));
    await tester.pumpAndSettle();

    await fillForm(tester,
        email: 'mismatch@student.local', confirm: 'something-else');
    await submit(tester);

    expect(await users(tester), isEmpty);
  });

  testWidgets('a duplicate email is refused and says so',
      (WidgetTester tester) async {
    await tester.pumpWidget(await wrap(const SignUpScreen()));
    await tester.pumpAndSettle();
    await fillForm(tester, email: 'taken@student.local');
    await submit(tester);

    await tester.pumpWidget(await wrap(const SignUpScreen()));
    await tester.pumpAndSettle();
    await fillForm(tester, name: 'Someone Else', email: 'taken@student.local');
    await submit(tester);

    final AppL10n l10n =
        AppL10n.of(tester.element(find.byType(SignUpScreen)));
    expect(find.text(l10n.authErrorEmailTaken), findsOneWidget);

    expect(await users(tester, email: 'taken@student.local'), hasLength(1));
  });

  testWidgets('no role is offered while counselling is off',
      (WidgetTester tester) async {
    await tester.pumpWidget(await wrap(const SignUpScreen()));
    await tester.pumpAndSettle();

    final AppL10n l10n =
        AppL10n.of(tester.element(find.byType(SignUpScreen)));
    expect(
      find.text(l10n.authRoleCounsellor),
      Features.counselling ? findsOneWidget : findsNothing,
    );
  });
}
