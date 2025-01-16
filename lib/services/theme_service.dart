import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/foundation/app_theme.dart';
import '../theme/light_theme.dart';
import '../theme/dark_theme.dart';

class ThemeService with ChangeNotifier {
  ThemeService({
    AppTheme? theme,
  }) : theme = theme ?? LightTheme();

  /// 현재 테마
  AppTheme theme;

  /// 테마 변경
  void switchTheme({required bool isDarkMode}) {
    theme = isDarkMode ? DarkTheme() : LightTheme();
    notifyListeners();
  }

  /// Material ThemeData 커스텀
  ThemeData get themeData {
    final isDarkMode = theme is DarkTheme;
    return ThemeData(
      /// Primary Color 설정
      primaryColor: theme.color.surface,
      colorScheme: isDarkMode
          ? ColorScheme.dark(
              primary: theme.color.primary,
              surface: theme.color.surface,
              background: theme.color.background,
            )
          : ColorScheme.light(
              primary: theme.color.primary,
              surface: theme.color.surface,
              background: theme.color.background,
            ),

      /// Scaffold
      scaffoldBackgroundColor: theme.color.surface,

      /// AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: theme.color.surface,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(
          color: theme.color.subtext,
        ),
        titleTextStyle: theme.typo.headline2.copyWith(
          color: theme.color.text,
        ),
      ),

      /// Input Decoration
      inputDecorationTheme: InputDecorationTheme(
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: theme.color.primary),
        ),
        focusColor: theme.color.primary,
      ),
    );
  }
}

extension ThemeServiceExt on BuildContext {
  ThemeService get themeService => watch<ThemeService>();
  AppTheme get theme => themeService.theme;
  AppColor get color => theme.color;
  AppDeco get deco => theme.deco;
  AppTypo get typo => theme.typo;
}
