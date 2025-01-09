import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao_sdk;

class FirebaseAuthService extends ChangeNotifier {
  final firebase_auth.FirebaseAuth _firebaseAuth =
      firebase_auth.FirebaseAuth.instance;

  //애플로그인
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

    // 로그인 성공 시 사용자 반환
    final user = userCredential.user;
    if (user != null) {
      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${user.uid}");  

      // UID 존재 여부 확인 및 등록
      final snapshot = await userRef.get();
      if (!snapshot.exists) {
        await userRef.set({
          "uid": user.uid,
          "email": user.email,
          "displayName": user.displayName ?? "Anonymous",
          "photoURL": user.photoURL ?? "",
        });
      }
      return user;
    } else {
      // 사용자 정보가 null인 경우 null 반환
      print("Apple Sign-In returned null user.");
      return null;
    }
  } catch (e) {
    print('Apple Sign-In Error: $e');
    return null; // 오류 발생 시 null 반환
  }
}

  /// 카카오 로그인 및 Firebase 익명 로그인
  Future<void> signInWithKakaoAndFirebase() async {
  try {
    // 카카오 로그인
    kakao_sdk.User? kakaoUser = await _signInWithKakao();
    if (kakaoUser != null) {
      print('카카오 로그인 성공: ${kakaoUser.id}');

      // Firebase 익명 로그인
      firebase_auth.UserCredential userCredential =
          await _firebaseAuth.signInAnonymously();
      final user = userCredential.user;
      print('Firebase 익명 로그인 성공: ${user?.uid}');

      if (user != null) {
        final database = FirebaseDatabase.instance;
        final userRef = database.ref("users/${user.uid}");

        // UID 존재 여부 확인 및 등록
        final snapshot = await userRef.get();
        if (!snapshot.exists) {
          await userRef.set({
            "uid": user.uid,
            "email": null, // 카카오는 이메일을 제공하지 않을 수 있음
            "displayName": kakaoUser.properties?['nickname'] ?? "Anonymous",
            "photoURL": kakaoUser.properties?['profile_image'] ?? "",
            "kakaoId": kakaoUser.id.toString(), // 카카오 고유 ID 저장
          });
          print("Firebase Realtime Database에 사용자 정보 추가 완료");
        } else {
          print("Firebase Realtime Database에 이미 사용자 정보가 존재합니다");
        }

        // Firebase 사용자 정보 업데이트 (카카오 이름 추가)
        await user.updateDisplayName(
          kakaoUser.properties?['nickname'] ?? 'Kakao User',
        );
        print('Firebase 사용자 이름 업데이트 성공');
      }
    } else {
      print('카카오 로그인 실패');
    }
  } catch (e) {
    print('로그인 실패: $e');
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