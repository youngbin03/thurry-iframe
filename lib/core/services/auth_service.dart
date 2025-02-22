import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// 문자 전송(OTP 요청)
  /// [phoneNumber] 예시: '+821012345678'
  /// [codeSent]: 인증번호 전송 성공 시 콜백
  /// [codeAutoRetrievalTimeout]: 만료 시 콜백
  Future<void> verifyPhoneNumber(
    String phoneNumber,
    Function(String verificationId, int? resendToken) codeSent,
    Function(String verificationId) codeAutoRetrievalTimeout,
  ) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      // 자동 인증(문자 도착) 성공 시
      verificationCompleted: (PhoneAuthCredential credential) {
        // 필요하다면 여기서 linkWithCredential를 자동으로 해도 되지만,
        // 사용자 확인 후 진행하고 싶다면 비워둬도 됩니다.
      },
      verificationFailed: (FirebaseAuthException e) {
        // 인증 문자 전송 실패 시
        // 필요하다면 throw Exception(e.message);
      },
      codeSent: codeSent, // (String verificationId, int? resendToken)
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
      timeout: const Duration(seconds: 30), // 원하는 시간으로 조정
    );
  }

  /// 인증번호 검증 + 현재 로그인 중인 User에 휴대폰 번호를 link
  /// 성공 시 true, 실패 시 false
  Future<bool> verifyCode(String verificationId, String smsCode) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      // "이미 로그인된 소셜 계정" + "phone credential"을 연결
      await _auth.currentUser?.linkWithCredential(credential);
      return true; // 성공
    } catch (e) {
      // 에러(이미 다른 계정에 연결된 번호, 인증번호 오류 등)
      return false;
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
}
