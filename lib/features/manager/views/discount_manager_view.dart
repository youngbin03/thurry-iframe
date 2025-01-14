import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';

class DiscountManagementView extends StatelessWidget {
  const DiscountManagementView({Key? key}) : super(key: key);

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
              Text('할인 메뉴 목록', style: theme.typo.headline2),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: 0, // 할인 메뉴 개수로 변경 필요
                  itemBuilder: (context, index) {
                    return const Card(
                        // 할인 메뉴 카드 구현 필요
                        );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // 할인 메뉴 추가 기능 구현 필요
        },
        backgroundColor: theme.color.primary,
        child: const Icon(Icons.add),
      ),
    );
  }
}
