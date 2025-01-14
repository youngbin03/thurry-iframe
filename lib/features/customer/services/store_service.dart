import 'package:Thurry/features/customer/models/product.dart';
import 'package:flutter/material.dart';
import '../models/store.dart';
import 'cart_service.dart';
import 'package:firebase_database/firebase_database.dart';

class StoreService with ChangeNotifier {
  Store? _currentStore;
  Store? get currentStore => _currentStore;

  void setCurrentStore(Store store) {
    _currentStore = store;
    notifyListeners();
  }

  final List<Store> _stores = [
    Store(
      id: 'store1',
      name: '파리바게트 강남역점',
      address: '서울특별시 강남구 강남대로 396',
      openingTime: '20:00',
      closingTime: '21:00',
      remainingItems: 8,
      walkingTime: '도보 5분',
      discountRate: 30,
      menuImages: [
        'assets/images/menu_image.png',
        'assets/images/menu_image2.png'
      ],
      products: [
        Product(
          name: '크로와상',
          price: 2500,
          discountRate: 0.3,
          description: '바삭한 프랑스식 크로와상',
          imageUrl: 'assets/images/menu_image.png',
          stock: 8,
        ),
        Product(
          name: '초코 머핀',
          price: 3500,
          discountRate: 0.4,
          description: '달콤한 초코칩 머핀',
          imageUrl: 'assets/images/menu_image2.png',
          stock: 3,
        ),
        Product(
          name: '바질 치아바타',
          price: 4200,
          discountRate: 0.4,
          description: '바질향이 가득한 이탈리안 치아바타',
          imageUrl: 'assets/images/menu_image3.png',
          stock: 4,
        ),
        Product(
          name: '딸기 케이크',
          price: 3800,
          discountRate: 0.3,
          description: '신선한 딸기가 가득한 케이크',
          imageUrl: 'assets/images/menu_image4.png',
          stock: 6,
        ),
        // ... 더 많은 제품들
      ],
    ),
    Store(
      id: 'store2',
      name: '한양 베이커리',
      address: '서울시 성동구 왕십리로 220 HIT 1층',
      openingTime: '18:00',
      closingTime: '20:00',
      remainingItems: 12,
      walkingTime: '도보 3분',
      discountRate: 30,
      menuImages: [
        'assets/images/menu_image3.png',
        'assets/images/menu_image4.png'
      ],
      products: [
        Product(
          name: '치즈 케이크',
          price: 4500,
          discountRate: 0.2,
          description: '부드러운 뉴욕 치즈케이크',
          imageUrl: 'assets/images/menu_image3.png',
          stock: 5,
        ),
        Product(
          name: '딸기 타르트',
          price: 5000,
          discountRate: 0.25,
          description: '신선한 딸기가 가득한 타르트',
          imageUrl: 'assets/images/menu_image4.png',
          stock: 4,
        ),
        Product(
          name: '초코 브라우니',
          price: 3800,
          discountRate: 0.3,
          description: '진한 초콜릿의 달콤함이 가득한 브라우니',
          imageUrl: 'assets/images/menu_image.png',
          stock: 6,
        ),
        Product(
          name: '소보로 빵',
          price: 2000,
          discountRate: 0.2,
          description: '바삭한 소보로가 듬뿍 올라간 달콤한 빵',
          imageUrl: 'assets/images/menu_image2.png',
          stock: 8,
        ),
      ],
    ),
    // 더 많은 매장 데이터 추가
  ];

  List<Store> _filteredStores = [];
  String _searchQuery = '';

  List<Store> get stores => _searchQuery.isEmpty ? _stores : _filteredStores;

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

  Future<void> updateStore(String storeId, Map<String, dynamic> updates) async {
    // ... 업데이트 로직 ...
    notifyListeners(); // 상태 변경 시 알림
  }

  final _database = FirebaseDatabase.instance;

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
      final snapshot =
          await FirebaseDatabase.instance.ref('users/$userId').get();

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
