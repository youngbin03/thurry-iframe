import 'package:Thurry/features/customer/models/product.dart';

class Store {
  final String id;
  final String name;
  final String address;
  final String closingTime;
  final int remainingItems;
  final String walkingTime;
  final List<String> menuImages;
  final List<Product> products;
  final String openingTime;
  const Store({
    this.id = '',
    required this.name,
    required this.address,
    required this.closingTime,
    required this.remainingItems,
    required this.walkingTime,
    required this.menuImages,
    required this.products,
    required this.openingTime,
  });
}
