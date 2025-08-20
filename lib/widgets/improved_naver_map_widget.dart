import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

/// 개선된 네이버 지도 위젯 (안드로이드 이슈 해결)
class ImprovedNaverMapWidget extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final double initialZoom;
  final List<NMarker>? markers;
  final Function(NPoint, NLatLng)? onMapTap;
  final Function(NaverMapController)? onMapCreated;
  final bool enableGestures;
  final bool showLocationButton;
  final EdgeInsets? padding;

  const ImprovedNaverMapWidget({
    Key? key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialZoom = 15.0,
    this.markers,
    this.onMapTap,
    this.onMapCreated,
    this.enableGestures = true,
    this.showLocationButton = true,
    this.padding,
  }) : super(key: key);

  @override
  State<ImprovedNaverMapWidget> createState() => _ImprovedNaverMapWidgetState();
}

class _ImprovedNaverMapWidgetState extends State<ImprovedNaverMapWidget>
    with WidgetsBindingObserver {
  NaverMapController? _controller;
  NLatLng? _currentLocation;
  bool _isMapReady = false;
  bool _isDisposed = false;
  Timer? _initTimer;
  Completer<NaverMapController>? _mapCompleter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _mapCompleter = Completer<NaverMapController>();

    // 안드로이드에서 지도 초기화 지연 문제 해결
    _initTimer = Timer(const Duration(milliseconds: 100), () {
      if (!_isDisposed && mounted) {
        _getCurrentLocation();
      }
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _initTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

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
        print('✅ 네이버 지도 새로고침 완료');
      }
    } catch (e) {
      print('⚠️ 네이버 지도 새로고침 실패: $e');
    }
  }

  /// 현재 위치 가져오기 (개선된 버전)
  Future<void> _getCurrentLocation() async {
    if (_isDisposed || !mounted) return;

    try {
      // 위치 서비스 활성화 확인
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('🔴 위치 서비스가 비활성화되어 있습니다.');
        return;
      }

      // 위치 권한 확인
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('🔴 위치 권한이 거부되었습니다.');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('🔴 위치 권한이 영구적으로 거부되었습니다.');
        return;
      }

      // 현재 위치 가져오기 (타임아웃 추가)
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      if (_isDisposed || !mounted) return;

      setState(() {
        _currentLocation = NLatLng(position.latitude, position.longitude);
      });

      print('✅ 현재 위치 획득: ${position.latitude}, ${position.longitude}');

      // 지도가 준비되면 현재 위치로 이동
      if (_isMapReady &&
          _controller != null &&
          widget.initialLatitude == null) {
        await _moveToCurrentLocation();
      }
    } catch (e) {
      print('🔴 현재 위치를 가져올 수 없습니다: $e');
      // 기본 위치 설정 (서울시청)
      if (!_isDisposed && mounted) {
        setState(() {
          _currentLocation = const NLatLng(37.5666805, 126.9784147);
        });
      }
    }
  }

  /// 현재 위치로 지도 이동
  Future<void> _moveToCurrentLocation() async {
    if (_controller == null || _currentLocation == null || _isDisposed) return;

    try {
      await _controller!.updateCamera(
        NCameraUpdate.fromCameraPosition(
          NCameraPosition(
            target: _currentLocation!,
            zoom: widget.initialZoom,
          ),
        ),
      );
    } catch (e) {
      print('🔴 현재 위치로 이동 실패: $e');
    }
  }

  /// 지도 생성 완료 콜백 (개선된 버전)
  Future<void> _onMapCreated(NaverMapController controller) async {
    if (_isDisposed) return;

    try {
      _controller = controller;
      _isMapReady = true;

      if (!_mapCompleter!.isCompleted) {
        _mapCompleter!.complete(controller);
      }

      print('✅ 네이버 지도 컨트롤러 생성 완료');

      // 초기 위치 설정
      NLatLng initialPosition;
      if (widget.initialLatitude != null && widget.initialLongitude != null) {
        initialPosition =
            NLatLng(widget.initialLatitude!, widget.initialLongitude!);
      } else if (_currentLocation != null) {
        initialPosition = _currentLocation!;
      } else {
        // 기본 위치 (서울시청)
        initialPosition = const NLatLng(37.5666805, 126.9784147);
      }

      // 카메라 업데이트 (안드로이드에서 안전하게)
      await Future.delayed(const Duration(milliseconds: 300));
      if (!_isDisposed && mounted) {
        await controller.updateCamera(
          NCameraUpdate.fromCameraPosition(
            NCameraPosition(
              target: initialPosition,
              zoom: widget.initialZoom,
            ),
          ),
        );
      }

      // 마커 추가 (지연 추가로 안정성 향상)
      if (widget.markers != null && widget.markers!.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (!_isDisposed && mounted) {
          for (NMarker marker in widget.markers!) {
            try {
              await controller.addOverlay(marker);
            } catch (e) {
              print('🔴 마커 추가 실패: $e');
            }
          }
        }
      }

      // 외부 콜백 호출
      widget.onMapCreated?.call(controller);
    } catch (e) {
      print('🔴 지도 생성 콜백 처리 실패: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: widget.padding,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // 로딩 인디케이터
            if (!_isMapReady)
              Container(
                color: Colors.grey.shade200,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text(
                        '지도를 불러오는 중...',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // 네이버 지도
            NaverMap(
              onMapReady: _onMapCreated,
              onMapTapped: widget.onMapTap,
              options: NaverMapViewOptions(
                initialCameraPosition: NCameraPosition(
                  target: widget.initialLatitude != null &&
                          widget.initialLongitude != null
                      ? NLatLng(
                          widget.initialLatitude!, widget.initialLongitude!)
                      : _currentLocation ??
                          const NLatLng(37.5666805, 126.9784147),
                  zoom: widget.initialZoom,
                ),
                mapType: NMapType.basic,
                activeLayerGroups: const [
                  NLayerGroup.building,
                  NLayerGroup.traffic
                ],
                rotationGesturesEnable: widget.enableGestures,
                scrollGesturesEnable: widget.enableGestures,
                tiltGesturesEnable: widget.enableGestures,
                zoomGesturesEnable: widget.enableGestures,
                locationButtonEnable: widget.showLocationButton,
                consumeSymbolTapEvents: false,
                // 안드로이드 렌더링 최적화
                liteModeEnable: false,
                nightModeEnable: false,
                indoorEnable: true,
                pickTolerance: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 지도 컨트롤러 Future 반환 (외부에서 사용)
  Future<NaverMapController> get mapController => _mapCompleter!.future;
}
