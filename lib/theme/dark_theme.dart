import 'package:flutter/material.dart';

import 'foundation/app_theme.dart';
import 'res/palette.dart';
import 'res/typo.dart';

class DarkTheme implements AppTheme {
  @override
  Brightness brightness = Brightness.dark;

  @override
  AppColor color = AppColor(
    surface: Palette.black,
    background: Palette.darkGrey2, // 어두운 배경 색상
    text: Palette.white,
    subtext: Palette.lightGrey1,
    toastContainer: Palette.white.withAlpha(217), // 밝은 색으로 대비
    onToastContainer: Palette.black,
    hint: Palette.grey2,
    hintContainer: Palette.darkGrey1,
    onHintContainer: Palette.grey1,
    inactive: Palette.darkGrey2,
    inactiveContainer: Palette.darkGrey1,
    onInactiveContainer: Palette.white,
    primary: Palette.orange, // 동일한 메인 컬러 유지
    onPrimary: Palette.black, // 다크 테마에서는 대비를 위해 검정 사용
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
        color: Palette.white.withAlpha(26), // 밝은 색으로 투명도 설정
        blurRadius: 35,
      ),
    ],
  );
}
