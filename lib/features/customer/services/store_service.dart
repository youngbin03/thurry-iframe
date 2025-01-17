import 'dart:convert';
import 'dart:math'; // Haversine 계산에 사용
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../models/store.dart';
import '../models/product.dart';
import 'cart_service.dart';

class StoreService with ChangeNotifier {
  Store? _currentStore;
  Store? get currentStore => _currentStore;

  // 파이어베이스 Realtime Database
  final _database = FirebaseDatabase.instance;

  // 스토어 목록
  List<Store> _stores = [];
  // 검색용 필터된 스토어 목록
  List<Store> _filteredStores = [];
  // 검색어 상태
  String _searchQuery = '';

  // 이미지 URL 캐시
  final Map<String, List<String>> _imageUrlCache = {};

  // Google Geocoding API 키 (테스트용)
  static const String _apiKey = 'AIzaSyCq3BqYSsHiDfAVLeubeJ9qSJ4GmOCL72Y';

  // 외부에서 스토어 목록 접근 시,
  // 검색어(_searchQuery)가 없으면 _stores, 있으면 _filteredStores 리턴
  List<Store> get stores => _searchQuery.isEmpty ? _stores : _filteredStores;

  // ─────────────────────────────────────────
  // (1) Firebase + Geocoding + Haversine 로드
  // ─────────────────────────────────────────
  Future<void> loadStores() async {
    try {
      print('loadStores 시작');
      final snapshot = await _database.ref('stores').get();
      if (!snapshot.exists) {
        print('스토어 데이터 없음');
        return;
      }

      final data = snapshot.value as Map<dynamic, dynamic>;
      _stores = data.entries
          .map((e) {
            // 우선 key, value를 찍어봅시다.
            print('entry.key = ${e.key}, entry.value = ${e.value}');

            // 1) null 체크
            if (e.value == null) {
              print('entry.value가 null이어서 스킵합니다. (key: ${e.key})');
              return null;
            }

            // 2) Map 형태인지 체크 (아닐 경우 스킵)
            if (e.value is! Map) {
              print('entry.value가 Map이 아닙니다: ${e.value}');
              return null;
            }

            // 3) 정상 Map이면 Store.fromJson으로 파싱
            final storeData = Map<String, dynamic>.from(e.value as Map);
            final store = Store.fromJson(storeData);

            // 이미지 URL 캐시에 저장
            _imageUrlCache[store.name] = store.imageUrls;

            return store;
          })
          .whereType<Store>()
          .toList();

      print('파싱 완료된 스토어 수: ${_stores.length}');

      if (_stores.isEmpty) {
        notifyListeners();
        return;
      }

      // (1) 사용자 현재 위치 얻기
      final position = await _getCurrentPosition();
      final userLat = position.latitude;
      final userLng = position.longitude;
      print('사용자 현재 좌표: $userLat, $userLng');

      // (2) 각 매장에 대해 주소 -> lat,lng (Geocoding),
      //     그 후 하버사인 거리 계산 & walkingTime 계산
      for (int i = 0; i < _stores.length; i++) {
        var store = _stores[i];

        // 만약 lat/lng == 0.0 이고 address가 비어있지 않다면,
        // 주소를 Geocoding해서 lat/lng 얻기
        if ((store.latitude == 0.0 && store.longitude == 0.0) &&
            store.address.isNotEmpty) {
          try {
            final geo = await _getLatLngFromAddress(store.address);
            final lat = geo['lat'] ?? 0.0;
            final lng = geo['lng'] ?? 0.0;
            store = store.copyWith(latitude: lat, longitude: lng);
          } catch (e) {
            print('Geocoding 실패: $e');
          }
        }

        // 이제 store.latitude, store.longitude가 유효하면,
        // 하버사인 거리 계산 → 도보 시간 추정
        if (store.latitude != 0.0 && store.longitude != 0.0) {
          try {
            final distanceInMeters = _calculateHaversineDistanceInMeters(
              lat1: userLat,
              lon1: userLng,
              lat2: store.latitude,
              lon2: store.longitude,
            );

            final walkingTime = _calculateWalkingTime(distanceInMeters);
            store = store.copyWith(walkingTime: walkingTime);
          } catch (e) {
            print('하버사인 거리 계산 실패: $e');
            store = store.copyWith(walkingTime: '정보없음');
          }
        }

        // 리스트에 반영
        _stores[i] = store;
      }

      notifyListeners();
    } catch (e) {
      print('스토어 목록 로딩 실패: $e');
      _stores = [];
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────
  // (2) 하버사인 공식으로 두 좌표 간 직선거리(m) 계산
  // ─────────────────────────────────────────
  double _calculateHaversineDistanceInMeters({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    const R = 6371000; // 지구 반지름 (m)
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final distance = R * c;
    return distance; // 단위: 미터
  }

  double _degToRad(double degree) => degree * pi / 180.0;

  // ─────────────────────────────────────────
  // (3) 80m/1분 가정, 항상 올림 처리
  // ─────────────────────────────────────────
  String _calculateWalkingTime(double distanceInMeters) {
    const double metersPerMinute = 80.0;
    final raw = distanceInMeters / metersPerMinute;
    final rounded = raw.ceil(); // 항상 올림
    return '$rounded분';
  }

  // ─────────────────────────────────────────
  // (4) Geocoding API 통해 주소 → (lat,lng)
  // ─────────────────────────────────────────
  Future<Map<String, double>> _getLatLngFromAddress(String address) async {
    // 주소 문자열을 URL 인코딩
    final encoded = Uri.encodeComponent(address);

    // Google Geocoding API 엔드포인트
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/geocode/json'
      '?address=$encoded'
      '&key=$_apiKey',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == 'OK') {
        final results = data['results'] as List<dynamic>;
        if (results.isNotEmpty) {
          final location = results.first['geometry']['location'];
          final lat = location['lat'] as double;
          final lng = location['lng'] as double;
          return {'lat': lat, 'lng': lng};
        }
      }
      throw Exception('Geocoding 결과 없음: ${data['status']}');
    } else {
      throw Exception('Geocoding API 호출 실패 (status: ${response.statusCode})');
    }
  }

  // ─────────────────────────────────────────
  // (5) 사용자 현재 위치 가져오기
  // ─────────────────────────────────────────
  Future<Position> _getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('위치 서비스가 꺼져 있습니다.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('위치 권한이 거부되었습니다.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('위치 권한이 영구 거부되었습니다. 앱 설정에서 허용해야 합니다.');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  // ─────────────────────────────────────────
  // (기존) 기타 메서드들
  // ─────────────────────────────────────────
  void setCurrentStore(Store store) {
    _currentStore = store;
    notifyListeners();
  }

  List<String> getStoreImages(String storeName) {
    return _imageUrlCache[storeName] ?? [];
  }

  void searchStores(String query) {
    _searchQuery = query.toLowerCase();
    if (_searchQuery.isEmpty) {
      _filteredStores = [];
    } else {
      _filteredStores = _stores.where((store) {
        final nameMatch = store.name.toLowerCase().contains(_searchQuery);
        final addressMatch = store.address.toLowerCase().contains(_searchQuery);
        return nameMatch || addressMatch;
      }).toList();
    }
    notifyListeners();
  }

  void initializeStores(CartService cartService) {
    for (var store in _stores) {
      cartService.initializeStoreStock(store);
    }
  }

  Store? getStoreByName(String name) {
    try {
      return _stores.firstWhere((store) => store.name == name);
    } catch (e) {
      return null;
    }
  }

  Product? findProductByName(String productName) {
    for (var store in _stores) {
      for (var product in store.products) {
        if (product.name == productName) {
          return product;
        }
      }
    }
    return null;
  }

  Future<Store?> getStoreById(String storeId) async {
    try {
      final snapshot = await _database.ref('stores/$storeId').get();
      if (snapshot.exists) {
        final storeData = snapshot.value as Map<dynamic, dynamic>;
        return Store.fromJson(storeData);
      }
      return null;
    } catch (e) {
      print('스토어 정보 조회 실패: $e');
      return null;
    }
  }

  Future<String?> getStoreIdByUserId(String userId) async {
    try {
      final snapshot = await _database.ref('users/$userId').get();
      if (snapshot.exists) {
        final userData = snapshot.value as Map<dynamic, dynamic>;
        return userData['storeId'] as String?;
      }
      return null;
    } catch (e) {
      print('스토어 ID 조회 실패: $e');
      return null;
    }
  }
}
