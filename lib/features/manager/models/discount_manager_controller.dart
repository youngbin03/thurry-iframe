import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../../customer/models/product.dart';
import '../../customer/models/store.dart';

class DiscountManagerController {
  final String? storeId;
  final List<Product> products;
  Store? store;

  final Map<String, int> dailyStocks = {};
  final Map<String, double> dailyDiscountRates = {};
  double globalDiscountRate = 0.0;
  bool hasChanges = false;

  DiscountManagerController({
    this.storeId,
    this.products = const [],
    this.store,
  });

  Future<void> loadDailyDiscounts() async {
    if (storeId == null) return;

    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final dailyDiscountsRef =
        FirebaseDatabase.instance.ref('dailyDiscounts/$storeId/$today');
    final snapshot = await dailyDiscountsRef.get();

    // 먼저 모든 제품의 기본값을 설정
    for (final product in products) {
      if (product.id.isNotEmpty) {
        dailyStocks[product.id] = product.stock;
        dailyDiscountRates[product.id] = 0.0;
      }
    }

    // Firebase에 저장된 데이터가 있다면 덮어쓰기
    if (snapshot.exists) {
      final data = snapshot.value as Map<dynamic, dynamic>;
      data.forEach((menuId, value) {
        final menuData = value as Map<dynamic, dynamic>;
        dailyStocks[menuId] = menuData['quantity'] ?? 0;
        dailyDiscountRates[menuId] =
            (menuData['discountedRate'] ?? 0.0).toDouble();
      });
    }
  }

  Future<void> saveAllChanges() async {
    if (storeId == null) return;

    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final dailyDiscountUpdates = <String, dynamic>{};
    final dailyDiscountRef =
        FirebaseDatabase.instance.ref('dailyDiscounts/$storeId/$today');

    // ... (기존 _saveAllChanges 메서드의 나머지 내용)
  }

  void updateStock(String productId, int newStock) {
    dailyStocks[productId] = newStock;
    hasChanges = true;
  }

  void updateDiscountRate(String productId, double newRate) {
    dailyDiscountRates[productId] = newRate;
    hasChanges = true;
  }

  // 전체 메뉴 마감 메서드
  void closeAllMenus() {
    for (final product in products) {
      dailyStocks[product.id] = 0;
    }
    hasChanges = true;
  }

  // 전체 할인율 적용 메서드
  void applyGlobalDiscount(double rate) {
    globalDiscountRate = rate;
    for (final product in products) {
      dailyDiscountRates[product.id] = rate;
    }
    hasChanges = true;
  }

  // 변경사항 초기화 메서드
  Future<void> resetChanges() async {
    await loadDailyDiscounts();
    globalDiscountRate = 0.0;
    hasChanges = false;
  }

  // 메뉴 정렬 메서드
  List<Product> getSortedProducts() {
    return List<Product>.from(products)
      ..sort(
          (a, b) => (dailyStocks[b.id] ?? 0).compareTo(dailyStocks[a.id] ?? 0));
  }

  // ... (기타 메서드들)
}
