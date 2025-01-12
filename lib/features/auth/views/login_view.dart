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
      backgroundColor: Colors.white,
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

              SizedBox(height: screenHeight * 0.1),

              // 카카오 로그인 버튼
              GestureDetector(
                onTap: () async {
                  final success = await authService.signInWithKakaoAndFirebase();
                  if (success) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const Useridentity()),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('카카오 로그인에 실패했습니다. 다시 시도해주세요.')),
                    );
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
                  final user = await authService.signInWithApple();
                  if (user != null) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const Useridentity()),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('애플 로그인에 실패했습니다. 다시 시도해주세요.')),
                    );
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
