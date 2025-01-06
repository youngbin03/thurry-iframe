import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rethurry/core/services/firebase_auth_service.dart';
import 'check_role_view.dart';

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<FirebaseAuthService>(context);

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: 430,
            height: 932,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(color: Colors.white),
            child: Stack(
              children: [
                // 카카오 로그인 버튼
                Positioned(
                  left: 20,
                  top: 650,
                  child: GestureDetector(
                    onTap: () async {
                      try {
                        await authService.signInWithKakaoAndFirebase();

                        // 로그인 성공 시 페이지 전환
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const Useridentity()),
                        );
                      } catch (e) {
                        // 실패 시 스낵바는 FirebaseAuthService에서 처리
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

                // 애플 로그인 버튼
                Positioned(
                  left: 20,
                  top: 720,
                  child: GestureDetector(
                    onTap: () async {
                      try {
                        await authService.signInWithApple(context);

                        // 로그인 성공 시 페이지 전환
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const Useridentity()),
                        );
                      } catch (e) {
                        // 실패 시 스낵바는 FirebaseAuthService에서 처리
                      }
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

                // 로고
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
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),

                // 개인정보 처리방침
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
      ),
    );
  }
}
