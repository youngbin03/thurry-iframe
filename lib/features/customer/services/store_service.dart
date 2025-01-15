import 'package:Thurry/features/customer/models/product.dart';
import 'package:flutter/material.dart';
import '../models/store.dart';
import 'cart_service.dart';
import 'package:firebase_database/firebase_database.dart';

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
}
