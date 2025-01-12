import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao_sdk;

class FirebaseAuthService extends ChangeNotifier {
  final firebase_auth.FirebaseAuth _firebaseAuth =
      firebase_auth.FirebaseAuth.instance;

  // 애플 로그인
  Future<User?> signInWithApple() async {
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

      final user = userCredential.user;
      if (user != null) {
        return user;
      } else {
        print("Apple Sign-In returned null user.");
        return null;
      }
    } catch (e) {
      print('Apple Sign-In Error: $e');
      return null;
    }
  }

  // 카카오 로그인 및 Firebase 익명 로그인
  Future<bool> signInWithKakaoAndFirebase() async {
    try {
      kakao_sdk.User? kakaoUser = await _signInWithKakao();
      if (kakaoUser != null) {
        print('카카오 로그인 성공: ${kakaoUser.id}');

        // Firebase 익명 로그인
        firebase_auth.UserCredential userCredential =
            await _firebaseAuth.signInAnonymously();
        final user = userCredential.user;
        print('Firebase 익명 로그인 성공: ${user?.uid}');

        if (user != null) {
          // Firebase 사용자 정보 업데이트 (카카오 이름 추가)
          await user.updateDisplayName(
            kakaoUser.properties?['nickname'] ?? 'Kakao User',
          );
        }
        return true;
      }
      return false;
    } catch (e) {
      print('로그인 실패: $e');
      return false;
    }
  }

  // 카카오 로그아웃
  Future<void> kakaoLogout() async {
    final kakao_sdk.UserApi api = kakao_sdk.UserApi.instance;
    try {
      await api.logout();
      print('카카오 로그아웃 성공');
    } catch (error) {
      print('카카오 로그아웃 실패 $error');
    }
  }

  // 내부 메서드: 카카오 로그인
  Future<kakao_sdk.User?> _signInWithKakao() async {
    final kakao_sdk.UserApi api = kakao_sdk.UserApi.instance;
    if (await kakao_sdk.isKakaoTalkInstalled()) {
      try {
        await api.loginWithKakaoTalk();
        return await api.me();
      } catch (error) {
        print('카카오톡으로 로그인 실패 $error');
        if (error is PlatformException && error.code == 'CANCELED') {
          return null;
        }
        try {
          await api.loginWithKakaoAccount();
          return await api.me();
        } catch (error) {
          print('카카오계정으로 로그인 실패 $error');
          return null;
        }
      }
    } else {
      try {
        await api.loginWithKakaoAccount();
        return await api.me();
      } catch (error) {
        print('카카오계정으로 로그인 실패 $error');
        return null;
      }
    }
  }
}
