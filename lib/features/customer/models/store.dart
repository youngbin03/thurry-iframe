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
  final int discountRate;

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
    required this.discountRate,
  });

  factory Store.fromJson(Map<dynamic, dynamic> json) {
    try {
      return Store(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        address: json['address']?.toString() ?? '',
        closingTime: json['closingTime']?.toString() ?? '',
        openingTime: json['openingTime']?.toString() ?? '',
        remainingItems: (json['remainingItems'] as num?)?.toInt() ?? 0,
        walkingTime: json['walkingTime']?.toString() ?? '0분',
        discountRate: (json['discountRate'] as num?)?.toInt() ?? 0,
        menuImages: (json['menuImages'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        products: (json['menus'] as Map<dynamic, dynamic>?)
                ?.entries
                .map((e) =>
                    Product.fromJson(Map<String, dynamic>.from(e.value as Map)))
                .toList() ??
            [],
      );
    } catch (e) {
      print('Store fromJson 에러: $e');
      return Store(
        name: '',
        address: '',
        closingTime: '',
        openingTime: '',
        remainingItems: 0,
        walkingTime: '0분',
        menuImages: [],
        products: [],
        discountRate: 0,
      );
    }
  }
}
