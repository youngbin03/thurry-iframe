import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geolocator/geolocator.dart';

/// 네이버 지도 위젯
class NaverMapWidget extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final double initialZoom;
  final List<NMarker>? markers;
  final Function(NPoint, NLatLng)? onMapTap;
  final Function(NaverMapController)? onMapCreated;

  const NaverMapWidget({
    Key? key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialZoom = 15.0,
    this.markers,
    this.onMapTap,
    this.onMapCreated,
  }) : super(key: key);

  @override
  State<NaverMapWidget> createState() => _NaverMapWidgetState();
}

class _NaverMapWidgetState extends State<NaverMapWidget> {
  NaverMapController? _controller;
  NLatLng? _currentLocation;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  /// 현재 위치 가져오기
  Future<void> _getCurrentLocation() async {
    try {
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

      // 현재 위치 가져오기
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentLocation = NLatLng(position.latitude, position.longitude);
      });

      // 지도가 생성되었으면 현재 위치로 이동
      if (_controller != null && widget.initialLatitude == null) {
        _controller!.updateCamera(
          NCameraUpdate.fromCameraPosition(
            NCameraPosition(
              target: _currentLocation!,
              zoom: widget.initialZoom,
            ),
          ),
        );
      }
    } catch (e) {
      print('🔴 현재 위치를 가져올 수 없습니다: $e');
    }
  }

  /// 지도 생성 완료 콜백
  void _onMapCreated(NaverMapController controller) {
    _controller = controller;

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

    controller.updateCamera(
      NCameraUpdate.fromCameraPosition(
        NCameraPosition(
          target: initialPosition,
          zoom: widget.initialZoom,
        ),
      ),
    );

    // 마커 추가
    if (widget.markers != null) {
      for (NMarker marker in widget.markers!) {
        controller.addOverlay(marker);
      }
    }

    // 외부 콜백 호출
    widget.onMapCreated?.call(controller);
  }

  @override
  Widget build(BuildContext context) {
    return NaverMap(
      onMapReady: _onMapCreated,
      onMapTapped: widget.onMapTap,
      options: NaverMapViewOptions(
        initialCameraPosition: NCameraPosition(
          target:
              widget.initialLatitude != null && widget.initialLongitude != null
                  ? NLatLng(widget.initialLatitude!, widget.initialLongitude!)
                  : _currentLocation ?? const NLatLng(37.5666805, 126.9784147),
          zoom: widget.initialZoom,
        ),
        mapType: NMapType.basic,
        activeLayerGroups: const [NLayerGroup.building, NLayerGroup.traffic],
        rotationGesturesEnable: true,
        scrollGesturesEnable: true,
        tiltGesturesEnable: true,
        zoomGesturesEnable: true,
        locationButtonEnable: true,
        consumeSymbolTapEvents: false,
      ),
    );
  }
}

/// 네이버 지도 마커 생성 헬퍼
class NaverMapMarker {
  /// 기본 마커 생성
  static NMarker createMarker({
    required String markerId,
    required NLatLng position,
    String? caption,
    Color? color,
    Function(NMarker)? onTap,
  }) {
    final marker = NMarker(
      id: markerId,
      position: position,
      caption: caption != null
          ? NOverlayCaption(
              text: caption,
              color: color ?? Colors.blue,
            )
          : null,
    );
    if (onTap != null) marker.setOnTapListener(onTap);
    return marker;
  }

  /// 매장 마커 생성
  static NMarker createStoreMarker({
    required String storeId,
    required NLatLng position,
    required String storeName,
    Function(NMarker)? onTap,
  }) {
    final marker = NMarker(
      id: 'store_$storeId',
      position: position,
      caption: NOverlayCaption(
        text: storeName,
        color: Colors.red,
        textSize: 12.0,
      ),
      size: const NSize(30, 40),
    );
    if (onTap != null) marker.setOnTapListener(onTap);
    return marker;
  }

  /// 현재 위치 마커 생성
  static NMarker createCurrentLocationMarker({
    required NLatLng position,
  }) {
    return NMarker(
      id: 'current_location',
      position: position,
      caption: const NOverlayCaption(
        text: '현재 위치',
        color: Colors.blue,
        textSize: 10.0,
      ),
      size: const NSize(20, 30),
    );
  }
}
