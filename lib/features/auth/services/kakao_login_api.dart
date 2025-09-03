import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

class KakaoLoginApi {
  final UserApi _userApi = UserApi.instance;

  Future<User?> signWithKakao() async {
    try {
      // 1. 카카오 로그인 시도
      if (await isKakaoTalkInstalled()) {
        try {
          await _userApi.loginWithKakaoTalk();
        } catch (e) {
          // 카카오톡 로그인 실패 시 계정 선택 화면으로 전환
          await _userApi.loginWithKakaoAccount(prompts: [Prompt.selectAccount]);
        }
      } else {
        // 카카오톡 미설치 시 항상 계정 선택 화면 표시
        await _userApi.loginWithKakaoAccount(prompts: [Prompt.selectAccount]);
      }

      // 2. 사용자 정보 가져오기
      final user = await _userApi.me();

      // 3. 필요한 추가 동의 항목 확인
      final scopes = <String>[];
      if (user.kakaoAccount?.profileNeedsAgreement == true) {
        scopes.add('profile_nickname');
      }
      if (user.kakaoAccount?.phoneNumberNeedsAgreement == true) {
        scopes.add('phone_number');
      }

      // 4. 추가 동의가 필요한 경우
      if (scopes.isNotEmpty) {
        await _userApi.loginWithKakaoAccount(
          prompts: [Prompt.selectAccount],
        );
        // 추가 동의 후 다시 사용자 정보 가져오기
        return await _userApi.me();
      }

      return user;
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
