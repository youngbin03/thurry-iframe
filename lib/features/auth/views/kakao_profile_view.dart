import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rethurry/features/auth/viewmodels/user_controller.dart';

class KakaoProfileView extends StatelessWidget {
  const KakaoProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final userController = context.watch<UserController>();

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _profile(userController),
            _nickname(userController),
            _loginButton(context, userController),
          ],
        ),
      ),
    );
  }

  Widget _profile(UserController controller) {
    final thumbnail = controller.user?.properties?["thumbnail_image"];
    return CircleAvatar(
      radius: 50,
      backgroundImage: thumbnail != null ? NetworkImage(thumbnail) : null,
      backgroundColor: Colors.grey,
    );
  }

  Widget _nickname(UserController controller) {
    final nickname = controller.user?.properties?["nickname"];
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(nickname ?? "로그인이 필요합니다"),
    );
  }

  Widget _loginButton(BuildContext context, UserController controller) {
    return ElevatedButton(
      onPressed: () {
        if (controller.isLoggedin) {
          controller.kakaoLogout();
        } else {
          controller.kakaoLogin();
        }
      },
      child: Text(controller.isLoggedin ? "로그아웃" : "카카오 로그인"),
    );
  }
}
