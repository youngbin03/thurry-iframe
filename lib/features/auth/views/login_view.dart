import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'check_role_view.dart';

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<FirebaseAuthService>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white, // 배경색을 흰색으로 설정

      body: SafeArea(
        child: Container(
          width: screenWidth,
          padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 로고
              Container(
                width: screenWidth * 0.6,
                height: screenWidth * 0.6,
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('asset/images/ThurryLogo.png'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              SizedBox(height: screenHeight * 0.03),

              // 앱 이름
              // const Text(
              //   '마감할인서비스 떠리',
              //   style: TextStyle(
              //     color: Colors.black,
              //     fontSize: 22,
              //     fontFamily: 'Pretendard',
              //     fontWeight: FontWeight.w700,
              //     decoration: TextDecoration.none,
              //   ),
              // ),
              SizedBox(height: screenHeight * 0.1),

              // 카카오 로그인 버튼
              GestureDetector(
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
                  width: screenWidth * 0.9,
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
              SizedBox(height: screenHeight * 0.02),

              // 애플 로그인 버튼
              GestureDetector(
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
                  width: screenWidth * 0.9,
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
              SizedBox(height: screenHeight * 0.05),

              // 개인정보 처리방침
              const Text(
                '개인정보처리방침',
                style: TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 14,
                  fontFamily: 'Pretendard',
                  fontWeight: FontWeight.w400,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
