// import 'package:flutter/services.dart';
// import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
// import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart'
//     as kakao_sdk;

// class KakaoFirebaseAuth {
//   final firebase_auth.FirebaseAuth _firebaseAuth =
//       firebase_auth.FirebaseAuth.instance;

//   Future<void> signInWithKakaoAndFirebase() async {
//     try {
//       // 1. 카카오 로그인
//       KakaoLoginApi kakaoApi = KakaoLoginApi();
//       kakao_sdk.User? kakaoUser = await kakaoApi.signWithKakao();

//       if (kakaoUser != null) {
//         print('카카오 로그인 성공: ${kakaoUser.id}');

//         // 2. Firebase 익명 로그인
//         firebase_auth.UserCredential userCredential =
//             await _firebaseAuth.signInAnonymously();
//         print('Firebase 익명 로그인 성공: ${userCredential.user?.uid}');

//         // 3. Firebase 사용자 정보 업데이트 (카카오 이름 추가)
//         await userCredential.user?.updateDisplayName(
//           kakaoUser.properties?['nickname'] ?? 'Kakao User',
//         );
//         print('Firebase 사용자 이름 업데이트 성공');
//       } else {
//         print('카카오 로그인 실패');
//       }
//     } catch (e) {
//       print('로그인 실패: $e');
//     }
//   }
// }

// class KakaoLoginApi {
//   Future<kakao_sdk.User?> signWithKakao() async {
//     final kakao_sdk.UserApi api = kakao_sdk.UserApi.instance;
//     if (await kakao_sdk.isKakaoTalkInstalled()) {
//       try {
//         await api.loginWithKakaoTalk();
//         return await api.me();
//       } catch (error) {
//         print('카카오톡으로 로그인 실패 $error');
//         if (error is PlatformException && error.code == 'CANCELED') {
//           return null;
//         }
//         try {
//           await api.loginWithKakaoAccount();
//           return await api.me();
//         } catch (error) {
//           print('카카오계정으로 로그인 실패 $error');
//           return null;
//         }
//       }
//     } else {
//       try {
//         await api.loginWithKakaoAccount();
//         return await api.me();
//       } catch (error) {
//         print('카카오계정으로 로그인 실패 $error');
//         return null;
//       }
//     }
//   }

//   Future<void> kakaologout() async {
//     final kakao_sdk.UserApi api = kakao_sdk.UserApi.instance;
//     try {
//       await api.logout();
//       print('카카오 로그아웃 성공');
//     } catch (error) {
//       print('카카오 로그아웃 실패 $error');
//     }
//   }
// }
