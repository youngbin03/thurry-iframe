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
      body: SafeArea(
        child: SingleChildScrollView(
          child: SizedBox(
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
            child: Stack(
              children: [
                // 카카오 로그인 버튼
                Positioned(
                  left: 20,
                  top: MediaQuery.of(context).size.height * 0.7,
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
                      width: MediaQuery.of(context).size.width * 0.9,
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
                  top: MediaQuery.of(context).size.height * 0.8,
                  child: GestureDetector(
                    onTap: () async {
                      try {
                        await authService.signInWithApple();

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
                      width: MediaQuery.of(context).size.width * 0.9,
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
                  left: MediaQuery.of(context).size.width * 0.15,
                  top: MediaQuery.of(context).size.height * 0.2,
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.7,
                    height: MediaQuery.of(context).size.width * 0.7,
                    decoration: const BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage('asset/images/Thurry_Logo.png'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),

                // 앱 이름
                Positioned(
                  left: MediaQuery.of(context).size.width * 0.25,
                  top: MediaQuery.of(context).size.height * 0.45,
                  child: const Text(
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
                Positioned(
                  left: MediaQuery.of(context).size.width * 0.4,
                  top: MediaQuery.of(context).size.height * 0.95 - 50,
                  child: const Text(
                    '개인정보처리방침',
                    style: TextStyle(
                      color: Color(0xFF666666),
                      fontSize: 16,
                      fontFamily: 'Pretendard',
                      fontWeight: FontWeight.w400,
                      decoration: TextDecoration.none,
                      height: 1.5,
                    ),
                  ),
                ),
                // Positioned(
                //   left: MediaQuery.of(context).size.width * 0.37,
                //   top: MediaQuery.of(context).size.height * 0.95 - 70,
                //   child: Container(
                //     width: 19,
                //     height: 19,
                //     decoration: const BoxDecoration(
                //       image: DecorationImage(
                //         image: AssetImage('asset/images/Info.png'),
                //         fit: BoxFit.contain,
                //       ),
                //     ),
                //   ),
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
