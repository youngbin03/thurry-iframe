import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rethurry/main.dart';
import 'package:rethurry/screens/useridentity.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 430,
          height: 932,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(color: Colors.white),
          child: Stack(
            children: [
              // 카카오 로그인 버튼 위치
              Positioned(
                left: 20,
                top: 650,
                child: GestureDetector(
                  /*onTap: () {
                    context.read<UserController>().kakaoLogin();
                  },*/
                  onTap: () async {
                    // 카카오 로그인 실행
                    bool loginSuccess =
                        await context.read<UserController>().kakaoLogin();

                    // 로그인 성공 시 페이지 전환
                    if (loginSuccess) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const Useridentity(), // 로그인 성공 후 이동할 페이지
                        ),
                      );
                    }
                  },
                  child: Container(
                    width: 390,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      image: const DecorationImage(
                        image: AssetImage(
                            'asset/images/Kakaologin.png'), // 카카오 버튼 이미지 경로
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),

              // 애플 로그인 버튼 위치
              Positioned(
                left: 20,
                top: 720,
                child: GestureDetector(
                  onTap: () {
                    // 애플 버튼을 눌렀을 때 실행할 동작
                  },
                  child: Container(
                    width: 390,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      image: const DecorationImage(
                        image: AssetImage('asset/images/Applelogin.png'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),

              // 로고 위치
              Positioned(
                left: 61,
                top: 150,
                child: Container(
                  width: 308,
                  height: 324,
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('asset/images/Thurry_Logo.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),

              const Positioned(
                left: 110,
                top: 420,
                child: Text(
                  '베이커리 마감할인앱',
                  style: TextStyle(
                      color: Colors.black,
                      fontSize: 26,
                      fontFamily: 'Pretendard',
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.none),
                ),
              ),

              // 개인정보 처리방침 위치
              const Positioned(
                left: 168,
                top: 880, // 원래 865이었으나, 약간 아래로 조정했습니다.
                child: Text(
                  '개인정보처리방침',
                  style: TextStyle(
                    color: Color(0xFF666666),
                    fontSize: 16,
                    fontFamily: 'Pretendard',
                    fontWeight: FontWeight.w400,
                    decoration: TextDecoration.none,
                    height: 0.09,
                  ),
                ),
              ),

              // 개인정보 아이콘 위치
              Positioned(
                left: 148,
                top: 866, // 원래 868이었으나, 약간 아래로 조정했습니다.
                child: Container(
                  width: 19,
                  height: 19,
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('asset/images/Info.png'),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
