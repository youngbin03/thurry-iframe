import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';

class StoreManagementView extends StatelessWidget {
  const StoreManagementView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('매장 정보', style: theme.typo.headline2),
              const SizedBox(height: 16),
              // 여기에 매장 정보 관련 위젯들 추가
            ],
          ),
        ),
      ),
    );
  }
}
