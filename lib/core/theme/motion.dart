import 'package:flutter/material.dart';

class AppMotion {
  const AppMotion._();

  static const Duration instant = Duration.zero;

  static const Duration quick = Duration(milliseconds: 160);

  static const Duration standard = Duration(milliseconds: 240);

  static const Duration slow = Duration(milliseconds: 400);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? instant : duration;

  static Curve curve(BuildContext context, [Curve curve = Curves.easeOut]) =>
      reduced(context) ? Curves.linear : curve;
}
