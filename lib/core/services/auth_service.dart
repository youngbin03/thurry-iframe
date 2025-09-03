import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  /// 전화번호 인증 요청
  Future<void> verifyPhoneNumber(
    String phoneNumber,
    Function(String verificationId, int? resendToken) codeSent,
    Function(String verificationId) codeAutoRetrievalTimeout,
  ) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            await _auth.currentUser?.linkWithCredential(credential);
          } catch (e) {
            print('자동 인증 연결 실패: $e');
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          throw e;
        },
        codeSent: codeSent,
        codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      print('전화번호 인증 요청 실패: $e');
      rethrow;
    }
  }

  /// 인증번호 검증
  Future<String?> verifyCode(String verificationId, String smsCode) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      try {
        await _auth.currentUser?.linkWithCredential(credential);
        return null;
      } catch (e) {
        if (e is FirebaseAuthException &&
            e.code == 'credential-already-in-use') {
          final existingCredential = e.credential;
          if (existingCredential != null) {
            final userCredential =
                await _auth.signInWithCredential(existingCredential);
            return userCredential.user?.uid;
          }
        }
        return null;
      }
    } catch (e) {
      print('인증번호 검증 실패: $e');
      return null;
    }
  }

  /// 애플 로그인 처리
  Future<UserCredential?> signInWithApple() async {
    try {
      final appleProvider = AppleAuthProvider();
      if (kIsWeb) {
        return await _auth.signInWithPopup(appleProvider);
      } else {
        return await _auth.signInWithProvider(appleProvider);
      }
    } catch (e) {
      print('🔴 [AuthService] 애플 로그인 실패: $e');
      return null;
    }
  }

  /// 애플 로그인 사용자 정보 업데이트
  Future<void> updateAppleUserInfo(User user, String? displayName) async {
    try {
      if (displayName != null) {
        await user.updateDisplayName(displayName);
      }

      final userRef = _database.ref('users/${user.uid}');
      final snapshot = await userRef.get();

      if (!snapshot.exists) {
        // 신규 사용자
        await userRef.set({
          'isRegistrationComplete': false,
          'loginType': 'apple',
          'createdAt': ServerValue.timestamp,
          'displayName': displayName ?? 'Apple User',
          'email': user.email,
        });
      } else {
        // 기존 사용자 업데이트
        await userRef.update({
          'updatedAt': ServerValue.timestamp,
          'displayName': displayName ?? user.displayName,
        });
      }
    } catch (e) {
      print('🔴 [AuthService] 애플 사용자 정보 업데이트 실패: $e');
      rethrow;
    }
  }

  /// 사용자의 displayName 업데이트 등 (선택 사항)
  Future<void> updateUserInfo(Map<String, dynamic> userInfo) async {
    await _auth.currentUser?.updateDisplayName(userInfo['name']);
  }

  Future<void> initializeFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
    } catch (e) {
      print('🔴 [AuthService] Firebase 초기화 오류: $e');
    }
  }

  Future<void> checkCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      print('🔵 [AuthService] 현재 로그인된 사용자 - ID: ${user.uid}');
      print('🔵 [AuthService] 사용자 이메일: ${user.email}');
      print(
          '🔵 [AuthService] 인증 제공자: ${user.providerData.map((e) => e.providerId)}');
    } else {
      print('🔵 [AuthService] 로그인된 사용자 없음');
    }
  }

  /// 사용자 데이터에서 name 필드가 비어있는지 확인하고 복구합니다.
  Future<void> repairUserData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final userRef = _database.ref('users/${user.uid}');
      final snapshot = await userRef.get();

      if (!snapshot.exists) return;

      final userData = snapshot.value as Map<dynamic, dynamic>;

      // 등록 진행 중인 경우 복구하지 않음
      if (userData['registrationInProgress'] == true) {
        print('### 등록 진행 중이므로 데이터 복구 건너뜀');
        return;
      }

      // staff 역할인 경우 데이터 복구하지 않음
      final userRole = userData['role']?.toString() ?? '';
      if (userRole == 'staff') {
        print('### 직원 계정이므로 데이터 복구 건너뜀');
        return;
      }

      // approvalStatus가 pending인 경우 복구하지 않음 (직원 등록 중)
      final approvalStatus = userData['approvalStatus']?.toString() ?? '';
      if (approvalStatus == 'pending') {
        print('### 승인 대기 중인 계정이므로 데이터 복구 건너뜀');
        return;
      }

      // storeId가 있고 role이 staff인 경우 복구하지 않음
      final storeId = userData['storeId']?.toString() ?? '';
      if (storeId.isNotEmpty && userRole == 'staff') {
        print('### 매장에 소속된 직원 계정이므로 데이터 복구 건너뜀');
        return;
      }

      final currentName = userData['name']?.toString() ?? '';
      final displayName = user.displayName ?? '';

      print('### 데이터 복구 검사: name="$currentName", displayName="$displayName"');

      // 실제로 복구가 필요한지 확인
      bool needsRepair = false;
      Map<String, dynamic> repairData = {};

      // name이 비어있고 displayName이 있는 경우에만 복구
      if (currentName.isEmpty && displayName.isNotEmpty) {
        print('### name 필드 복구 필요: "$displayName"로 설정');
        repairData['name'] = displayName;
        needsRepair = true;
      }

      // 복구가 필요한 경우에만 업데이트
      if (needsRepair) {
        print('### 데이터 복구 시작: $repairData');
        await userRef.update(repairData);

        // 복구 후 검증
        final verifySnapshot = await userRef.get();
        if (verifySnapshot.exists) {
          final verifyData = verifySnapshot.value as Map<dynamic, dynamic>;
          print('### 복구 후 name: "${verifyData['name']}"');
        }
      } else {
        print('### 데이터 복구 불필요 - 모든 필드가 정상');
      }
    } catch (e) {
      print('### 데이터 복구 중 오류: $e');
    }
  }
}
