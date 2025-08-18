import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 앱 버전 관리 및 온보딩 표시 여부를 결정하는 서비스
class AppVersionService {
  static const String _lastShownVersionKey = 'last_shown_onboarding_version';
  static const String _onboardingShownKey = 'onboarding_shown_for_version';

  /// 현재 앱 버전 정보 가져오기
  static Future<PackageInfo> getCurrentVersion() async {
    return await PackageInfo.fromPlatform();
  }

  /// 온보딩을 표시해야 하는지 확인
  static Future<bool> shouldShowOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final packageInfo = await getCurrentVersion();
      final currentVersion = packageInfo.version;
      final currentBuildNumber = packageInfo.buildNumber;

      // 현재 버전의 고유 식별자 생성 (version + build number)
      final currentVersionId = '$currentVersion+$currentBuildNumber';

      // 마지막으로 온보딩을 보여준 버전
      final lastShownVersion = prefs.getString(_lastShownVersionKey);

      print('🔍 [AppVersion] 현재 버전: $currentVersionId');
      print('🔍 [AppVersion] 마지막 온보딩 버전: $lastShownVersion');

      // 새로운 버전이거나 처음 실행하는 경우 온보딩 표시
      final shouldShow = lastShownVersion != currentVersionId;

      if (shouldShow) {
        print('✅ [AppVersion] 온보딩 표시 필요');
      } else {
        print('❌ [AppVersion] 온보딩 표시 불필요');
      }

      return shouldShow;
    } catch (e) {
      print('🔴 [AppVersion] 버전 체크 실패: $e');
      // 에러 발생 시 안전하게 온보딩 표시하지 않음
      return false;
    }
  }

  /// 온보딩을 표시했음을 기록
  static Future<void> markOnboardingShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final packageInfo = await getCurrentVersion();
      final currentVersion = packageInfo.version;
      final currentBuildNumber = packageInfo.buildNumber;

      // 현재 버전의 고유 식별자 생성
      final currentVersionId = '$currentVersion+$currentBuildNumber';

      // 온보딩을 표시한 버전 기록
      await prefs.setString(_lastShownVersionKey, currentVersionId);
      await prefs.setBool('${_onboardingShownKey}_$currentVersionId', true);

      print('✅ [AppVersion] 온보딩 표시 완료 기록: $currentVersionId');
    } catch (e) {
      print('🔴 [AppVersion] 온보딩 기록 실패: $e');
    }
  }

  /// 특정 버전에 대한 온보딩 표시 여부 확인
  static Future<bool> isOnboardingShownForVersion(String versionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('${_onboardingShownKey}_$versionId') ?? false;
    } catch (e) {
      print('🔴 [AppVersion] 온보딩 기록 확인 실패: $e');
      return false;
    }
  }

  /// 온보딩 기록 초기화 (테스트용)
  static Future<void> resetOnboardingHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_lastShownVersionKey);

      // 모든 버전별 온보딩 기록 삭제
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith(_onboardingShownKey)) {
          await prefs.remove(key);
        }
      }

      print('✅ [AppVersion] 온보딩 기록 초기화 완료');
    } catch (e) {
      print('🔴 [AppVersion] 온보딩 기록 초기화 실패: $e');
    }
  }

  /// 현재 앱 버전 정보 문자열로 반환
  static Future<String> getVersionString() async {
    try {
      final packageInfo = await getCurrentVersion();
      return '${packageInfo.version} (${packageInfo.buildNumber})';
    } catch (e) {
      print('🔴 [AppVersion] 버전 정보 가져오기 실패: $e');
      return 'Unknown';
    }
  }

  /// 앱 이름 반환
  static Future<String> getAppName() async {
    try {
      final packageInfo = await getCurrentVersion();
      return packageInfo.appName;
    } catch (e) {
      print('🔴 [AppVersion] 앱 이름 가져오기 실패: $e');
      return 'Thurry';
    }
  }
}
