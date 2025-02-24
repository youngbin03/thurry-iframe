import 'dart:convert';
import 'dart:math'; // Haversine 계산에 사용
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../models/store.dart';
import '../models/product.dart';
import 'cart_service.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';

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

  final Map<String, int> _dailyStockMap = {};

  // 캐시된 상품 목록 추가
  final Map<String, List<Product>> _availableProductsCache = {};

  // 매장별 일일 할인 정보를 저장할 맵 추가
  final Map<String, Map<String, dynamic>> _dailyDiscountMap = {};

  final Set<String> _loadedStoreImages = {}; // 프리로딩된 이미지 추적

  List<Store> get stores => _searchQuery.isEmpty ? _stores : _filteredStores;

  // ─────────────────────────────────────────
  // (1) Firebase + Geocoding + Haversine 로드
  // ─────────────────────────────────────────
  Future<void> loadStores() async {
    try {
      //print('loadStores 시작');
      final snapshot = await _database.ref('stores').get();
      if (!snapshot.exists) {
        //print('스토어 데이터 없음');
        return;
      }

      final data = snapshot.value as Map<dynamic, dynamic>;
      _stores = data.entries
          .map((e) {
            // 우선 key, value를 찍어봅시다.
            //print('entry.key = ${e.key}, entry.value = ${e.value}');

            // 1) null 체크
            if (e.value == null) {
              //print('entry.value가 null이어서 스킵합니다. (key: ${e.key})');
              return null;
            }

            // 2) Map 형태인지 체크 (아닐 경우 스킵)
            if (e.value is! Map) {
              //print('entry.value가 Map이 아닙니다: ${e.value}');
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

      //print('파싱 완료된 스토어 수: ${_stores.length}');

      if (_stores.isEmpty) {
        notifyListeners();
        return;
      }

      // (1) 사용자 현재 위치 얻기
      final position = await _getCurrentPosition();
      final userLat = position.latitude;
      final userLng = position.longitude;
      //print('사용자 현재 좌표: $userLat, $userLng');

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
            //print('Geocoding 실패: $e');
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
            //print('하버사인 거리 계산 실패: $e');
            store = store.copyWith(walkingTime: '정보없음');
          }
        }

        // 리스트에 반영
        _stores[i] = store;
      }

      notifyListeners();
    } catch (e) {
      //print('스토어 목록 로딩 실패: $e');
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
      //print('스토어 정보 조회 실패: $e');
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
      //print('스토어 ID 조회 실패: $e');
      return null;
    }
  }

  Future<void> initializeDailyStock(String storeId) async {
    try {
      //print('일일 재고 초기화 시작: $storeId');

      // 날짜 형식을 yyyyMMdd로 변경
      final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');
      //print('조회 날짜: $today');

      final snapshot = await _database
          .ref('dailyDiscounts')
          .child(storeId)
          .child(today)
          .get();

      //print('Firebase 응답: ${snapshot.value}');

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        _dailyStockMap.clear();

        data.forEach((productId, productData) {
          if (productData is Map) {
            final menuName = productData['menuName']?.toString() ?? '';
            final quantity = productData['quantity'] ?? 0;
            _dailyStockMap[menuName] = quantity;
            //print('상품 재고 설정: $menuName -> $quantity');
          }
        });

        //print('최종 재고 맵: $_dailyStockMap');
        notifyListeners();
      } else {
        //print('재고 데이터 없음');
      }

      // 캐시 초기화
      _availableProductsCache.remove(storeId);
      notifyListeners();
    } catch (e, stackTrace) {
      //print('일일 재고 초기화 실패: $e');
      //print('스택 트레이스: $stackTrace');
    }
  }

  int getDailyStock(String productName) {
    final stock = _dailyStockMap[productName] ?? 0;
    // 음수 재고 방지
    return stock < 0 ? 0 : stock;
  }

  List<Product> getAvailableProducts(String storeId) {
    if (!_availableProductsCache.containsKey(storeId)) {
      final store = getStoreByName(storeId);
      if (store == null) return [];

      _availableProductsCache[storeId] = store.products.where((product) {
        // 재고가 0보다 큰 상품만 반환
        final stock = getDailyStock(product.name);
        return stock > 0;
      }).toList();
    }
    return _availableProductsCache[storeId] ?? [];
  }

  // 상품별 할인 정보 가져오기
  Map<String, dynamic>? getProductDailyDiscount(
      String storeId, String productName) {
    final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');
    if (_dailyDiscountMap.containsKey(storeId)) {
      return _dailyDiscountMap[storeId]![productName];
    }
    return null;
  }

  // 매장의 최소 할인율 계산 (재고가 있는 상품 중에서)
  double getStoreMinimumDiscount(String storeId) {
    if (!_dailyDiscountMap.containsKey(storeId)) return 0.0;

    final menuItems = _dailyDiscountMap[storeId]!
        .values
        .where((menuData) => (menuData['quantity'] as int? ?? 0) > 0)
        .toList();

    if (menuItems.isEmpty) return 0.0;

    return menuItems.fold(1.0, (min, menuData) {
      final rawRate = menuData['discountedRate'];
      double rate;

      if (rawRate is int) {
        rate = rawRate.toDouble();
      } else if (rawRate is double) {
        rate = rawRate;
      } else {
        rate = 1.0; // 기본값
      }

      return math.min(min, rate);
    });
  }

  // 상품의 할인된 가격 계산
  int getDiscountedPrice(String storeId, Product product) {
    try {
      if (_dailyDiscountMap.containsKey(storeId)) {
        final menuData = _dailyDiscountMap[storeId]!
            .entries
            .firstWhere(
              (entry) => entry.value['menuName'] == product.name,
              orElse: () => MapEntry('', {}),
            )
            .value;

        if (menuData.isNotEmpty &&
            menuData['discountedRate'] != null &&
            menuData['quantity'] != null &&
            menuData['quantity'] > 0) {
          final discountRate = (menuData['discountedRate'] is int)
              ? (menuData['discountedRate'] as int).toDouble()
              : menuData['discountedRate'] as double;

          final discountedPrice = (product.price * (1 - discountRate)).round();
          return discountedPrice;
        }
      }
    } catch (e) {
      print('할인가 계산 중 오류 발생: $e');
    }

    return product.getDiscountedPrice(getDiscountRate(storeId, product));
  }

  // 특정 메뉴의 실제 할인율 가져오기
  double getDiscountRate(String storeId, Product product) {
    try {
      // print('=== 할인율 계산 디버깅 ===');
      // print('상품명: ${product.name}');
      // print('상품 ID: ${product.id}');
      // print('기본 할인율: ${product.discountRate}');

      if (_dailyDiscountMap.containsKey(storeId)) {
        //print('매장 ID: $storeId');
        //print('일일 할인 데이터: ${_dailyDiscountMap[storeId]}');

        final menuData = _dailyDiscountMap[storeId]!
            .entries
            .firstWhere(
              (entry) => entry.value['menuName'] == product.name,
              orElse: () => MapEntry('', {}),
            )
            .value;

        //print('메뉴 데이터: $menuData');

        if (menuData.isNotEmpty && menuData['discountedRate'] != null) {
          final discountRate = (menuData['discountedRate'] is int)
              ? (menuData['discountedRate'] as int).toDouble()
              : menuData['discountedRate'] as double;
          //print('적용될 할인율: $discountRate');
          return discountRate;
        }
      }
      //print('할인 정보 없음, 기본값 0.0 반환');
      return 0.0;
    } catch (e) {
      print('할인율 계산 중 오류 발생: $e');
      return 0.0;
    }
  }

  int getDailyDiscountedPrice(String storeId, Product product) {
    return getMenuDailyDiscount(storeId, product.name)!['discountedPrice'];
  }

  // 특정 메뉴의 할인 정보 가져오기
  Map<String, dynamic>? getMenuDailyDiscount(String storeId, String menuName) {
    if (!_dailyDiscountMap.containsKey(storeId)) return null;

    final menuData = _dailyDiscountMap[storeId]!.entries.firstWhere(
          (entry) => entry.value['menuName'] == menuName,
          orElse: () => MapEntry('', {}),
        );

    return menuData.value.isEmpty ? null : menuData.value;
  }

  Future<void> loadStoreDailyStock(String storeId) async {
    try {
      final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');
      //print('\n=== 매장 재고 및 할인 정보 로딩 시작 ===');
      //print('매장 ID: $storeId');
      //print('날짜: $today');

      final snapshot = await _database
          .ref('dailyDiscounts')
          .child(storeId)
          .child(today)
          .get();

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        _dailyDiscountMap[storeId] = {};
        _dailyStockMap.clear();

        data.forEach((menuId, menuData) {
          if (menuData is Map) {
            final menuName = menuData['menuName']?.toString() ?? '이름 없음';
            final quantity = menuData['quantity'] ?? 0;
            final discountedRate = menuData['discountedRate'] ?? 0.0;

            // 재고 정보 저장
            _dailyStockMap[menuName] = quantity;

            // 할인 정보 저장
            _dailyDiscountMap[storeId]![menuId.toString()] = {
              'menuName': menuName,
              'quantity': quantity,
              'discountedRate': discountedRate,
            };

            //print('메뉴: $menuName');
            //print('- 남은 수량: $quantity개');
            //print('- 할인율: ${(discountedRate * 100).toStringAsFixed(0)}%');
          }
        });

        // 캐시 초기화
        _availableProductsCache.remove(storeId);

        //print('\n=== 매장 전체 통계 ===');
        //print('총 재고: ${getStoreTotalStock(storeId)}개');
        //print(
        //    '최소 할인율: ${(getStoreMinimumDiscount(storeId) * 100).toStringAsFixed(0)}%');
        //print('===============================\n');

        notifyListeners();
      } else {
        //print('매장 재고 데이터 없음: $storeId');
      }
    } catch (e) {
      print('매장 재고 로드 실패: $e');
    }
  }

  int getStoreTotalStock(String storeId) {
    if (!_dailyDiscountMap.containsKey(storeId)) return 0;

    return _dailyDiscountMap[storeId]!.values.fold(
          0,
          (sum, menuData) => sum + (menuData['quantity'] as int? ?? 0),
        );
  }

  // 재고 업데이트
  Future<void> updateStockQuantity(
      String storeId, String menuName, int quantity) async {
    try {
      final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');

      // null이 아닌 menuId 찾기
      String? menuId = _dailyDiscountMap[storeId]
          ?.entries
          .firstWhere((entry) => entry.value['menuName'] == menuName,
              orElse: () => MapEntry('', {}))
          .key;

      if (menuId != null && menuId.isNotEmpty) {
        await _database
            .ref('dailyDiscounts')
            .child(storeId)
            .child(today)
            .child(menuId)
            .update({'quantity': quantity});

        // 로컬 캐시 업데이트
        _dailyStockMap[menuName] = quantity;
        if (_dailyDiscountMap[storeId]?[menuId] != null) {
          _dailyDiscountMap[storeId]![menuId]['quantity'] = quantity;
        }

        _availableProductsCache.remove(storeId);
        notifyListeners();
      }
    } catch (e) {
      print('재고 업데이트 실패: $e');
      throw Exception('재고 업데이트에 실패했습니다.');
    }
  }

  // 할인율 업데이트
  Future<void> updateDiscountRate(
      String storeId, String menuName, double discountRate) async {
    try {
      final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');

      String? menuId = _dailyDiscountMap[storeId]
          ?.entries
          .firstWhere((entry) => entry.value['menuName'] == menuName,
              orElse: () => MapEntry('', {}))
          .key;

      if (menuId != null && menuId.isNotEmpty) {
        await _database
            .ref('dailyDiscounts')
            .child(storeId)
            .child(today)
            .child(menuId)
            .update({'discountedRate': discountRate});

        if (_dailyDiscountMap[storeId]?[menuId] != null) {
          _dailyDiscountMap[storeId]![menuId]['discountedRate'] = discountRate;
        }
        notifyListeners();
      }
    } catch (e) {
      print('할인율 업데이트 실패: $e');
      throw Exception('할인율 업데이트에 실패했습니다.');
    }
  }

  bool isStoreImageLoaded(String storeId) {
    return _loadedStoreImages.contains(storeId);
  }

  void markStoreImageAsLoaded(String storeId) {
    _loadedStoreImages.add(storeId);
  }

  Future<bool> checkStoreHasStock(String storeId) async {
    try {
      final stockRef =
          FirebaseDatabase.instance.ref().child('dailyStock').child(storeId);

      final snapshot = await stockRef.get();
      if (!snapshot.exists) return false;

      final stockData = snapshot.value as Map;
      // 하나라도 재고가 있는 메뉴가 있는지 확인
      return stockData.values
          .any((item) => item is Map && (item['quantity'] as int? ?? 0) > 0);
    } catch (e) {
      print('DEBUG: 재고 확인 에러: $e');
      return false;
    }
  }

  Future<void> loadStoreMenus(String storeId) async {
    final storeRef =
        FirebaseDatabase.instance.ref().child('stores').child(storeId);
    final snapshot = await storeRef.child('menus').get();

    if (snapshot.exists) {
      final storeIndex = _stores.indexWhere((s) => s.id == storeId);
      if (storeIndex != -1) {
        final storeData = snapshot.value as Map<dynamic, dynamic>;
        final products = storeData.entries.map((e) {
          final menuData = Map<String, dynamic>.from(e.value as Map);
          return Product.fromJson(menuData);
        }).toList();

        _stores[storeIndex] = _stores[storeIndex].copyWith(products: products);
        notifyListeners();
      }
    }
  }

  Stream<Map<String, dynamic>> getDailyDiscountStream(String storeId) {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    return FirebaseDatabase.instance
        .ref()
        .child('dailyDiscounts')
        .child(storeId)
        .child(today)
        .onValue
        .map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>? ?? {};
      return Map<String, dynamic>.from(data);
    });
  }

  // 메뉴의 실시간 할인 정보를 가져오는 메서드
  Stream<List<Product>> getAvailableProductsStream(Store store) {
    return getDailyDiscountStream(store.id).map((discounts) {
      return store.products.where((product) {
        final menuDiscount = discounts.values.firstWhere(
          (discount) => discount['menuName'] == product.name,
          orElse: () => null,
        );
        return menuDiscount != null &&
            (menuDiscount['quantity'] as int? ?? 0) > 0;
      }).toList();
    });
  }
}
