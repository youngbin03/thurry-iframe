import 'package:Thurry/features/customer/models/product.dart';
import 'package:Thurry/features/customer/models/store.dart';

class CartItem {
  /// 선택한 상품
  final Product product;

  /// 선택한 수량
  final int count;

  /// 상품 선택 여부
  final bool isSelected;

  /// 매장 정보
  final Store store;

  const CartItem({
    required this.product,
    required this.count,
    required this.isSelected,
    required this.store,
  });

  CartItem copyWith({
    Product? product,
    int? count,
    bool? isSelected,
    Store? store,
  }) {
    return CartItem(
      product: product ?? this.product,
      count: count ?? this.count,
      isSelected: isSelected ?? this.isSelected,
      store: store ?? this.store,
    );
  }
}
