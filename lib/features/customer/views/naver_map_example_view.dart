import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geolocator/geolocator.dart';
import '../../../widgets/naver_map_widget.dart';
import '../../../core/services/naver_maps_service.dart';

/// 네이버 지도 사용 예제 뷰
class NaverMapExampleView extends StatefulWidget {
  const NaverMapExampleView({Key? key}) : super(key: key);

  @override
  State<NaverMapExampleView> createState() => _NaverMapExampleViewState();
}

class _NaverMapExampleViewState extends State<NaverMapExampleView> {
  NaverMapController? _mapController;
  List<NMarker> _markers = [];
  String _searchResult = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _addSampleMarkers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 샘플 마커들 추가
  void _addSampleMarkers() {
    _markers = [
      // 서울시청
      NaverMapMarker.createStoreMarker(
        storeId: '1',
        position: const NLatLng(37.5666805, 126.9784147),
        storeName: '서울시청 매장',
        onTap: (marker) {
          _showMarkerInfo('서울시청 매장', '서울특별시 중구 태평로1가 31');
        },
      ),
      // 강남역
      NaverMapMarker.createStoreMarker(
        storeId: '2',
        position: const NLatLng(37.497942, 127.027621),
        storeName: '강남역 매장',
        onTap: (marker) {
          _showMarkerInfo('강남역 매장', '서울특별시 강남구 강남대로 지하 396');
        },
      ),
      // 홍대입구역
      NaverMapMarker.createStoreMarker(
        storeId: '3',
        position: const NLatLng(37.556893, 126.922982),
        storeName: '홍대 매장',
        onTap: (marker) {
          _showMarkerInfo('홍대 매장', '서울특별시 마포구 양화로 지하 188');
        },
      ),
    ];
  }

  /// 마커 정보 표시
  void _showMarkerInfo(String title, String address) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('주소: $address'),
            const SizedBox(height: 8),
            const Text('영업시간: 09:00 - 22:00'),
            const Text('전화번호: 02-1234-5678'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  /// 지도 생성 완료 콜백
  void _onMapCreated(NaverMapController controller) {
    _mapController = controller;
    print('🗺️ 네이버 지도가 생성되었습니다.');
  }

  /// 지도 탭 이벤트
  void _onMapTap(NPoint point, NLatLng latLng) {
    print('🗺️ 지도 탭: ${latLng.latitude}, ${latLng.longitude}');

    // 탭한 위치에 마커 추가
    _addTapMarker(latLng);
  }

  /// 탭한 위치에 마커 추가
  void _addTapMarker(NLatLng position) {
    final tapMarker = NMarker(
      id: 'tap_${DateTime.now().millisecondsSinceEpoch}',
      position: position,
      caption: NOverlayCaption(
        text: '탭한 위치',
        color: Colors.green,
        textSize: 10.0,
      ),
      size: const NSize(20, 30),
    );

    _mapController?.addOverlay(tapMarker);
  }

  /// 주소 검색
  Future<void> _searchAddress() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    try {
      final result = await NaverMapsService.geocode(query);
      if (result != null) {
        final position = NLatLng(result['lat']!, result['lng']!);

        // 지도 이동
        _mapController?.updateCamera(
          NCameraUpdate.fromCameraPosition(
            NCameraPosition(target: position, zoom: 16.0),
          ),
        );

        // 검색 결과 마커 추가
        final searchMarker = NMarker(
          id: 'search_result',
          position: position,
          caption: NOverlayCaption(
            text: query,
            color: Colors.purple,
            textSize: 12.0,
          ),
          size: const NSize(30, 40),
        );

        _mapController?.addOverlay(searchMarker);

        setState(() {
          _searchResult = '검색 완료: $query';
        });
      } else {
        setState(() {
          _searchResult = '검색 결과를 찾을 수 없습니다.';
        });
      }
    } catch (e) {
      setState(() {
        _searchResult = '검색 중 오류 발생: $e';
      });
    }
  }

  /// 현재 위치로 이동
  Future<void> _moveToCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('위치 권한이 필요합니다.')),
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition();
      final currentLocation = NLatLng(position.latitude, position.longitude);

      // 지도 이동
      _mapController?.updateCamera(
        NCameraUpdate.fromCameraPosition(
          NCameraPosition(target: currentLocation, zoom: 16.0),
        ),
      );

      // 현재 위치 마커 추가
      final currentMarker = NaverMapMarker.createCurrentLocationMarker(
        position: currentLocation,
      );
      _mapController?.addOverlay(currentMarker);

      setState(() {
        _searchResult = '현재 위치로 이동했습니다.';
      });
    } catch (e) {
      setState(() {
        _searchResult = '현재 위치를 가져올 수 없습니다: $e';
      });
    }
  }

  /// 모든 마커 제거
  void _clearMarkers() {
    _mapController?.clearOverlays();
    setState(() {
      _searchResult = '모든 마커를 제거했습니다.';
    });
  }

  /// 샘플 마커 다시 추가
  void _addSampleMarkersToMap() {
    for (final marker in _markers) {
      _mapController?.addOverlay(marker);
    }
    setState(() {
      _searchResult = '샘플 매장 마커를 추가했습니다.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('네이버 지도 예제'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          // 검색 및 컨트롤 패널
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[100],
            child: Column(
              children: [
                // 주소 검색
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: '주소를 입력하세요 (예: 서울시청)',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        onSubmitted: (_) => _searchAddress(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _searchAddress,
                      child: const Text('검색'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 컨트롤 버튼들
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _moveToCurrentLocation,
                        icon: const Icon(Icons.my_location, size: 16),
                        label: const Text('현재 위치'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _addSampleMarkersToMap,
                        icon: const Icon(Icons.add_location, size: 16),
                        label: const Text('샘플 매장'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _clearMarkers,
                        icon: const Icon(Icons.clear, size: 16),
                        label: const Text('마커 제거'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),

                // 검색 결과 표시
                if (_searchResult.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Text(
                      _searchResult,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 네이버 지도
          Expanded(
            child: NaverMapWidget(
              initialLatitude: 37.5666805, // 서울시청
              initialLongitude: 126.9784147,
              initialZoom: 12.0,
              markers: _markers,
              onMapCreated: _onMapCreated,
              onMapTap: _onMapTap,
            ),
          ),
        ],
      ),
    );
  }
}
