class StoreRegistrationState {
  final List<String> storeImagePaths;
  final String name;
  final String address;
  final String openingTime;
  final String closingTime;
  final String discountRate;
  final List<MenuItemData> menuItems;

  StoreRegistrationState({
    this.storeImagePaths = const [],
    this.name = '',
    this.address = '',
    this.openingTime = '',
    this.closingTime = '',
    this.discountRate = '',
    this.menuItems = const [],
  });

  Map<String, dynamic> toJson() => {
        'storeImagePaths': storeImagePaths,
        'name': name,
        'address': address,
        'openingTime': openingTime,
        'closingTime': closingTime,
        'discountRate': discountRate,
        'menuItems': menuItems.map((item) => item.toJson()).toList(),
      };

  factory StoreRegistrationState.fromJson(Map<String, dynamic> json) {
    return StoreRegistrationState(
      storeImagePaths: List<String>.from(json['storeImagePaths'] ?? []),
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      openingTime: json['openingTime'] ?? '',
      closingTime: json['closingTime'] ?? '',
      discountRate: json['discountRate'] ?? '',
      menuItems: (json['menuItems'] as List?)
              ?.map((item) => MenuItemData.fromJson(item))
              .toList() ??
          [],
    );
  }
}

class MenuItemData {
  final String name;
  final String price;
  final String description;
  final String imagePath;

  MenuItemData({
    required this.name,
    required this.price,
    required this.description,
    required this.imagePath,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'description': description,
        'imagePath': imagePath,
      };

  factory MenuItemData.fromJson(Map<String, dynamic> json) => MenuItemData(
        name: json['name'] ?? '',
        price: json['price'] ?? '',
        description: json['description'] ?? '',
        imagePath: json['imagePath'] ?? '',
      );
}
