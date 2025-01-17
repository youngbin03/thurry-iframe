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

  // 카카오 로그인 및 Firebase 익명 로그인
  Future<bool> signInWithKakaoAndFirebase() async {
    try {
      kakao_sdk.User? kakaoUser = await _signInWithKakao();
      if (kakaoUser != null) {
        UserCredential userCredential = await _firebaseAuth.signInAnonymously();
        return userCredential.user != null;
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