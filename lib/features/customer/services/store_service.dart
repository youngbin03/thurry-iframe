import 'package:Thurry/features/customer/models/product.dart';
import 'package:flutter/material.dart';
import '../models/store.dart';
import 'cart_service.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';

class StoreService with ChangeNotifier {
  Store? _currentStore;
  Store? get currentStore => _currentStore;
  final _database = FirebaseDatabase.instance;

  // 하드코딩된 _stores 리스트를 동적 리스트로 변경
  List<Store> _stores = [];
  List<Store> _filteredStores = [];
  String _searchQuery = '';

  // 이미지 URL 캐시 맵 추가
  final Map<String, List<String>> _imageUrlCache = {};

  final Map<String, int> _dailyStockMap = {};

  // 캐시된 상품 목록 추가
  Map<String, List<Product>> _availableProductsCache = {};

  // 매장별 일일 할인 정보를 저장할 맵 추가
  final Map<String, Map<String, dynamic>> _dailyDiscountMap = {};

  final Set<String> _loadedStoreImages = {}; // 프리로딩된 이미지 추적

  List<Store> get stores => _searchQuery.isEmpty ? _stores : _filteredStores;

  void setCurrentStore(Store store) {
    _currentStore = store;
    notifyListeners();
  }

  // 매장의 이미지 URL 가져오기 (캐시 활용)
  List<String> getStoreImages(String storeName) {
    return _imageUrlCache[storeName] ?? [];
  }

  // Firebase에서 매장 목록을 가져오는 메서드
  Future<void> loadStores() async {
    try {
      print('loadStores 시작');
      final snapshot = await _database.ref('stores').get();
      if (!snapshot.exists) {
        print('스토어 데이터 없음');
        return;
      }

      print('Firebase 원본 데이터: ${snapshot.value}');

      final data = snapshot.value as Map<dynamic, dynamic>;
      _stores = data.entries.map((e) {
        print('스토어 파싱 시작: ${e.key}');
        print('스토어 데이터: ${e.value}');
        try {
          final storeData = Map<String, dynamic>.from(e.value as Map);
          final store = Store.fromJson(storeData);

          // 이미지 URL 캐시에 저장
          _imageUrlCache[store.name] = store.imageUrls;

          return store;
        } catch (e, stack) {
          print('스토어 파싱 에러: $e');
          print('스택 트레이스: $stack');
          rethrow;
        }
      }).toList();

      print('파싱 완료된 스토어 수: ${_stores.length}');
      notifyListeners();
    } catch (e) {
      print('스토어 목록 로딩 실패: $e');
      _stores = [];
      notifyListeners();
    }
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

  // 매장 정보 초기화 시 CartService의 재고도 초기화
  void initializeStores(CartService cartService) {
    for (var store in _stores) {
      cartService.initializeStoreStock(store);
    }
  }

  // 특정 매장 조회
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

  Future<void> initializeDailyStock(String storeId) async {
    try {
      print('일일 재고 초기화 시작: $storeId');

      // 날짜 형식을 yyyyMMdd로 변경
      final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');
      print('조회 날짜: $today');

      final snapshot = await _database
          .ref('dailyDiscounts')
          .child(storeId)
          .child(today)
          .get();

      print('Firebase 응답: ${snapshot.value}');

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        _dailyStockMap.clear();

        data.forEach((productId, productData) {
          if (productData is Map) {
            final menuName = productData['menuName']?.toString() ?? '';
            final quantity = productData['quantity'] ?? 0;
            _dailyStockMap[menuName] = quantity;
            print('상품 재고 설정: $menuName -> $quantity');
          }
        });

        print('최종 재고 맵: $_dailyStockMap');
        notifyListeners();
      } else {
        print('재고 데이터 없음');
      }

      // 캐시 초기화
      _availableProductsCache.remove(storeId);
      notifyListeners();
    } catch (e, stackTrace) {
      print('일일 재고 초기화 실패: $e');
      print('스택 트레이스: $stackTrace');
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
        final menuData = _dailyDiscountMap[storeId]!.entries.firstWhere(
              (entry) => entry.value['menuName'] == product.name,
              orElse: () => MapEntry('', {}),
            );

        if (menuData.value.isNotEmpty &&
            menuData.value['discountedRate'] != null &&
            menuData.value['quantity'] != null &&
            menuData.value['quantity'] > 0) {
          final discountRate = (menuData.value['discountedRate'] is int)
              ? (menuData.value['discountedRate'] as int).toDouble()
              : menuData.value['discountedRate'] as double;

          final discountedPrice = (product.price * (1 - discountRate)).round();
          return discountedPrice;
        }
      }
    } catch (e) {
      print('할인가 계산 중 오류 발생: $e');
    }

    return product.discountedPrice;
  }

  // 특정 메뉴의 실제 할인율 가져오기
  double getDiscountRate(String storeId, Product product) {
    final dailyDiscount = getMenuDailyDiscount(storeId, product.name);
    if (dailyDiscount != null && dailyDiscount['discountedRate'] != null) {
      return dailyDiscount['discountedRate'];
    }
    return product.discountRate; // 기본 할인율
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
      print('\n=== 매장 재고 및 할인 정보 로딩 시작 ===');
      print('매장 ID: $storeId');
      print('날짜: $today');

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

            print('메뉴: $menuName');
            print('- 남은 수량: $quantity개');
            print('- 할인율: ${(discountedRate * 100).toStringAsFixed(0)}%');
          }
        });

        // 캐시 초기화
        _availableProductsCache.remove(storeId);

        print('\n=== 매장 전체 통계 ===');
        print('총 재고: ${getStoreTotalStock(storeId)}개');
        print(
            '최소 할인율: ${(getStoreMinimumDiscount(storeId) * 100).toStringAsFixed(0)}%');
        print('===============================\n');

        notifyListeners();
      } else {
        print('매장 재고 데이터 없음: $storeId');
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
}
