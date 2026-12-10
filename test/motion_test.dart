import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/theme/motion.dart';

void main() {
  Future<T> readUnder<T>(
    WidgetTester tester,
    bool disableAnimations,
    T Function(BuildContext) read,
  ) async {
    late T value;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Builder(
          builder: (BuildContext context) {
            value = read(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return value;
  }

  group('AppMotion.reduced', () {
    testWidgets('false when the system allows animation',
        (WidgetTester tester) async {
      expect(await readUnder(tester, false, AppMotion.reduced), isFalse);
    });

    testWidgets('true when the system asks for less motion',
        (WidgetTester tester) async {
      expect(await readUnder(tester, true, AppMotion.reduced), isTrue);
    });

    testWidgets('defaults to false with no MediaQuery at all',
        (WidgetTester tester) async {
      late bool value;
      await tester.pumpWidget(Builder(
        builder: (BuildContext context) {
          value = AppMotion.reduced(context);
          return const SizedBox.shrink();
        },
      ));
      expect(value, isFalse);
    });
  });

  group('AppMotion.of', () {
    testWidgets('passes the duration through when motion is allowed',
        (WidgetTester tester) async {
      final Duration d = await readUnder(
        tester,
        false,
        (BuildContext c) => AppMotion.of(c, AppMotion.standard),
      );
      expect(d, AppMotion.standard);
      expect(d.inMilliseconds, greaterThan(0));
    });

    testWidgets('collapses every token to zero when motion is reduced',
        (WidgetTester tester) async {
      for (final Duration token in <Duration>[
        AppMotion.quick,
        AppMotion.standard,
        AppMotion.slow,
      ]) {
        final Duration d = await readUnder(
          tester,
          true,
          (BuildContext c) => AppMotion.of(c, token),
        );
        expect(d, Duration.zero,
            reason: '${token.inMilliseconds}ms should collapse');
      }
    });
  });

  group('AppMotion.curve', () {
    testWidgets('keeps the requested curve normally',
        (WidgetTester tester) async {
      final Curve c = await readUnder(
        tester,
        false,
        (BuildContext ctx) => AppMotion.curve(ctx, Curves.easeOutBack),
      );
      expect(c, Curves.easeOutBack);
    });

    testWidgets('flattens to linear when motion is reduced',
        (WidgetTester tester) async {
      final Curve c = await readUnder(
        tester,
        true,
        (BuildContext ctx) => AppMotion.curve(ctx, Curves.easeOutBack),
      );
      expect(c, Curves.linear);
    });
  });

  group('tokens are ordered and distinct', () {
    test('quick < standard < slow', () {
      expect(AppMotion.quick, lessThan(AppMotion.standard));
      expect(AppMotion.standard, lessThan(AppMotion.slow));
    });

    test('every token stays within a responsive range', () {
      for (final Duration d in <Duration>[
        AppMotion.quick,
        AppMotion.standard,
        AppMotion.slow,
      ]) {
        expect(d.inMilliseconds, inInclusiveRange(100, 450));
      }
    });
  });
}
