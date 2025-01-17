import 'package:flutter/material.dart';

import 'foundation/app_theme.dart';
import 'res/palette.dart';
import 'res/typo.dart';

class DarkTheme implements AppTheme {
  @override
  Brightness brightness = Brightness.dark;

  @override
  AppColor color = AppColor(
    surface: const Color(0xFF1E1E1E), // 더 밝은 검정 계열
    background: const Color(0xFF2A2A2A), // 다크 모드에 적합한 밝은 배경
    text: Palette.white,
    subtext: Palette.lightGrey1,
    toastContainer: Palette.white.withAlpha(217),
    onToastContainer: Palette.black,
    hint: const Color(0xFF888888), // 밝은 힌트 색상
    hintContainer: const Color(0xFF3A3A3A),
    onHintContainer: Palette.grey1,
    inactive: const Color(0xFF2A2A2A),
    inactiveContainer: const Color(0xFF3A3A3A),
    onInactiveContainer: Palette.white,
    primary: Palette.orange, // 메인 컬러 유지
    onPrimary: Palette.black,
    secondary: Palette.subOrange,
    onSecondary: Palette.black,
    tertiary: Palette.red,
    onTertiary: Palette.white,
  );

  @override
  late AppTypo typo = AppTypo(
    typo: const Pretendard(),
    fontColor: color.text,
  );

  @override
  AppDeco deco = AppDeco(
    shadow: [
      BoxShadow(
        color: Palette.black.withOpacity(0.3), // 다크 모드에 적합한 그림자
        blurRadius: 25,
      ),
    ],
  );
}
