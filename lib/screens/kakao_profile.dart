import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rethurry/main.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _profile(),
          _nickName(),
          _loginButton(),
        ],
      ),
    ));
  }

  Widget _profile() => Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          width: 100,
          height: 100,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child:
                Consumer<UserController>(builder: (context, controller, child) {
              // 사용자의 프로필 사진 가져오기
              final String? src =
                  controller.user?.properties?["thumbnail_image"];
              if (src != null) {
                return Image.network(src, fit: BoxFit.cover);
              } else {
                return Container(
                  color: Colors.black,
                );
              }
            }),
          ),
        ),
      );

  Widget _nickName() => Padding(
        padding: const EdgeInsets.all(8.0), //Consumer는 Provider에서 제공하는 함수
        child: Consumer<UserController>(builder: (context, controller, child) {
          //여기서 context는 위에 widget build의 buildcontext 객체 child는 변하지 않는 값
          final String? name = controller.user?.properties?["nickname"];
          if (name != null) {
            return Text(name);
          } else {
            return const Text("로그인이 필요합니다");
          }
        }),
      );

  Widget _loginButton() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: GestureDetector(
        // 로그인 상태에 따라 로그인 또는 로그아웃 메소드 실행
        onTap: () {
          if (context.read<UserController>().isLoggedin) {
            context.read<UserController>().kakaoLogout(); // 로그아웃
          } else {
            context.read<UserController>().kakaoLogin(); // 로그인
          }
        },
        // 로그인 상태에 따라 다른 이미지를 표시
        child: context.watch<UserController>().isLoggedin
            ? const Text("로그아웃") // 로그아웃 이미지
            : Image.asset(
                "asset/images/kakao_login_medium_wide.png"), // 로그인 이미지
      ),
    );
  }
}
  /*Widget _loginButton() => Padding(
        padding: const EdgeInsets.all(8.0),
        child: GestureDetector(
            // 카카오 로그인을 위한 메소드
            onTap: context.read<UserController>().kakaoLogin,
            child: Image.asset("asset/images/kakao_login_medium_wide.png")),
      );
}*/
