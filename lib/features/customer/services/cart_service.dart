import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../models/store.dart';
import '../util/immutable_helper.dart';
import 'store_service.dart';

class CartService with ChangeNotifier {
  List<CartItem> cartItemList = const [];
  late StoreService _storeService;
  Map<String, int> _stockMap = {};

  CartService();

  void initialize(StoreService storeService) {
    _storeService = storeService;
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
    return _stockMap[productName] ?? 0;
  }

  void _updateStock(String productName, int quantityDiff) {
    if (_stockMap.containsKey(productName)) {
      _stockMap[productName] = _stockMap[productName]! - quantityDiff;
      notifyListeners();
    }
  }

  void add(CartItem newCartItem) {
    if (getStock(newCartItem.product.name) >= newCartItem.count) {
      cartItemList = [...cartItemList, newCartItem].toImmutable();
      _updateStock(newCartItem.product.name, newCartItem.count);
      notifyListeners();
    }
  }

  void update(int selectedIndex, CartItem newCartItem) {
    final oldCartItem = cartItemList[selectedIndex];
    final quantityDiff = newCartItem.count - oldCartItem.count;
    final currentStock = getStock(newCartItem.product.name);

    if (currentStock >= quantityDiff) {
      cartItemList = cartItemList
          .asMap()
          .entries
          .map(
              (entry) => entry.key == selectedIndex ? newCartItem : entry.value)
          .toList()
          .toImmutable();

      _updateStock(newCartItem.product.name, quantityDiff);
      notifyListeners();
    }
  }

  void delete(List<CartItem> deleteList) {
    for (var item in deleteList) {
      _updateStock(item.product.name, -item.count); // 재고 원복
    }

    cartItemList = cartItemList
        .where((cartItem) => !deleteList.contains(cartItem))
        .toList()
        .toImmutable();
    notifyListeners();
  }

  int get totalQuantity =>
      cartItemList.fold(0, (sum, item) => sum + item.count);

  int get totalAmount => cartItemList.fold(
        0,
        (sum, item) => sum + (item.product.discountedPrice * item.count),
      );

  int get selectedTotalAmount => selectedCartItemList.fold(
        0,
        (sum, item) => sum + (item.product.discountedPrice * item.count),
      );

  int get totalOriginalAmount => cartItemList.fold(
        0,
        (sum, item) => sum + (item.product.price * item.count),
      );

  int get selectedTotalOriginalAmount => selectedCartItemList.fold(
        0,
        (sum, item) => sum + (item.product.price * item.count),
      );

  void addOrUpdateProduct(String productName, int quantity) {
    final product = _storeService.findProductByName(productName);
    if (product == null) return;

    final existingItemIndex = cartItemList.indexWhere(
      (item) => item.product.name == productName,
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
            store: _storeService.currentStore ?? _storeService.stores.first,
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
            store: _storeService.currentStore ?? _storeService.stores.first,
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
}
