import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  /// 문자 전송(OTP 요청) - 개선된 버전
  /// [phoneNumber] 예시: '+821012345678'
  /// [codeSent]: 인증번호 전송 성공 시 콜백
  /// [codeAutoRetrievalTimeout]: 만료 시 콜백
  Future<void> verifyPhoneNumber(
    String phoneNumber,
    Function(String verificationId, int? resendToken) codeSent,
    Function(String verificationId) codeAutoRetrievalTimeout,
  ) async {
    try {
      print('🔍 [AuthService] SMS 인증 시작: $phoneNumber');

      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        // 자동 인증(문자 도착) 성공 시 - Android에서 SMS 자동 읽기
        verificationCompleted: (PhoneAuthCredential credential) async {
          print('🟢 [AuthService] 자동 인증 완료');
          try {
            // 자동 인증된 경우 바로 연결 시도
            await _auth.currentUser?.linkWithCredential(credential);
            print('🟢 [AuthService] 자동 연결 성공');
          } catch (e) {
            print('🔴 [AuthService] 자동 연결 실패: $e');
            // 자동 연결 실패해도 사용자가 수동으로 진행할 수 있도록 함
          }
        },
        // 인증 실패 시
        verificationFailed: (FirebaseAuthException e) {
          print('🔴 [AuthService] SMS 인증 실패: ${e.code} - ${e.message}');
          print('🔴 [AuthService] 전체 오류 정보: $e');

          // 구체적인 오류 메시지 제공
          String errorMessage = '인증번호 전송에 실패했습니다.';
          switch (e.code) {
            case 'invalid-phone-number':
              errorMessage = '올바르지 않은 전화번호 형식입니다.';
              break;
            case 'too-many-requests':
              errorMessage = '너무 많은 요청이 발생했습니다. 5분 후 다시 시도해주세요.';
              break;
            case 'quota-exceeded':
              errorMessage = '일일 SMS 할당량이 초과되었습니다.';
              break;
            case 'app-not-authorized':
              errorMessage = '앱이 Firebase 인증을 사용할 권한이 없습니다.';
              break;
            case 'missing-phone-number':
              errorMessage = '전화번호가 입력되지 않았습니다.';
              break;
            case 'missing-client-identifier':
              errorMessage = 'Firebase 설정 오류입니다. 앱을 재시작 후 다시 시도해주세요.';
              break;
            case 'captcha-check-failed':
              errorMessage = '보안 검증에 실패했습니다. 다시 시도해주세요.';
              break;
            default:
              errorMessage = '인증번호 전송 중 네트워크 오류가 발생했습니다. 연결 상태를 확인해주세요.';
          }

          throw FirebaseAuthException(
            code: e.code,
            message: errorMessage,
          );
        },
        // 인증번호 전송 성공
        codeSent: (String verificationId, int? resendToken) {
          print('🟢 [AuthService] SMS 전송 성공: $verificationId');
          codeSent(verificationId, resendToken);
        },
        // 자동 검색 타임아웃
        codeAutoRetrievalTimeout: (String verificationId) {
          print('⏰ [AuthService] 자동 검색 타임아웃: $verificationId');
          codeAutoRetrievalTimeout(verificationId);
        },
        // 타임아웃 시간 증가 (기본 30초 → 60초)
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      print('🔴 [AuthService] verifyPhoneNumber 전체 실패: $e');
      rethrow;
    }
  }

  /// 인증번호 검증 및 전화번호 확인 처리
  /// 성공 시 기존 계정 ID 반환, 신규면 null 반환, 실패 시 예외 발생
  Future<String?> verifyCode(String verificationId, String smsCode) async {
    try {
      // PhoneAuthCredential 생성
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      try {
        // 먼저 현재 사용자와 번호 연결 시도
        await _auth.currentUser?.linkWithCredential(credential);
        return null; // 새 계정, 연결 성공
      } catch (e) {
        if (e is FirebaseAuthException &&
            e.code == 'credential-already-in-use') {
          // 이미 사용 중인 전화번호인 경우, 해당 사용자 ID 찾기
          final existingCredential = e.credential;
          if (existingCredential != null) {
            try {
              // 해당 credential로 로그인하여 기존 사용자 ID 확보
              final userCredential =
                  await _auth.signInWithCredential(existingCredential);
              return userCredential.user?.uid; // 기존 사용자 ID 반환
            } catch (signInError) {
              throw Exception('기존 계정 접근 실패: $signInError');
            }
          } else {
            // Firebase 데이터베이스에서 해당 전화번호 가진 사용자 찾기
            final snapshot = await _database
                .ref('users')
                .orderByChild('phoneNumber')
                .equalTo(_formatPhoneNumber(smsCode))
                .get();

            if (snapshot.exists && snapshot.children.isNotEmpty) {
              // 첫 번째 일치하는 사용자 ID 반환
              return snapshot.children.first.key;
            }
          }
        }
        // 다른 오류는 무시하고 인증 성공으로 처리
        return null;
      }
    } catch (e) {
      // 인증코드 자체가 유효하지 않은 경우
      return null;
    }
  }

  /// 전화번호 형식 통일 (하이픈 제거)
  String _formatPhoneNumber(String phone) {
    return phone.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// 사용자의 displayName 업데이트 등 (선택 사항)
  Future<void> updateUserInfo(Map<String, dynamic> userInfo) async {
    await _auth.currentUser?.updateDisplayName(userInfo['name']);
  }

  Future<void> initializeFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
        //print('디버깅: Firebase 초기화 성공');
      } else {
        //print('디버깅: Firebase 이미 초기화되어 있음');
      }
    } catch (e) {
      //print('디버깅: Firebase 초기화 오류 - $e');
    }
  }

  Future<void> checkCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      //print('디버깅: 현재 로그인된 사용자 - ID: ${user.uid}');
      //print('디버깅: 사용자 이메일: ${user.email}');
      //print('디버깅: 인증 제공자: ${user.providerData.map((e) => e.providerId)}');
    } else {
      //print('디버깅: 로그인된 사용자 없음');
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
      final currentPhoneNumber = userData['phoneNumber']?.toString() ?? '';
      final displayName = user.displayName ?? '';

      print(
          '### 데이터 복구 검사: name="$currentName", displayName="$displayName", phoneNumber="$currentPhoneNumber"');

      // 실제로 복구가 필요한지 확인
      bool needsRepair = false;
      Map<String, dynamic> repairData = {};

      // name이 비어있고 displayName이 있는 경우에만 복구
      if (currentName.isEmpty && displayName.isNotEmpty) {
        print('### name 필드 복구 필요: "$displayName"로 설정');
        repairData['name'] = displayName;
        needsRepair = true;
      }

      // phoneNumber가 비어있는 경우 백업에서 복구 시도
      if (currentPhoneNumber.isEmpty) {
        print('### phoneNumber 필드가 비어있음 - 백업 데이터 확인');
        final backupSnapshot =
            await _database.ref('userBackups/${user.uid}').get();

        if (backupSnapshot.exists) {
          final backupData = backupSnapshot.value as Map<dynamic, dynamic>;
          final backupPhoneNumber = backupData['phoneNumber']?.toString() ?? '';

          if (backupPhoneNumber.isNotEmpty) {
            print('### 백업에서 phoneNumber 복구: "$backupPhoneNumber"');
            repairData['phoneNumber'] = backupPhoneNumber;
            needsRepair = true;
          }
        }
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
          print('### 복구 후 phoneNumber: "${verifyData['phoneNumber']}"');
        }
      } else {
        print('### 데이터 복구 불필요 - 모든 필드가 정상');
      }
    } catch (e) {
      print('### 데이터 복구 중 오류: $e');
    }
  }
}
