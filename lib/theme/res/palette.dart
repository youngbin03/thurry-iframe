import 'package:flutter/material.dart';

abstract class Palette {
  /// Chromatic color (유채색)
  static Color orange1 = const Color(0xFFFEEEE3);
  static Color orange2 = const Color(0xFFFFD4B9);
  static Color subOrange = const Color(0xFFFFA56D);
  static Color orange = Color.fromARGB(255, 246, 117, 36);

  /// Accent colors
  static Color red = const Color(0xFFF25555);
  static Color yellow = const Color(0xFFFFD833);

  /// Greyscale
  static Color white = const Color(0xFFFFFFFF);
  static Color white2 = const Color(0xFFF2F2F7);
  static Color bluegrey = const Color(0xFF202632);
  static Color lightGrey1 = const Color(0xFFF5F5F5);
  static Color lightGrey2 = const Color(0xFFDBDCDC);
  static Color grey1 = const Color(0xFFB5B7BA);
  static Color grey2 = const Color(0xFF909398);
  static Color darkGrey1 = const Color(0xFF5C5F66);
  static Color darkGrey2 = const Color(0xFF292C34);
  static Color black = const Color(0xFF000000);
}
