import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rethurry/main.dart';
import 'package:rethurry/screens/useridentity.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

Future<void> signInWithApple(BuildContext context) async {
  try {
    final appleProvider = AppleAuthProvider();
    UserCredential userCredential;

    if (kIsWeb) {
      userCredential = await FirebaseAuth.instance.signInWithPopup(appleProvider);
    } else {
      userCredential = await FirebaseAuth.instance.signInWithProvider(appleProvider);
    }

    // 로그인 성공 시 페이지 전환
    if (userCredential.user != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const Useridentity(), // 이동할 페이지
        ),
      );
    }
  } catch (e) {
    // 로그인 실패 시 에러 메시지 출력
    print('Apple Sign-In Error: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Apple 로그인에 실패했습니다. 다시 시도해주세요.')),
    );
  }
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
                  onTap: () async {
                    // 카카오 로그인 실행
                    bool loginSuccess =
                        await context.read<UserController>().kakaoLogin();

                    // 로그인 성공 시 페이지 전환
                    if (loginSuccess) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const Useridentity(),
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
                        image: AssetImage('asset/images/Kakaologin.png'),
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
                    signInWithApple(context); // context 전달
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
                top: 880,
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

              Positioned(
                left: 148,
                top: 866,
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
