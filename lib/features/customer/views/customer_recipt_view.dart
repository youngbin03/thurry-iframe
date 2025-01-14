import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';

class CustomerReciptView extends StatelessWidget {
  const CustomerReciptView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      appBar: AppBar(
        title: Text('예약 내역', style: theme.typo.headline1),
        backgroundColor: theme.color.surface,
      ),
      body: Center(
        child: Text(
          '예약 내역이 표시될 화면입니다',
          style: theme.typo.body1,
        ),
      ),
    );
  }
}
