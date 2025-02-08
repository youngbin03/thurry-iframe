import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart'
    as kakao_sdk;

class KakaoFirebaseAuth {
  final firebase_auth.FirebaseAuth _firebaseAuth =
      firebase_auth.FirebaseAuth.instance;

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (!_initialized) {
      kakao_sdk.KakaoSdk.init(
        nativeAppKey: '55222ace9e1d39f1e42c974e33c9d7c3',
        javaScriptAppKey: '3603235ce533a9b3b7a8192bf07c5908',
      );
      _initialized = true;
    }
  }

  /// 카카오 로그인 및 Firebase 익명 로그인
  Future<void> signInWithKakaoAndFirebase() async {
    try {
      // 초기화 확인
      if (!_initialized) {
        await initialize();
      }

      // 카카오 로그인
      kakao_sdk.User? kakaoUser = await _signInWithKakao();
      if (kakaoUser != null) {
        print('카카오 로그인 성공: ${kakaoUser.id}');

        // Firebase 익명 로그인
        firebase_auth.UserCredential userCredential =
            await _firebaseAuth.signInAnonymously();
        print('Firebase 익명 로그인 성공: ${userCredential.user?.uid}');

        // Firebase 사용자 정보 업데이트
        await userCredential.user?.updateDisplayName(
          kakaoUser.properties?['nickname'] ?? 'Kakao User',
        );
        print('Firebase 사용자 이름 업데이트 성공');
      }
    } catch (e) {
      print('로그인 실패: $e');
      rethrow; // 에러를 상위로 전파
    }
  }

  /// 카카오 로그아웃
  Future<void> kakaoLogout() async {
    final kakao_sdk.UserApi api = kakao_sdk.UserApi.instance;
    try {
      await api.logout();
      print('카카오 로그아웃 성공');
    } catch (error) {
      print('카카오 로그아웃 실패 $error');
    }
  }

  /// 내부 메서드: 카카오 로그인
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
