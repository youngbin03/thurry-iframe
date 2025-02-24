import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:Thurry/services/theme_service.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      backgroundColor: theme.color.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/ThurryLogo2.png',
              height: 120,
            ),
            const SizedBox(height: 32),
            CircularProgressIndicator(
              color: theme.color.primary,
            ),
            const SizedBox(height: 24),
            Text(
              '매장 정보를 등록하고 있어요',
              style: theme.typo.headline3.copyWith(
                color: theme.color.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
