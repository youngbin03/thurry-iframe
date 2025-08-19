# Firebase Debug Token 설정 가이드

## Debug Token 등록
1. Firebase Console → 프로젝트 설정 → App Check
2. "Debug tokens" 섹션에서 "Add debug token" 클릭
3. 다음 토큰을 추가:
   ```
   f8e7b277-7a40-41f5-ad3a-be3783048ebc
   ```
4. "Save" 클릭

## SHA-1 인증서 등록
1. Firebase Console → 프로젝트 설정 → 앱
2. Android 앱 선택
3. "SHA 인증서 지문" 섹션에서 "지문 추가" 클릭
4. 다음 SHA-1 해시들을 추가:
   - Debug: `BA:3D:89:29:A8:28:6E:40:D2:91:55:92:1C:F8:27:7A:08:32:3B:BA`
   - Release: `46:76:41:CE:C1:DC:54:B7:41:BF:5A:2F:08:29:B3:00:89:CB:DB:AD`
5. "저장" 클릭

이 설정 후 앱을 재시작하면 SMS 인증이 정상 작동합니다.
