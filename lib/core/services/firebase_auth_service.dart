import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart'
    as kakao_sdk;
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../widgets/signup_success_dialog.dart';
import '../../main.dart';

class FirebaseAuthService extends ChangeNotifier {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // FCM 토큰 저장/업데이트 메서드
  Future<void> updateFcmToken() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return;

      // FCM 토큰 획득
      final token = await _messaging.getToken();
      if (token == null) return;

      // users/{uid}/fcmTokens/{token} = true 형태로 저장
      await _database.ref('users/${user.uid}/fcmTokens').child(token).set(true);

      // 토큰 갱신 리스너 설정
      _messaging.onTokenRefresh.listen((newToken) async {
        await _database
            .ref('users/${user.uid}/fcmTokens')
            .child(newToken)
            .set(true);
      });
    } catch (e) {
      //print('FCM 토큰 업데이트 실패: $e');
    }
  }

  // 토큰 삭제 (로그아웃 시 호출)
  Future<void> removeFcmToken() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return;

      final token = await _messaging.getToken();
      if (token == null) return;

      // 현재 토큰만 삭제
      await _database.ref('users/${user.uid}/fcmTokens').child(token).remove();
    } catch (e) {
      //print('FCM 토큰 삭제 실패: $e');
    }
  }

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

      if (userCredential.user != null) {
        await updateFcmToken(); // FCM 토큰 등록
      }

      return userCredential.user;
    } catch (e) {
      //print('Apple Sign-In Error: $e');
      return null;
    }
  }

  // 카카오 로그인 및 Firebase 인증
  Future<bool> signInWithKakaoAndFirebase() async {
    try {
      print('🔵 카카오 로그인 시작');
      kakao_sdk.OAuthToken? token;

      if (await kakao_sdk.isKakaoTalkInstalled()) {
        try {
          print('🔵 카카오톡으로 로그인 시도');
          token = await kakao_sdk.UserApi.instance.loginWithKakaoTalk();
        } catch (error) {
          print('🔴 카카오톡 로그인 실패, 카카오 계정으로 시도: $error');
          // 카카오톡 로그인 실패 시 계정 선택 화면으로 전환
          token = await kakao_sdk.UserApi.instance.loginWithKakaoAccount(
            prompts: [kakao_sdk.Prompt.selectAccount],
          );
        }
      } else {
        print('🔵 카카오톡 미설치, 카카오 계정으로 로그인');
        // 카카오톡 미설치 시 항상 계정 선택 화면 표시
        token = await kakao_sdk.UserApi.instance.loginWithKakaoAccount(
          prompts: [kakao_sdk.Prompt.selectAccount],
        );
      }

      print('🔵 카카오 토큰 획득 성공');

      // 카카오 사용자 정보 가져오기
      final kakaoUser = await kakao_sdk.UserApi.instance.me();
      final kakaoNickname =
          kakaoUser.kakaoAccount?.profile?.nickname ?? '카카오 사용자';

      // 전화번호 형식 변환 (+82 10-1234-5678 -> 01012345678)
      String? kakaoPhoneNumber = kakaoUser.kakaoAccount?.phoneNumber;
      if (kakaoPhoneNumber != null) {
        // 모든 공백 제거
        kakaoPhoneNumber = kakaoPhoneNumber.replaceAll(' ', '');
        // +82 제거하고 0 추가
        if (kakaoPhoneNumber.startsWith('+82')) {
          kakaoPhoneNumber = '0${kakaoPhoneNumber.substring(3)}';
        }
        // 하이픈 제거
        kakaoPhoneNumber = kakaoPhoneNumber.replaceAll('-', '');
        print(
            '🔵 전화번호 변환: ${kakaoUser.kakaoAccount?.phoneNumber} -> $kakaoPhoneNumber');
      }

      print(
          '🔵 카카오 사용자 정보: $kakaoNickname (ID: ${kakaoUser.id}, Phone: $kakaoPhoneNumber)');

      // 카카오 로그인은 전화번호 검증 건너뛰기

      // Firebase 인증 처리
      var provider = OAuthProvider("oidc.kakao");
      var credential = provider.credential(
        idToken: token.idToken,
        accessToken: token.accessToken,
      );

      print('🔵 Firebase 인증 시도');
      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      // 카카오 로그인의 경우 전화번호 인증 관련 코드 실행하지 않음
      if (userCredential.user != null) {
        final user = userCredential.user!;
        print('🔵 Firebase 인증 성공: ${user.uid}');

        // 기본 사용자 정보 설정
        await user.updateDisplayName(kakaoNickname);

        final userRef = _database.ref('users/${user.uid}');
        final snapshot = await userRef.get();

        bool isNewUser = !snapshot.exists;
        if (isNewUser) {
          // 신규 사용자: 카카오 정보로 기본 데이터 생성
          await userRef.set({
            'isRegistrationComplete': true, // 카카오는 바로 완료 처리
            'loginType': 'kakao',
            'createdAt': ServerValue.timestamp,
            'displayName': kakaoNickname,
            'phoneNumber': kakaoPhoneNumber, // 전화번호 저장
            'kakaoId': kakaoUser.id.toString(),
            'kakaoNickname': kakaoNickname,
          });

          // 신규 사용자인 경우 회원가입 축하 다이얼로그 표시
          if (navigatorKey.currentContext != null) {
            await showSignupSuccessDialog(navigatorKey.currentContext!);
          }
        } else {
          // 기존 사용자: 카카오 정보 업데이트
          await userRef.update({
            'updatedAt': ServerValue.timestamp,
            'displayName': kakaoNickname,
            'phoneNumber': kakaoPhoneNumber, // 전화번호 업데이트
            'kakaoNickname': kakaoNickname,
          });
        }

        await user.reload();
        await updateFcmToken();
        print('🔵 카카오 로그인 전체 프로세스 완료');
        return true;
      }
      print('🔴 Firebase 사용자 생성 실패');
      return false;
    } catch (e) {
      print('🔴 카카오 로그인 또는 Firebase 인증 실패: $e');
      return false;
    }
  }

  // 카카오 로그아웃
  Future<void> kakaoLogout() async {
    final kakao_sdk.UserApi api = kakao_sdk.UserApi.instance;
    try {
      // 로그아웃 전 현재 사용자 데이터 백업
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        final userRef = _database.ref('users/${user.uid}');
        final snapshot = await userRef.get();
        if (snapshot.exists) {
          // 임시 저장소에 사용자 데이터 보관
          await _database.ref('userBackups/${user.uid}').set(snapshot.value);
        }
      }

      await removeFcmToken();
      await api.logout();

      notifyListeners();
    } catch (error) {
      print('로그아웃 실패: $error');
      throw Exception('로그아웃 처리 중 오류가 발생했습니다');
    }
  }

  // 로그인 시 백업된 데이터 복원
  Future<void> restoreUserData(String uid) async {
    try {
      final backupRef = _database.ref('userBackups/$uid');
      final snapshot = await backupRef.get();

      if (snapshot.exists) {
        final userRef = _database.ref('users/$uid');
        final currentSnapshot = await userRef.get();

        if (currentSnapshot.exists) {
          // 현재 데이터가 있는 경우, 등록 완료 여부 확인
          final currentData =
              Map<String, dynamic>.from(currentSnapshot.value as Map);

          // 등록이 완료된 사용자는 복원하지 않음 (데이터 보호)
          if (currentData['isRegistrationComplete'] == true) {
            print('### 디버깅: 등록 완료된 사용자 - 데이터 복원 건너뜀 (데이터 보호)');
            await backupRef.remove(); // 백업 데이터만 삭제
            return;
          }

          // 등록이 진행 중인 사용자도 복원하지 않음
          if (currentData['registrationInProgress'] == true) {
            print('### 디버깅: 등록 진행 중인 사용자 - 데이터 복원 건너뜀');
            await backupRef.remove(); // 백업 데이터만 삭제
            return;
          }

          // 중요한 필드가 이미 있는 경우도 복원하지 않음
          if ((currentData['name'] != null && currentData['name'] != '') ||
              (currentData['phoneNumber'] != null &&
                  currentData['phoneNumber'] != '') ||
              (currentData['role'] != null && currentData['role'] != '')) {
            print('### 디버깅: 중요 데이터 존재 - 데이터 복원 건너뜀');
            await backupRef.remove(); // 백업 데이터만 삭제
            return;
          }

          // 여기까지 왔다면 정말 필요한 경우에만 복원
          final backupData = Map<String, dynamic>.from(snapshot.value as Map);

          // 백업 데이터도 빈 값이면 복원하지 않음
          if ((backupData['name'] == null || backupData['name'] == '') &&
              (backupData['phoneNumber'] == null ||
                  backupData['phoneNumber'] == '')) {
            print('### 디버깅: 백업 데이터도 비어있음 - 복원 건너뜀');
            await backupRef.remove();
            return;
          }

          // 중요한 필드들은 현재 데이터를 우선시하고, 빈 값으로는 덮어쓰지 않음
          final mergedData = Map<String, dynamic>.from(currentData);

          // 백업 데이터에서 유효한 값만 병합
          if (backupData['name'] != null &&
              backupData['name'] != '' &&
              (currentData['name'] == null || currentData['name'] == '')) {
            mergedData['name'] = backupData['name'];
          }
          if (backupData['phoneNumber'] != null &&
              backupData['phoneNumber'] != '' &&
              (currentData['phoneNumber'] == null ||
                  currentData['phoneNumber'] == '')) {
            mergedData['phoneNumber'] = backupData['phoneNumber'];
          }

          // 병합된 데이터로 업데이트
          await userRef.update(mergedData);
          print('### 디버깅: 사용자 데이터 병합 복원 완료');
        } else {
          // 현재 데이터가 없는 경우에만 백업 데이터 복원
          await userRef.set(snapshot.value);
          print('### 디버깅: 사용자 데이터 전체 복원 완료');
        }

        // 백업 데이터 삭제
        await backupRef.remove();
      }
    } catch (e) {
      print('사용자 데이터 복원 실패: $e');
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
      //print('사용자 정보 업데이트 실패: $e');
      throw e;
    }
  }

  // 현재 로그인된 사용자의 UID 가져오기
  String? getCurrentUserUid() {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      return user.uid;
    }
    // 게스트 모드로 'guest' ID 반환
    return 'guest';
  }

  // 현재 로그인된 사용자 객체 가져오기
  User? getCurrentUser() {
    return _firebaseAuth.currentUser;
  }

  Future<void> validateUserData(String uid) async {
    final userRef = _database.ref('users/$uid');
    final snapshot = await userRef.get();

    if (!snapshot.exists) {
      throw Exception('사용자 데이터를 찾을 수 없습니다');
    }

    final userData = snapshot.value as Map<dynamic, dynamic>;
    final requiredFields = [
      'role',
      'phoneNumber',
      'createdAt',
      'loginType',
    ];

    for (final field in requiredFields) {
      if (!userData.containsKey(field) || userData[field] == null) {
        throw Exception('필수 사용자 정보가 누락되었습니다: $field');
      }
    }
  }
}
