import 'package:Thurry/features/customer/models/product.dart';

class Store {
  final String id;
  final String name;
  final String address;
  final String closingTime;
  final String openingTime;
  final int remainingItems;
  final String walkingTime;
  final List<String> menuImages;
  final List<String> imageUrls;
  final List<Product> products;
  final double discountRate;
  final List<String> staffs;
  final int createdAt;
  final int updatedAt;
  final double latitude;
  final double longitude;
  final double? distanceFromUser; //정렬 알고리즘을 위한 유저 기반 거리

  const Store({
    required this.id,
    required this.name,
    required this.address,
    required this.closingTime,
    required this.openingTime,
    required this.remainingItems,
    required this.walkingTime,
    required this.products,
    required this.discountRate,
    this.distanceFromUser,
    this.menuImages = const [],
    this.imageUrls = const [],
    this.staffs = const [],
    this.createdAt = 0,
    this.updatedAt = 0,
    this.latitude = 0.0,
    this.longitude = 0.0,
  });

  int get totalRemainingStock {
    return products.fold(0, (sum, product) => sum + product.stock);
  }

  Store copyWith(
      {String? walkingTime,
      double? latitude,
      double? longitude,
      List<Product>? products,
      double? distanceFromUser}) {
    return Store(
      id: id,
      name: name,
      address: address,
      closingTime: closingTime,
      openingTime: openingTime,
      remainingItems: remainingItems,
      walkingTime: walkingTime ?? this.walkingTime,
      products: products ?? this.products,
      discountRate: discountRate,
      menuImages: menuImages,
      imageUrls: imageUrls,
      staffs: staffs,
      createdAt: createdAt,
      updatedAt: updatedAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distanceFromUser: distanceFromUser ?? distanceFromUser,
      //받아온 거리정보가 없으면 null
    );
  }

  factory Store.fromJson(Map<dynamic, dynamic> json) {
    print(
        '🔍 [Store] fromJson 시작 - 매장명: ${json['name']}, 전체 데이터 키: ${json.keys.toList()}');

    // products 파싱
    List<Product> products = [];
    List<String> menuImages = [];

    if (json['menus'] != null) {
      print('🔍 [Store] menus 데이터 존재: ${json['menus'].runtimeType}');
      try {
        final menusData = json['menus'] as Map<dynamic, dynamic>;
        print('🔍 [Store] 메뉴 개수: ${menusData.length}');
        products = menusData.entries.map((e) {
          print('🔍 [Store] 메뉴 파싱: ${e.key} - ${e.value.runtimeType}');
          final menuData = Map<String, dynamic>.from(e.value as Map);
          final product = Product.fromJson(menuData);
          print('🟢 [Store] 메뉴 파싱 성공: ${product.name}');
          if (product.imageUrl.isNotEmpty) {
            menuImages.add(product.imageUrl);
          }
          return product;
        }).toList();
        print('🟢 [Store] 총 메뉴 파싱 완료: ${products.length}개');
      } catch (e) {
        print('🔴 [Store] 메뉴 파싱 실패: $e');
        products = [];
      }
    } else {
      print('🔍 [Store] menus 데이터 없음');
    }

    // staffs 파싱 새로운 방식
    List<String> staffs = const [];
    try {
      if (json['staffs'] != null) {
        //print('staffs 원본 데이터: ${json['staffs']}');
        if (json['staffs'] is Map) {
          final Map<dynamic, dynamic> staffsMap = json['staffs'];
          staffs = staffsMap.values.map((e) => e.toString()).toList();
        } else if (json['staffs'] is List) {
          final List<dynamic> staffsList = json['staffs'];
          staffs = List<String>.from(staffsList.map((e) => e.toString()));
        } else {
          staffs = [json['staffs'].toString()];
        }
        //print('변환된 staffs: $staffs');
      }
    } catch (e, stackTrace) {
      print('staffs 파싱 에러 발생: $e');
      print('스택 트레이스: $stackTrace');
      staffs = const [];
    }

    // imageUrls 파싱 추가
    List<String> imageUrls = [];
    if (json['imageUrls'] != null) {
      //print('imageUrls 데이터: ${json['imageUrls']}');
      final rawImageUrls = json['imageUrls'] as List;
      imageUrls = rawImageUrls.map((url) => url.toString()).toList();
      //print('파싱된 imageUrls: $imageUrls');
    }

    double lat = 0.0;
    double lng = 0.0;

    if (json['latitude'] != null) {
      lat = (json['latitude'] as num).toDouble();
    }
    if (json['longitude'] != null) {
      lng = (json['longitude'] as num).toDouble();
    }

    final store = Store(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        address: json['address']?.toString() ?? '',
        closingTime: json['closingTime']?.toString() ?? '',
        openingTime: json['openingTime']?.toString() ?? '',
        remainingItems: products.fold(0, (sum, product) => sum + product.stock),
        walkingTime: json['walkingTime']?.toString() ?? '0분',
        products: products,
        menuImages: menuImages,
        imageUrls: imageUrls,
        discountRate: (json['discountRate'] as num?)?.toDouble() ?? 0.0,
        staffs: staffs,
        createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
        updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
        latitude: lat,
        longitude: lng);

    print(
        '🟢 [Store] fromJson 완료 - 매장: ${store.name}, 메뉴 수: ${store.products.length}, 재고: ${store.remainingItems}');
    return store;
  }
}
