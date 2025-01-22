class Product {
  final String id;
  final String name;
  final int price;
  final double discountRate;
  final String description;
  final String imageUrl;
  final int stock;

  const Product({
    this.id = '',
    required this.name,
    required this.price,
    this.discountRate = 0.0,
    required this.description,
    required this.imageUrl,
    required this.stock,
  });

  // JSON에서 Product 객체로 변환
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String? ?? '',
      name: json['name'] as String,
      price: json['price'] as int,
      discountRate: (json['discountRate'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] as String,
      imageUrl: json['imageUrl'] as String,
      stock: json['stock'] as int,
    );
  }

  // Product 객체를 JSON으로 변환
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'discountRate': discountRate,
      'description': description,
      'imageUrl': imageUrl,
      'stock': stock,
    };
  }

  // 할인된 가격 계산
  int getDiscountedPrice(double externalDiscountRate) {
    return (price * (1 - externalDiscountRate)).round();
  }

  // copyWith 메서드
  Product copyWith({
    String? name,
    int? price,
    double? discountRate,
    String? description,
    String? imageUrl,
    int? stock,
  }) {
    return Product(
      name: name ?? this.name,
      price: price ?? this.price,
      discountRate: discountRate ?? this.discountRate,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      stock: stock ?? this.stock,
    );
  }
}
