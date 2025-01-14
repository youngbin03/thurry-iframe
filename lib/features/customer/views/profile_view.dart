import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      appBar: AppBar(
        title: Text('프로필', style: theme.typo.headline1),
        backgroundColor: theme.color.surface,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 50,
              backgroundColor: theme.color.primary,
              child: Icon(
                Icons.person,
                size: 50,
                color: theme.color.surface,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '사용자 이름',
              style: theme.typo.headline2,
            ),
            const SizedBox(height: 10),
            Text(
              'user@email.com',
              style: theme.typo.body1.copyWith(
                color: theme.color.subtext,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
