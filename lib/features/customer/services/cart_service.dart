import 'package:Thurry/features/customer/services/payment_service.dart';
import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../models/store.dart';
import '../util/immutable_helper.dart';
import 'store_service.dart';
import 'reservation_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CartService with ChangeNotifier {
  List<CartItem> cartItemList = const [];
  late StoreService _storeService;
  final Map<String, int> _stockMap = {};

  CartService();

  void initialize(StoreService storeService) {
    _storeService = storeService;
  }

  // 로그인 상태 확인
  bool _isUserLoggedIn() {
    return FirebaseAuth.instance.currentUser != null;
  }

  List<CartItem> get selectedCartItemList {
    return cartItemList
        .where((cartItem) => cartItem.isSelected)
        .toList()
        .toImmutable();
  }

  void setInitialStock(String productName, int stock) {
    _stockMap[productName] = stock;
    notifyListeners();
  }

  int getStock(String productName) {
    // Firebase에서 가져온 현재 실제 재고
    final dailyStock = _storeService.getDailyStock(productName);

    // 장바구니에 있는 동일 상품의 총 수량 계산
    final cartQuantity = cartItemList
        .where((item) => item.product.name == productName)
        .fold(0, (sum, item) => sum + item.count);

    // 실제 사용 가능한 재고 반환
    return dailyStock - cartQuantity;
  }

  void _updateStock(String productName, int quantityDiff) {
    notifyListeners();
  }

  void add(CartItem newCartItem) {
    // 로그인 확인
    if (!_isUserLoggedIn()) {
      throw Exception('로그인이 필요합니다');
    }

    final currentStock = getStock(newCartItem.product.name) + newCartItem.count;
    if (currentStock >= newCartItem.count) {
      cartItemList = [...cartItemList, newCartItem].toImmutable();
      notifyListeners();
    }
  }

  void update(int selectedIndex, CartItem newCartItem) {
    // 로그인 확인 (수량 변경 시에만)
    final oldCartItem = cartItemList[selectedIndex];
    if (oldCartItem.count != newCartItem.count && !_isUserLoggedIn()) {
      throw Exception('로그인이 필요합니다');
    }

    final quantityDiff = newCartItem.count - oldCartItem.count;

    // isSelected만 변경되는 경우는 재고 체크를 하지 않음
    if (oldCartItem.count == newCartItem.count) {
      cartItemList = cartItemList
          .asMap()
          .entries
          .map(
              (entry) => entry.key == selectedIndex ? newCartItem : entry.value)
          .toList()
          .toImmutable();
      notifyListeners();
      return;
    }

    final currentStock = getStock(newCartItem.product.name) + oldCartItem.count;
    if (currentStock >= newCartItem.count) {
      cartItemList = cartItemList
          .asMap()
          .entries
          .map(
              (entry) => entry.key == selectedIndex ? newCartItem : entry.value)
          .toList()
          .toImmutable();
      notifyListeners();
    }
  }

  void delete(List<CartItem> deleteList) {
    cartItemList = cartItemList
        .where((cartItem) => !deleteList.contains(cartItem))
        .toList()
        .toImmutable();
    notifyListeners();
  }

  int get totalQuantity =>
      cartItemList.fold(0, (sum, item) => sum + item.count);

  int get totalAmount {
    return cartItemList.fold(
      0,
      (sum, item) {
        final storeId = item.store.id;
        final productName = item.product.name;
        final discountRate =
            _storeService.getDiscountRate(storeId, item.product);
        final discountedPrice =
            (item.product.price * (1 - discountRate)).round();
        return sum + (discountedPrice * item.count);
      },
    );
  }

  int get selectedTotalAmount {
    return selectedCartItemList.fold(
      0,
      (sum, item) {
        final storeId = item.store.id;
        final discountedPrice =
            _storeService.getDiscountedPrice(storeId, item.product);
        return sum + (discountedPrice * item.count);
      },
    );
  }

  int get totalOriginalAmount => cartItemList.fold(
        0,
        (sum, item) => sum + (item.product.price * item.count),
      );

  int get selectedTotalOriginalAmount => selectedCartItemList.fold(
        0,
        (sum, item) => sum + (item.product.price * item.count),
      );

  void addOrUpdateProduct(String productName, int quantity, Store store) {
    // 로그인 확인
    if (!_isUserLoggedIn()) {
      throw Exception('로그인이 필요합니다');
    }

    final product = store.products.firstWhere(
      (p) => p.name == productName,
      orElse: () => Product(
        name: productName,
        price: 0,
        stock: 0,
        imageUrl: '',
        description: '',
      ),
    );

    final existingItemIndex = cartItemList.indexWhere(
      (item) => item.product.name == productName && item.store.id == store.id,
    );

    final currentStock = getStock(productName);
    final existingItem =
        existingItemIndex != -1 ? cartItemList[existingItemIndex] : null;

    if (existingItem != null) {
      if (quantity <= currentStock + existingItem.count) {
        update(
          existingItemIndex,
          CartItem(
            product: product,
            count: quantity,
            isSelected: true,
            store: store,
          ),
        );
      }
    } else {
      if (quantity <= currentStock) {
        add(
          CartItem(
            product: product,
            count: quantity,
            isSelected: true,
            store: store,
          ),
        );
      }
    }
  }

  CartItem getCartItem(String productName) {
    return cartItemList.firstWhere(
      (item) => item.product.name == productName,
      orElse: () {
        final product = _storeService.findProductByName(productName);
        return CartItem(
          product: product ??
              Product(
                name: productName,
                price: 0,
                stock: 0,
                imageUrl: 'assets/images/menu_image.png',
                description: '',
              ),
          count: 0,
          isSelected: true,
          store: _storeService.currentStore ?? _storeService.stores.first,
        );
      },
    );
  }

  void initializeStoreStock(Store store) {
    for (var product in store.products) {
      if (!_stockMap.containsKey(product.name)) {
        _stockMap[product.name] = product.stock;
      }
    }
    notifyListeners();
  }

  int getStoreRemainingItems(Store store) {
    return store.products.fold(
      0,
      (sum, product) => sum + getStock(product.name),
    );
  }

  void clear() {
    cartItemList = const [];
    _stockMap.clear();
    notifyListeners();
  }

  Future<bool> processPayment(
    ReservationService reservationService,
    String paymentKey,
    String orderId,
    int amount,
  ) async {
    final verifyResult =
        await PaymentService().verifyPayment(paymentKey: paymentKey);

    if (!verifyResult.isSuccess) {
      print("❌ 결제 검증 실패: 예약 생성 중단");
      return false;
    }

    try {
      // 결제 방법 감지 - paymentKey의 접두사로 판단
      String paymentMethod = "unknown";
      if (paymentKey.startsWith("ap")) {
        paymentMethod = "kakaopay";
      } else if (paymentKey.startsWith("tosspay")) {
        paymentMethod = "tosspay";
      } else if (paymentKey.startsWith("visa") ||
          paymentKey.startsWith("card")) {
        paymentMethod = "card";
      }

      // 선택된 아이템으로 바로 예약 생성
      await reservationService.createReservations(
        items: selectedCartItemList,
        paymentKey: paymentKey,
      );

      // 장바구니 비우기
      clear();

      // 무조건 true 반환하여 결제 성공 처리
      return true;
    } catch (e) {
      // 게스트 모드에서 로그인 필요 오류가 발생한 경우
      if (e.toString().contains('로그인이 필요합니다')) {
        // false를 반환하여 호출자에게 로그인 필요 상태임을 알림
        rethrow; // 오류를 그대로 전파하여 메시지 유지
      }

      // 다른 오류의 경우 처리
      print('예약 처리 실패: $e');
      return true;
    }
  }

  /// 장바구니 아이템들의 재고 상태를 확인
  /// 반환값: {상품명: 부족한 수량} 형태의 맵. 빈 맵이면 모든 상품이 구매 가능
  Map<String, int> checkStockAvailability() {
    Map<String, int> insufficientItems = {};

    for (var item in cartItemList) {
      final currentStock = _storeService.getDailyStock(item.product.name);
      if (currentStock < item.count) {
        insufficientItems[item.product.name] = item.count - currentStock;
      }
    }

    return insufficientItems;
  }

  /// 선택된 장바구니 아이템들의 재고 상태를 확인
  Map<String, int> checkSelectedStockAvailability() {
    Map<String, int> insufficientItems = {};

    for (var item in selectedCartItemList) {
      final currentStock = _storeService.getDailyStock(item.product.name);
      if (currentStock < item.count) {
        insufficientItems[item.product.name] = item.count - currentStock;
      }
    }

    return insufficientItems;
  }

  /// 장바구니 아이템들의 재고를 확인하고 자동으로 조정
  /// 반환값: 수정된 아이템 목록 (수량이 조정되거나 제거된 아이템들)
  List<CartItem> adjustCartItemsToStock() {
    List<CartItem> adjustedItems = [];
    List<CartItem> newCartItemList = [];

    // 재고 정보 그룹화: 상품명 -> 실제 재고
    final Map<String, int> realStockMap = {};

    // 1. 먼저 모든 상품의 현재 실제 재고 저장
    for (var item in cartItemList) {
      final productName = item.product.name;
      if (!realStockMap.containsKey(productName)) {
        realStockMap[productName] = _storeService.getDailyStock(productName);
      }
    }

    // 2. 장바구니 아이템 처리 (동일 상품의 재고 합산 고려)
    Map<String, int> usedStockMap = {}; // 이미 사용된 재고 추적

    for (var item in cartItemList) {
      final productName = item.product.name;
      final totalStock = realStockMap[productName] ?? 0;
      final usedStock = usedStockMap[productName] ?? 0;
      final availableStock = totalStock - usedStock;

      if (availableStock <= 0) {
        // 재고가 없는 경우 아이템 제거
        adjustedItems.add(item);
      } else if (availableStock < item.count) {
        // 재고가 부족한 경우 수량 조정
        final adjustedItem = item.copyWith(count: availableStock);
        newCartItemList.add(adjustedItem);
        adjustedItems.add(item);

        // 사용된 재고 업데이트
        usedStockMap[productName] = (usedStock + availableStock);
      } else {
        // 재고가 충분한 경우 그대로 유지
        newCartItemList.add(item);

        // 사용된 재고 업데이트
        usedStockMap[productName] = (usedStock + item.count);
      }
    }

    if (adjustedItems.isNotEmpty) {
      cartItemList = newCartItemList.toImmutable();
      notifyListeners();
    }

    return adjustedItems;
  }

  /// 매장 재고 정보 새로고침
  Future<void> refreshStockInfo() async {
    // 장바구니에 있는 모든 매장의 고유 ID 목록 추출
    final Set<String> storeIds =
        cartItemList.map((item) => item.store.id).toSet();

    // 각 매장별로 재고 정보 새로고침
    for (final storeId in storeIds) {
      await _storeService.loadStoreDailyStock(storeId);
    }
  }
}
