import 'dart:convert';
import 'dart:math'; // Haversine 계산에 사용
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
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

  // 향상된 이미지 로딩 상태 추적
  final Set<String> _loadingImages = {};
  final Map<String, bool> _imageLoadStatus = {};
  final Map<String, Set<String>> _storeImageCache =
      {}; // storeId -> Set<imageUrl>
  final Map<String, bool> _storeImageLoadComplete = {}; // storeId -> 완료 여부

  // Google Geocoding API 키 (테스트용)
  static const String _apiKey = 'AIzaSyC6aTDiOqmKXzT7wI62uq1LnQ5A7TXmm3c';

  // 위치 정보 캐시 (주소 -> 좌표)
  final Map<String, Map<String, double>> _locationCache = {};

  // 외부에서 스토어 목록 접근 시,
  // 검색어(_searchQuery)가 없으면 _stores, 있으면 _filteredStores 리턴

  final Map<String, int> _dailyStockMap = {};

  // 캐시된 상품 목록 추가
  final Map<String, List<Product>> _availableProductsCache = {};

  // 매장별 일일 할인 정보를 저장할 맵 추가
  final Map<String, Map<String, dynamic>> _dailyDiscountMap = {};

  final Set<String> _loadedStoreImages = {}; // 프리로딩된 이미지 추적

  // 매장별 알림 설정 상태 저장 (매장 ID를 키로 사용)
  final Set<String> _notificationStores = {};

  // 위치 권한 상태
  bool _hasLocationPermission = false;

  List<Store> get stores => _searchQuery.isEmpty ? _stores : _filteredStores;
  bool get hasLocationPermission => _hasLocationPermission;

  // ─────────────────────────────────────────
  // 위치 권한 확인
  // ─────────────────────────────────────────
  Future<bool> checkLocationPermission() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _hasLocationPermission = false;
        return false;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      _hasLocationPermission = (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always);

      return _hasLocationPermission;
    } catch (e) {
      _hasLocationPermission = false;
      return false;
    }
  }

  // ─────────────────────────────────────────
  // (1) Firebase + Geocoding + Haversine 로드
  // ─────────────────────────────────────────
  Future<void> loadStores() async {
    try {
      print('🔍 [StoreService] loadStores 시작');
      print('🔍 [StoreService] Firebase 데이터베이스 인스턴스: ${_database.app.name}');
      print('🔍 [StoreService] Firebase 연결 URL: ${_database.databaseURL}');

      final snapshot = await _database.ref('stores').get();
      print('🔍 [StoreService] Firebase snapshot exists: ${snapshot.exists}');
      print('🔍 [StoreService] Firebase snapshot key: ${snapshot.key}');

      if (!snapshot.exists) {
        print('🔴 [StoreService] 스토어 데이터가 Firebase에 없음');
        _stores = [];
        notifyListeners();
        return;
      }

      print('🔍 [StoreService] Firebase 원본 데이터: ${snapshot.value}');
      final data = snapshot.value as Map<dynamic, dynamic>;
      print('🔍 [StoreService] Firebase에서 가져온 매장 키 목록: ${data.keys.toList()}');

      _stores = data.entries
          .map((e) {
            print(
                '🔍 [StoreService] 처리 중인 매장 - key: ${e.key}, value type: ${e.value.runtimeType}');

            // 1) null 체크
            if (e.value == null) {
              print(
                  '🔴 [StoreService] entry.value가 null이어서 스킵합니다. (key: ${e.key})');
              return null;
            }

            // 2) Map 형태인지 체크 (아닐 경우 스킵)
            if (e.value is! Map) {
              print('🔴 [StoreService] entry.value가 Map이 아닙니다: ${e.value}');
              return null;
            }

            try {
              // 3) 정상 Map이면 Store.fromJson으로 파싱
              final storeData = Map<String, dynamic>.from(e.value as Map);
              print(
                  '🔍 [StoreService] 매장 데이터 파싱 시도: ${storeData.keys.toList()}');

              // 위치 데이터 상세 로그
              print('🔍 [StoreService] 매장명: ${storeData['name']}');
              print('🔍 [StoreService] 주소: ${storeData['address']}');
              print(
                  '🔍 [StoreService] latitude 필드 존재: ${storeData.containsKey('latitude')}');
              print(
                  '🔍 [StoreService] longitude 필드 존재: ${storeData.containsKey('longitude')}');
              if (storeData.containsKey('latitude')) {
                print(
                    '🔍 [StoreService] latitude 값: ${storeData['latitude']} (타입: ${storeData['latitude'].runtimeType})');
              }
              if (storeData.containsKey('longitude')) {
                print(
                    '🔍 [StoreService] longitude 값: ${storeData['longitude']} (타입: ${storeData['longitude'].runtimeType})');
              }

              // 전체 데이터 구조 확인 (처음 3개 매장만)
              if (_stores.length < 3) {
                print('🔍 [StoreService] 전체 매장 데이터 구조:');
                storeData.forEach((key, value) {
                  print('  $key: $value (${value.runtimeType})');
                });
              }

              final store = Store.fromJson(storeData);
              print(
                  '🟢 [StoreService] 매장 파싱 성공: ${store.name} (ID: ${store.id})');
              print(
                  '🟢 [StoreService] 파싱된 위치: lat=${store.latitude}, lng=${store.longitude}');

              // 이미지 URL 캐시에 저장
              _imageUrlCache[store.name] = store.imageUrls;

              return store;
            } catch (parseError) {
              print('🔴 [StoreService] 매장 파싱 실패 (key: ${e.key}): $parseError');
              return null;
            }
          })
          .whereType<Store>()
          .toList();

      print('🟢 [StoreService] 파싱 완료된 스토어 수: ${_stores.length}');
      if (_stores.isNotEmpty) {
        print(
            '🔍 [StoreService] 파싱된 매장 목록: ${_stores.map((s) => s.name).toList()}');
      }

      if (_stores.isEmpty) {
        notifyListeners();
        return;
      }

      // 위치 정보가 없는 매장들에 대해 Geocoding으로 위치 정보 보완
      final List<Store> enhancedStores = [];
      for (final store in _stores) {
        if (store.latitude == null ||
            store.longitude == null ||
            store.latitude == 0.0 ||
            store.longitude == 0.0) {
          print('🔍 [StoreService] 위치 정보 보완 시도: ${store.name}');
          final enhancedStore = await _enhanceStoreWithLocation(store);
          enhancedStores.add(enhancedStore);
        } else {
          enhancedStores.add(store);
        }
      }
      _stores = enhancedStores;

      // 향상된 이미지 프리로딩 시스템 시작
      print('🔍 [StoreService] 매장 이미지 프리로딩 시작');
      _startAdvancedImagePreloading();

      // 위치 권한 확인
      final hasPermission = await checkLocationPermission();

      if (hasPermission) {
        // (1) 사용자 현재 위치 얻기
        try {
          final position = await _getCurrentPosition();
          final userLat = position.latitude;
          final userLng = position.longitude;
          //print('사용자 현재 좌표: $userLat, $userLng');

          // (2) 각 매장에 대해 주소 -> lat,lng (Geocoding),
          //     그 후 하버사인 거리 계산 & walkingTime 계산
          for (int i = 0; i < _stores.length; i++) {
            var store = _stores[i];

            // 만약 위도/경도 값이 0.0이면 Geocoding 시도
            if ((store.latitude == 0.0 && store.longitude == 0.0) &&
                store.address.isNotEmpty) {
              try {
                final geo = await _getLatLngFromAddress(store.address);
                final lat = geo['lat'] ?? 0.0;
                final lng = geo['lng'] ?? 0.0;
                store = store.copyWith(latitude: lat, longitude: lng);
              } catch (e) {
                debugPrint('Geocoding 실패 for ${store.name}: $e');
              }
            }

            // 유효한 위도/경도 값이 있으면 거리 계산
            if (store.latitude != null &&
                store.longitude != null &&
                store.latitude != 0.0 &&
                store.longitude != 0.0) {
              try {
                final distanceInMeters = _calculateHaversineDistanceInMeters(
                  lat1: userLat,
                  lon1: userLng,
                  lat2: store.latitude!,
                  lon2: store.longitude!,
                );
                final walkingTime = _calculateWalkingTime(distanceInMeters);
                // distanceFromUser도 함께 업데이트
                store = store.copyWith(
                  walkingTime: walkingTime,
                  distanceFromUser: distanceInMeters,
                );
                debugPrint(
                    'Store: ${store.name}, Lat: ${store.latitude}, Long: ${store.longitude}, Distance: ${store.distanceFromUser} m');
              } catch (e) {
                store = store.copyWith(walkingTime: '정보없음');
                debugPrint('Distance 계산 실패 for ${store.name}: $e');
              }
            }

            _stores[i] = store;
          }
        } catch (e) {
          debugPrint('위치 정보 처리 실패: $e');
          // 위치 정보 처리 실패해도 매장 목록은 표시
          for (int i = 0; i < _stores.length; i++) {
            _stores[i] = _stores[i].copyWith(walkingTime: '위치권한 필요');
          }
        }
      } else {
        // 위치 권한이 없는 경우 거리/시간 정보 없이 표시
        for (int i = 0; i < _stores.length; i++) {
          _stores[i] = _stores[i].copyWith(walkingTime: '위치권한 필요');
        }
      }

      // 알림 설정된 매장 목록 로드
      await loadNotificationStores();

      print(
          '🟢 [StoreService] notifyListeners 호출 - 최종 매장 수: ${_stores.length}');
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

  Future<void> loadStoreDailyStock(String storeId) async {
    try {
      final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');

      final snapshot = await _database
          .ref('dailyDiscounts')
          .child(storeId)
          .child(today)
          .get();

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        _dailyDiscountMap[storeId] = {};

        // 해당 매장의 재고만 초기화 (전체 맵을 초기화하지 않음)
        // 현재 매장에 있는 상품들의 이름 목록 생성
        final storeProductNames = <String>[];

        data.forEach((menuId, menuData) {
          if (menuData is Map) {
            final menuName = menuData['menuName']?.toString() ?? '이름 없음';
            final quantity = menuData['quantity'] ?? 0;

            // 해당 매장 상품 이름 저장
            storeProductNames.add(menuName);

            // 재고 정보 저장
            _dailyStockMap[menuName] = quantity;

            // 할인 정보 저장
            _dailyDiscountMap[storeId]![menuId.toString()] = {
              'menuName': menuName,
              'quantity': quantity,
              'discountedRate': menuData['discountedRate'] ?? 0.0,
            };
          }
        });

        // 캐시 초기화 및 UI 업데이트
        _availableProductsCache.remove(storeId);
        notifyListeners();
      }
    } catch (e) {
      print('재고 업데이트 실패: $e');
      throw Exception('재고 업데이트에 실패했습니다.');
    }
  }

  int getDailyStock(String productName) {
    final stock = _dailyStockMap[productName] ?? 0;
    // 음수 재고 방지
    return stock < 0 ? 0 : stock;
  }

  // 실시간 재고 업데이트를 위한 직접 업데이트 메서드
  void updateDailyStockDirectly(String productName, int quantity) {
    _dailyStockMap[productName] = quantity;
    // notifyListeners() 호출하지 않음 - StreamBuilder가 이미 rebuild 중
  }

  // UI 강제 업데이트를 위한 메서드
  void forceNotifyListeners() {
    notifyListeners();
  }

  List<Product> getAvailableProducts(String storeId) {
    if (!_availableProductsCache.containsKey(storeId)) {
      final store = getStoreByName(storeId);
      if (store == null) return [];

      // 모든 상품 반환 (재고와 관계없이)
      _availableProductsCache[storeId] = store.products;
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

  int getStoreTotalStock(String storeId) {
    // 해당 매장의 모든 메뉴 수량을 _dailyStockMap에서 계산
    final store = _stores.firstWhere((s) => s.id == storeId,
        orElse: () => Store(
              id: storeId,
              name: '',
              address: '',
              closingTime: '',
              openingTime: '',
              remainingItems: 0,
              walkingTime: '',
              products: [],
              discountRate: 0.0,
              imageUrls: [],
              latitude: 0.0,
              longitude: 0.0,
            ));

    if (store.name.isEmpty) return 0; // 매장을 찾을 수 없으면 0 반환

    return store.products.fold(
      0,
      (sum, product) => sum + getDailyStock(product.name),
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

  // ===== 매장 알림 관련 메서드들 =====

  // 알림 설정된 매장 목록을 Firebase에서 로드
  Future<void> loadNotificationStores() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final snapshot =
          await _database.ref('users/${user.uid}/notificationStores').get();
      if (snapshot.exists) {
        final storeIds = List<String>.from(snapshot.value as List? ?? []);
        _notificationStores.clear();
        _notificationStores.addAll(storeIds);
        notifyListeners();
      }
    } catch (e) {
      print('알림 매장 목록 로드 실패: $e');
    }
  }

  // Firebase에 알림 설정 저장
  Future<void> _saveNotificationStoresToFirebase() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await _database
          .ref('users/${user.uid}/notificationStores')
          .set(_notificationStores.toList());
    } catch (e) {
      print('알림 설정 저장 실패: $e');
    }
  }

  // 매장 알림 설정 토글 (Firebase 연동)
  Future<void> toggleStoreNotification(String storeId) async {
    if (_notificationStores.contains(storeId)) {
      _notificationStores.remove(storeId);
    } else {
      _notificationStores.add(storeId);
    }

    await _saveNotificationStoresToFirebase();
    notifyListeners();
  }

  // 매장 알림 설정 (직접 설정, Firebase 연동)
  Future<void> setStoreNotification(String storeId, bool enabled) async {
    if (enabled) {
      _notificationStores.add(storeId);
    } else {
      _notificationStores.remove(storeId);
    }

    await _saveNotificationStoresToFirebase();
    notifyListeners();
  }

  // 매장 알림 설정 상태 확인
  bool isStoreNotificationEnabled(String storeId) {
    return _notificationStores.contains(storeId);
  }

  // 모든 알림 설정된 매장 목록 가져오기
  Set<String> get notificationStores => Set.from(_notificationStores);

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
      // 모든 상품 반환 (재고와 관계없이)
      return store.products;
    });
  }

  /// 주소를 기반으로 위치 정보를 가져오는 메서드
  Future<Map<String, double>?> getLocationFromAddress(String address) async {
    if (address.isEmpty) return null;

    // 캐시에서 먼저 확인
    if (_locationCache.containsKey(address)) {
      print('🟢 [StoreService] 캐시에서 위치 정보 사용: $address');
      return _locationCache[address];
    }

    try {
      final encodedAddress = Uri.encodeComponent(address);
      final url =
          'https://maps.googleapis.com/maps/api/geocode/json?address=$encodedAddress&key=$_apiKey';

      print('🔍 [StoreService] Geocoding API 호출: $address');
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' && data['results'].isNotEmpty) {
          final location = data['results'][0]['geometry']['location'];
          final lat = location['lat'].toDouble();
          final lng = location['lng'].toDouble();

          final result = <String, double>{'lat': lat, 'lng': lng};

          // 캐시에 저장
          _locationCache[address] = result;

          print(
              '🟢 [StoreService] Geocoding 성공: $address -> lat: $lat, lng: $lng');
          return result;
        } else {
          print('🔴 [StoreService] Geocoding API 오류: ${data['status']}');
          return null;
        }
      } else {
        print('🔴 [StoreService] Geocoding API 요청 실패: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('🔴 [StoreService] Geocoding 예외 발생: $e');
      return null;
    }
  }

  /// 매장 위치 정보를 보완하는 메서드
  Future<Store> _enhanceStoreWithLocation(Store store) async {
    // 이미 위치 정보가 있으면 그대로 반환
    if (store.latitude != null &&
        store.longitude != null &&
        store.latitude != 0.0 &&
        store.longitude != 0.0) {
      return store;
    }

    // 주소를 기반으로 위치 정보 가져오기
    final location = await getLocationFromAddress(store.address);
    if (location != null) {
      return store.copyWith(
        latitude: location['lat'],
        longitude: location['lng'],
      );
    }

    return store;
  }

  // ===== 향상된 이미지 캐싱 시스템 =====

  /// 향상된 이미지 프리로딩 시스템 시작
  void _startAdvancedImagePreloading() {
    // 우선순위 기반으로 매장 이미지 프리로딩
    _preloadStoreImagesByPriority();
  }

  /// 우선순위 기반 매장 이미지 프리로딩
  Future<void> _preloadStoreImagesByPriority() async {
    if (_stores.isEmpty) return;

    print('🔍 [StoreService] 총 ${_stores.length}개 매장의 이미지 프리로딩 시작');

    // 1단계: 상위 5개 매장의 첫 번째 이미지 즉시 로딩
    final priorityStores = _stores.take(5).toList();
    await _preloadPrimaryImages(priorityStores);

    // 2단계: 백그라운드에서 모든 매장 이미지 순차 로딩
    _preloadAllStoreImagesInBackground();
  }

  /// 우선순위 매장들의 첫 번째 이미지만 즉시 로딩
  Future<void> _preloadPrimaryImages(List<Store> stores) async {
    final futures = <Future>[];

    for (final store in stores) {
      if (store.imageUrls.isNotEmpty) {
        final primaryImage = store.imageUrls.first;
        if (!_isImageCached(primaryImage)) {
          final future = _preloadSingleImage(primaryImage, store.id).then((_) {
            print('🟢 [StoreService] 우선순위 이미지 로딩 완료: ${store.name}');
          }).catchError((e) {
            print('🔴 [StoreService] 우선순위 이미지 로딩 실패: ${store.name} - $e');
          });
          futures.add(future);
        }
      }
    }

    if (futures.isNotEmpty) {
      await Future.wait(futures);
      print('🟢 [StoreService] 우선순위 이미지 로딩 완료 (${futures.length}개)');
    }
  }

  /// 백그라운드에서 모든 매장 이미지 순차 로딩
  void _preloadAllStoreImagesInBackground() {
    Future.delayed(const Duration(milliseconds: 500), () async {
      print('🔍 [StoreService] 백그라운드 이미지 로딩 시작');

      for (int i = 0; i < _stores.length; i++) {
        final store = _stores[i];

        // 이미 완료된 매장은 건너뛰기
        if (_storeImageLoadComplete[store.id] == true) {
          continue;
        }

        await _preloadStoreAllImages(store);

        // 매장 간 간격을 두어 네트워크 부하 분산 (더 긴 간격으로 조정)
        if (i < _stores.length - 1) {
          await Future.delayed(const Duration(milliseconds: 300));
        }
      }

      print('🟢 [StoreService] 모든 매장 이미지 백그라운드 로딩 완료');
    });
  }

  /// 특정 매장의 모든 이미지 로딩
  Future<void> _preloadStoreAllImages(Store store) async {
    try {
      print(
          '🔍 [StoreService] ${store.name} 이미지 로딩 시작 (${store.imageUrls.length}개)');

      // 매장 이미지들
      final storeImageFutures = <Future>[];
      for (final imageUrl in store.imageUrls) {
        if (!_isImageCached(imageUrl)) {
          storeImageFutures.add(_preloadSingleImage(imageUrl, store.id));
        }
      }

      // 메뉴 이미지들
      final menuImageFutures = <Future>[];
      for (final product in store.products) {
        if (product.imageUrl.isNotEmpty && !_isImageCached(product.imageUrl)) {
          menuImageFutures.add(_preloadSingleImage(product.imageUrl, store.id));
        }
      }

      // 모든 이미지 로딩 대기
      await Future.wait([
        ...storeImageFutures,
        ...menuImageFutures,
      ]);

      // 매장 이미지 로딩 완료 표시
      _storeImageLoadComplete[store.id] = true;

      print('🟢 [StoreService] ${store.name} 모든 이미지 로딩 완료');
    } catch (e) {
      print('🔴 [StoreService] ${store.name} 이미지 로딩 실패: $e');
    }
  }

  /// CachedNetworkImage를 사용한 단일 이미지 프리로딩
  Future<void> _preloadSingleImage(String imageUrl, String storeId,
      {int retryCount = 0}) async {
    if (_loadingImages.contains(imageUrl)) return;

    _loadingImages.add(imageUrl);

    try {
      // CachedNetworkImage의 프리캐싱 사용 (더 안정적)
      final imageProvider = CachedNetworkImageProvider(imageUrl);

      // HTTP 요청으로 이미지 존재 여부 확인 (타임아웃 15초)
      final response = await http
          .head(Uri.parse(imageUrl))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        // 이미지가 존재하면 프리로드 (실제 다운로드는 CachedNetworkImage가 담당)
        await imageProvider.evict();
      } else {
        throw Exception('Image not found: ${response.statusCode}');
      }

      // 성공 시 캐시에 기록
      _imageLoadStatus[imageUrl] = true;
      _storeImageCache.putIfAbsent(storeId, () => <String>{}).add(imageUrl);

      //print('🟢 [StoreService] 이미지 캐싱 성공: ${imageUrl.split('/').last}');
    } catch (e) {
      // 재시도 로직 (최대 2회)
      if (retryCount < 2) {
        _loadingImages.remove(imageUrl);
        print(
            '🟡 [StoreService] 이미지 캐싱 재시도 ${retryCount + 1}/2: ${imageUrl.split('/').last}');
        await Future.delayed(
            Duration(milliseconds: 1000 * (retryCount + 1))); // 점진적 지연
        return _preloadSingleImage(imageUrl, storeId,
            retryCount: retryCount + 1);
      }

      _imageLoadStatus[imageUrl] = false;
      print('🔴 [StoreService] 이미지 캐싱 실패: ${imageUrl.split('/').last} - $e');
    } finally {
      _loadingImages.remove(imageUrl);
    }
  }

  /// 이미지가 캐시되었는지 확인
  bool _isImageCached(String imageUrl) {
    return _imageLoadStatus[imageUrl] == true;
  }

  /// 매장의 이미지 캐싱 완료 여부 확인
  bool isStoreImagesCached(String storeId) {
    return _storeImageLoadComplete[storeId] == true;
  }

  /// 매장의 캐시된 이미지 개수 반환
  int getStoreCachedImageCount(String storeId) {
    return _storeImageCache[storeId]?.length ?? 0;
  }

  /// 전체 캐시 상태 정보
  Map<String, dynamic> getCacheStatus() {
    final totalStores = _stores.length;
    final completedStores =
        _storeImageLoadComplete.values.where((v) => v).length;
    final totalCachedImages = _imageLoadStatus.values.where((v) => v).length;

    return {
      'totalStores': totalStores,
      'completedStores': completedStores,
      'completionRate': totalStores > 0
          ? (completedStores / totalStores * 100).toStringAsFixed(1)
          : '0.0',
      'totalCachedImages': totalCachedImages,
      'loadingImages': _loadingImages.length,
    };
  }

  /// 캐시 초기화 (메모리 정리용)
  void clearImageCache() {
    _imageLoadStatus.clear();
    _storeImageCache.clear();
    _storeImageLoadComplete.clear();
    _loadingImages.clear();
    print('🧹 [StoreService] 이미지 캐시 초기화 완료');
  }
}
