import 'package:Thurry/features/auth/views/check_role_view.dart';
import 'package:Thurry/features/auth/views/customer_register_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart'
    as kakao_sdk;

class FirebaseAuthService extends ChangeNotifier {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  // 애플 로그인
  Future<User?> signInWithApple() async {
    try {
      final appleProvider = AppleAuthProvider();
      UserCredential userCredential;

      if (kIsWeb) {
        userCredential = await _firebaseAuth.signInWithPopup(appleProvider);
      } else {
        userCredential = await _firebaseAuth.signInWithProvider(appleProvider);
      }

      return userCredential.user;
    } catch (e) {
      print('Apple Sign-In Error: $e');
      return null;
    }
  }

  // 카카오 로그인 및 Firebase 인증
  Future<bool> signInWithKakaoAndFirebase() async {
    try {
      kakao_sdk.OAuthToken? token;

      if (await kakao_sdk.isKakaoTalkInstalled()) {
        try {
          token = await kakao_sdk.UserApi.instance.loginWithKakaoTalk();
        } catch (error) {
          print('카카오톡 로그인 실패: $error');
          // 카카오톡 로그인 실패 시 카카오계정으로 로그인 시도
          token = await kakao_sdk.UserApi.instance.loginWithKakaoAccount();
        }
      } else {
        token = await kakao_sdk.UserApi.instance.loginWithKakaoAccount();
      }
      // Firebase 인증 처리
      var provider = OAuthProvider("oidc.kakao");
      var credential = provider.credential(
        idToken: token.idToken,
        accessToken: token.accessToken,
      );

      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      if (userCredential.user != null) {
        // Firebase 사용자 이메일 설정
        kakao_sdk.User kakaoUser = await kakao_sdk.UserApi.instance.me();
        await userCredential.user?.updateProfile(
            displayName: kakaoUser.kakaoAccount?.profile?.nickname ?? "user");

        await userCredential.user?.reload();

        print('카카오 로그인 성공');
        return true;
      }

      return false;
    } catch (e) {
      print('카카오 로그인 또는 Firebase 인증 실패: $e');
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

  // 사용자 정보 업데이트 메서드 추가
  Future<void> updateUserProfile(String displayName) async {
    try {
      User? user = _firebaseAuth.currentUser;
      if (user != null) {
        await user.updateDisplayName(displayName);
      }
    } catch (e) {
      print('사용자 정보 업데이트 실패: $e');
      throw e;
    }
  }

  // 현재 로그인된 사용자의 UID 가져오기
  String? getCurrentUserUid() {
    return _firebaseAuth.currentUser?.uid;
  }

  // 현재 로그인된 사용자 객체 가져오기
  User? getCurrentUser() {
    return _firebaseAuth.currentUser;
  }
}
