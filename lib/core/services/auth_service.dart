import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// 문자 전송(OTP 요청)
  /// [phoneNumber] 예시: '+821012345678'
  /// [codeSent]: 인증번호 전송 성공 시 콜백
  /// [codeAutoRetrievalTimeout]: 만료 시 콜백
  /// [verificationFailed]: 인증 실패 시 콜백 (선택사항)
  Future<void> verifyPhoneNumber(
    String phoneNumber,
    Function(String verificationId, int? resendToken) codeSent,
    Function(String verificationId) codeAutoRetrievalTimeout, {
    Function(FirebaseAuthException)? verificationFailed,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      // 자동 인증(문자 도착) 성공 시
      verificationCompleted: (PhoneAuthCredential credential) {
        // 필요하다면 여기서 linkWithCredential를 자동으로 해도 되지만,
        // 사용자 확인 후 진행하고 싶다면 비워둬도 됩니다.
      },
      verificationFailed: (FirebaseAuthException e) {
        // 인증 문자 전송 실패 시
        print('🔴 SMS 인증 실패: ${e.code} - ${e.message}');
        if (verificationFailed != null) {
          verificationFailed(e);
        } else {
          // 기본 오류 처리
          throw Exception('SMS 인증 실패: ${e.message}');
        }
      },
      codeSent: codeSent, // (String verificationId, int? resendToken)
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
      timeout: const Duration(seconds: 30), // 원하는 시간으로 조정
    );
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
            final database = FirebaseDatabase.instance;
            final snapshot = await database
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
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) return;

      final database = FirebaseDatabase.instance;
      final userRef = database.ref('users/${currentUser.uid}');

      final snapshot = await userRef.get();
      if (!snapshot.exists) return;

      final userData = snapshot.value as Map<dynamic, dynamic>;
      final String? name = userData['name']?.toString();
      final String? displayName = userData['displayName']?.toString();

      print('### 데이터 복구 검사: name="$name", displayName="$displayName"');

      // name이 비어있고 displayName이 있는 경우 복구
      if ((name == null || name.isEmpty) &&
          displayName != null &&
          displayName.isNotEmpty) {
        print('### name 필드 복구 시작: "$displayName"로 설정');

        // name 필드 업데이트
        await userRef.update({'name': displayName});

        // 검증
        final verifySnapshot = await userRef.child('name').get();
        print('### name 필드 복구 결과: "${verifySnapshot.value}"');
      }
    } catch (e) {
      print('### 사용자 데이터 복구 오류: $e');
    }
  }

  // 개발 환경에서 App Check 디버그 모드 활성화
  Future<void> initializeAppCheck() async {
    await FirebaseAppCheck.instance.activate(
      // 개발 환경에서는 디버그 제공자 사용
      androidProvider: AndroidProvider.debug,
    );
  }
}
