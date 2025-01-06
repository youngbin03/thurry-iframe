import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

class KakaoLoginApi {
  final UserApi _userApi = UserApi.instance;

  Future<User?> signWithKakao() async {
    try {
      if (await isKakaoTalkInstalled()) {
        await _userApi.loginWithKakaoTalk();
      } else {
        await _userApi.loginWithKakaoAccount();
      }
      return await _userApi.me(); // 사용자 정보 가져오기
    } catch (e) {
      print('카카오 로그인 실패: $e');
      return null;
    }
  }

  Future<void> kakaologout() async {
    try {
      await _userApi.logout();
      print('카카오 로그아웃 성공');
    } catch (e) {
      print('카카오 로그아웃 실패: $e');
    }
  }
}
