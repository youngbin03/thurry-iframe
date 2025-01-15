import '../models/product.dart';

class MenuData {
  static const List<Product> menuItems = [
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
      stock: 0,
    ),
  ];

  static Product? getProductByName(String name) {
    try {
      return menuItems.firstWhere((product) => product.name == name);
    } catch (e) {
      return null;
    }
  }
}
