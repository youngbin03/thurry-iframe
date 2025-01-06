import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:rethurry/features/auth/services/kakao_login.dart'; // signInWithKakaoAndFirebase 함수가 포함된 파일 import
import 'package:firebase_database/firebase_database.dart';
import 'check_role_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

Future<void> signInWithApple(BuildContext context) async {
  try {
    final appleProvider = AppleAuthProvider();
    UserCredential userCredential;

    if (kIsWeb) {
      userCredential =
          await FirebaseAuth.instance.signInWithPopup(appleProvider);
    } else {
      userCredential =
          await FirebaseAuth.instance.signInWithProvider(appleProvider);
    }

    // 로그인 성공 시
    if (userCredential.user != null) {
      final user = userCredential.user!; // 로그인한 사용자 정보 가져오기

      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${user.uid}");

      // UID 존재 여부 확인
      final snapshot = await userRef.get();
      if (!snapshot.exists) {
        // UID가 존재하지 않을 경우 새로 등록
        await userRef.set({
          "uid": user.uid,
          "email": user.email,
          "displayName": user.displayName ?? "Anonymous",
          "photoURL": user.photoURL ?? "",
        });
        print("New user registered: ${user.uid}");
      } else {
        print("User already exists: ${user.uid}");
      }

      // 페이지 전환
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

class _LoginViewState extends State<LoginView> {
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
                    // 카카오 로그인 실행 (signInWithKakaoAndFirebase 호출)
                    KakaoFirebaseAuth kakaoFirebaseAuth = KakaoFirebaseAuth();

                    try {
                      await kakaoFirebaseAuth.signInWithKakaoAndFirebase();

                      // 로그인 성공 시 페이지 전환
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const Useridentity(),
                        ),
                      );
                    } catch (e) {
                      print('카카오 로그인 실패: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('카카오 로그인에 실패했습니다. 다시 시도해주세요.'),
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
