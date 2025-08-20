# 안드로이드 네이버 지도 이슈 해결 가이드

## 🔍 주요 문제점들

### 1. 일반적인 안드로이드 네이버 지도 이슈
- **지도가 검은 화면으로 표시**
- **지도 로딩이 느리거나 멈춤**
- **마커가 표시되지 않음**
- **앱 백그라운드 복귀 시 지도 깨짐**
- **하드웨어 가속 문제**

## ✅ 적용된 해결방법들

### 1. AndroidManifest.xml 최적화
```xml
<!-- 네이버 지도 SDK 추가 설정 (안드로이드 최적화) -->
<meta-data
    android:name="com.naver.maps.map.ENABLE_HARDWARE_ACCELERATION"
    android:value="true"/>
<meta-data
    android:name="com.naver.maps.map.ENABLE_LITE_MODE"
    android:value="false"/>
```

### 2. build.gradle 의존성 업데이트
```gradle
dependencies {
    // 네이버 지도 SDK (최신 버전)
    implementation 'com.naver.maps:map-sdk:3.22.1'
    
    // 네이버 지도 추가 의존성 (안드로이드 최적화)
    implementation 'androidx.lifecycle:lifecycle-runtime-ktx:2.8.7'
    implementation 'androidx.lifecycle:lifecycle-common-java8:2.8.7'
}
```

### 3. ProGuard 규칙 추가
```proguard
# 네이버 지도 SDK ProGuard 규칙 (안드로이드 최적화)
-keep class com.naver.maps.** { *; }
-keep class com.naver.maps.map.** { *; }
-keepclassmembers class com.naver.maps.** { *; }
-dontwarn com.naver.maps.**

# 네이버 지도 관련 네이티브 라이브러리 보호
-keep class com.naver.maps.geometry.** { *; }
-keep class com.naver.maps.map.overlay.** { *; }
-keep class com.naver.maps.map.util.** { *; }
```

### 4. 개선된 네이버 지도 위젯 (ImprovedNaverMapWidget)

#### 주요 개선사항:
- **앱 생명주기 관리**: `WidgetsBindingObserver` 사용
- **지연 초기화**: 안드로이드에서 지도 초기화 지연 문제 해결
- **백그라운드 복귀 처리**: `forceRefresh()` 호출
- **안전한 마커 추가**: 지연 추가로 안정성 향상
- **로딩 인디케이터**: 지도 로딩 상태 시각적 표시
- **타임아웃 처리**: 위치 권한 및 현재 위치 획득 타임아웃

#### 핵심 코드:
```dart
class _ImprovedNaverMapWidgetState extends State<ImprovedNaverMapWidget>
    with WidgetsBindingObserver {
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isMapReady && !_isDisposed) {
      // 앱이 백그라운드에서 복귀할 때 지도 새로고침
      _refreshMap();
    }
  }

  /// 지도 새로고침 (안드로이드 렌더링 이슈 해결)
  Future<void> _refreshMap() async {
    try {
      if (_controller != null && mounted) {
        await _controller!.forceRefresh();
      }
    } catch (e) {
      print('⚠️ 네이버 지도 새로고침 실패: $e');
    }
  }
}
```

### 5. 네이버 지도 SDK 초기화 개선
```dart
// 인증 실패 시 재시도 로직 추가
await NaverMapSdk.instance.initialize(
  clientId: '5c2hkb6kjs',
  onAuthFailed: (ex) {
    // 인증 실패 시 3초 후 재시도
    Timer(const Duration(seconds: 3), () async {
      try {
        await NaverMapSdk.instance.initialize(clientId: '5c2hkb6kjs');
      } catch (retryError) {
        print("❌ 네이버 지도 SDK 재시도 실패: $retryError");
      }
    });
  },
);

// 안드로이드에서 초기화 실패 시 지연 후 재시도
if (Platform.isAndroid) {
  Timer(const Duration(seconds: 5), () async {
    // 지연 초기화 시도
  });
}
```

## 🚀 사용법

### 기존 NaverMap 위젯 교체:
```dart
// 기존
NaverMap(
  options: NaverMapViewOptions(
    initialCameraPosition: NCameraPosition(
      target: NLatLng(latitude, longitude),
      zoom: 16.0,
    ),
  ),
  onMapReady: (controller) {
    // 마커 추가
  },
)

// 개선된 버전
ImprovedNaverMapWidget(
  initialLatitude: latitude,
  initialLongitude: longitude,
  initialZoom: 16.0,
  enableGestures: false,
  showLocationButton: false,
  onMapCreated: (controller) async {
    // 안전한 마커 추가
    await Future.delayed(const Duration(milliseconds: 500));
    await controller.addOverlay(marker);
  },
)
```

## 🔧 추가 디버깅 팁

### 1. 로그 확인
```bash
# 안드로이드 로그 모니터링
adb logcat | grep -E "(NaverMap|flutter)"
```

### 2. 네이버 지도 SDK 버전 확인
```yaml
# pubspec.yaml
dependencies:
  flutter_naver_map: ^1.2.2  # 최신 버전 확인
```

### 3. 안드로이드 빌드 설정 확인
```gradle
android {
    compileSdk = 36  # 최신 SDK 사용
    
    defaultConfig {
        minSdkVersion 23  # 네이버 지도 최소 요구사항
    }
}
```

## ⚠️ 알려진 제한사항

1. **안드로이드 에뮬레이터**: 일부 에뮬레이터에서 지도가 정상 작동하지 않을 수 있음
2. **하드웨어 가속**: 일부 구형 디바이스에서 하드웨어 가속 이슈
3. **메모리 사용량**: 지도 사용 시 메모리 사용량 증가 주의

## 📞 문제 해결이 안 될 때

1. **클린 빌드**: `flutter clean && flutter pub get`
2. **캐시 삭제**: Android Studio > Build > Clean Project
3. **네이버 개발자 센터**: API 키 및 설정 재확인
4. **디바이스 재시작**: 안드로이드 디바이스 재시작

## 🎯 성능 최적화 권장사항

1. **지도 사용 시에만 로드**: 불필요한 지도 위젯 생성 방지
2. **마커 수 제한**: 한 화면에 너무 많은 마커 표시 방지
3. **메모리 관리**: 지도 컨트롤러 적절한 dispose 처리
4. **네트워크 최적화**: 오프라인 상황 고려

---
**업데이트**: 2024.12.19  
**적용 범위**: Android 플랫폼 네이버 지도 이슈 해결
