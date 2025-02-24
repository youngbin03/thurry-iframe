import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../customer/models/product.dart';

class ManagerRegistrationModel extends ChangeNotifier {
  static const String REGISTRATION_KEY = 'manager_registration_data';

  // 매니저 정보
  String name = '';
  String phone = '';
  String email = '';
  String businessNumber = '';
  String bankName = '';
  String accountNumber = '';
  bool serviceAgreement = false;
  bool personalInfo = false;
  bool thirdPartyInfo = false;
  bool marketingAgreement = false;

  // 매장 정보
  String storeName = '';
  String storeAddress = '';
  String openingTime = '';
  String closingTime = '';
  String discountRate = '';
  List<String> storeImagePaths = [];
  List<Product> menuItems = [];

  bool get isManagerInfoComplete {
    return name.isNotEmpty &&
        phone.isNotEmpty &&
        email.isNotEmpty &&
        businessNumber.isNotEmpty &&
        bankName.isNotEmpty &&
        accountNumber.isNotEmpty &&
        serviceAgreement &&
        personalInfo &&
        thirdPartyInfo;
  }

  bool get isStoreInfoComplete {
    return storeName.isNotEmpty &&
        storeAddress.isNotEmpty &&
        openingTime.isNotEmpty &&
        closingTime.isNotEmpty &&
        discountRate.isNotEmpty &&
        storeImagePaths.isNotEmpty;
  }

  Future<void> saveState() async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'managerInfo': {
        'name': name,
        'phone': phone,
        'email': email,
        'businessNumber': businessNumber,
        'bankName': bankName,
        'accountNumber': accountNumber,
        'agreements': {
          'service': serviceAgreement,
          'personal': personalInfo,
          'thirdParty': thirdPartyInfo,
          'marketing': marketingAgreement,
        },
      },
      'storeInfo': {
        'name': storeName,
        'address': storeAddress,
        'openingTime': openingTime,
        'closingTime': closingTime,
        'discountRate': discountRate,
        'imagePaths': storeImagePaths,
        'menuItems': menuItems
            .map((item) => {
                  'name': item.name,
                  'price': item.price,
                  'description': item.description,
                  'imageUrl': item.imageUrl,
                  'stock': item.stock,
                  'discountRate': item.discountRate,
                })
            .toList(),
      },
    };

    await prefs.setString(REGISTRATION_KEY, jsonEncode(data));
  }

  Future<void> loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString(REGISTRATION_KEY);

    if (savedData != null) {
      final data = jsonDecode(savedData);

      // 매니저 정보 복원
      final managerInfo = data['managerInfo'];
      name = managerInfo['name'] ?? '';
      phone = managerInfo['phone'] ?? '';
      email = managerInfo['email'] ?? '';
      businessNumber = managerInfo['businessNumber'] ?? '';
      bankName = managerInfo['bankName'] ?? '';
      accountNumber = managerInfo['accountNumber'] ?? '';

      final agreements = managerInfo['agreements'];
      serviceAgreement = agreements['service'] ?? false;
      personalInfo = agreements['personal'] ?? false;
      thirdPartyInfo = agreements['thirdParty'] ?? false;
      marketingAgreement = agreements['marketing'] ?? false;

      // 매장 정보 복원
      final storeInfo = data['storeInfo'];
      storeName = storeInfo['name'] ?? '';
      storeAddress = storeInfo['address'] ?? '';
      openingTime = storeInfo['openingTime'] ?? '';
      closingTime = storeInfo['closingTime'] ?? '';
      discountRate = storeInfo['discountRate'] ?? '';
      storeImagePaths = List<String>.from(storeInfo['imagePaths'] ?? []);

      menuItems = (storeInfo['menuItems'] as List?)
              ?.map((item) => Product(
                    name: item['name'],
                    price: item['price'],
                    description: item['description'],
                    imageUrl: item['imageUrl'],
                    stock: item['stock'],
                    discountRate: item['discountRate'],
                  ))
              .toList() ??
          [];

      notifyListeners();
    }
  }

  Future<void> clearState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(REGISTRATION_KEY);

    // 모든 필드 초기화
    name = '';
    phone = '';
    email = '';
    businessNumber = '';
    bankName = '';
    accountNumber = '';
    serviceAgreement = false;
    personalInfo = false;
    thirdPartyInfo = false;
    marketingAgreement = false;

    storeName = '';
    storeAddress = '';
    openingTime = '';
    closingTime = '';
    discountRate = '';
    storeImagePaths = [];
    menuItems = [];

    notifyListeners();
  }

  void updateManagerInfo({
    String? name,
    String? phone,
    String? email,
    String? businessNumber,
    String? bankName,
    String? accountNumber,
    bool? serviceAgreement,
    bool? personalInfo,
    bool? thirdPartyInfo,
    bool? marketingAgreement,
  }) {
    if (name != null) this.name = name;
    if (phone != null) this.phone = phone;
    if (email != null) this.email = email;
    if (businessNumber != null) this.businessNumber = businessNumber;
    if (bankName != null) this.bankName = bankName;
    if (accountNumber != null) this.accountNumber = accountNumber;
    if (serviceAgreement != null) this.serviceAgreement = serviceAgreement;
    if (personalInfo != null) this.personalInfo = personalInfo;
    if (thirdPartyInfo != null) this.thirdPartyInfo = thirdPartyInfo;
    if (marketingAgreement != null)
      this.marketingAgreement = marketingAgreement;

    saveState();
    notifyListeners();
  }

  void updateStoreInfo({
    String? name,
    String? address,
    String? openingTime,
    String? closingTime,
    String? discountRate,
    List<String>? imagePaths,
    List<Product>? menuItems,
  }) {
    if (name != null) this.storeName = name;
    if (address != null) this.storeAddress = address;
    if (openingTime != null) this.openingTime = openingTime;
    if (closingTime != null) this.closingTime = closingTime;
    if (discountRate != null) this.discountRate = discountRate;
    if (imagePaths != null) this.storeImagePaths = imagePaths;
    if (menuItems != null) this.menuItems = menuItems;

    saveState();
    notifyListeners();
  }

  Future<void> loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString(REGISTRATION_KEY);

    if (savedData != null) {
      final data = json.decode(savedData);
      name = data['name'] ?? '';
      phone = data['phone'] ?? '';
      email = data['email'] ?? '';
      businessNumber = data['businessNumber'] ?? '';
      bankName = data['bankName'] ?? '';
      accountNumber = data['accountNumber'] ?? '';
      storeName = data['storeName'] ?? '';
      storeAddress = data['storeAddress'] ?? '';
      openingTime = data['openingTime'] ?? '';
      closingTime = data['closingTime'] ?? '';
      discountRate = data['discountRate'] ?? '';
      storeImagePaths = List<String>.from(data['storeImagePaths'] ?? []);
      menuItems = (data['menuItems'] as List?)
              ?.map((item) => Product.fromJson(item))
              .toList() ??
          [];
    }
    notifyListeners();
  }
}
