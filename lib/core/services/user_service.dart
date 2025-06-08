import 'package:firebase_database/firebase_database.dart';

class UserService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  // 사용자 정보 업데이트
  Future<void> updateUserDetails(
      String uid, String name, String phone, String email) async {
    try {
      final userRef = _database.ref("users/$uid");

      // UID 존재 여부 확인 및 업데이트
      final snapshot = await userRef.get();
      if (snapshot.exists) {
        await userRef.update({
          "name": name,
          "phone": phone,
          "email": email,
        });
      }
    } catch (e) {
      print("Error updating user data: $e");
    }
  }

  // 매장 생성
  Future<void> createStore(String uid, String shopname, String address,
      String businessNumber, String? bankName, String accountNumber) async {
    try {
      final storesRef = _database.ref("stores");
      final newStoreRef = storesRef.push();
      final storeId = newStoreRef.key;

      if (storeId != null) {
        await newStoreRef.set({
          "storeName": shopname,
          "address": address,
          "businessNumber": businessNumber,
          "storeImages": [],
          "bankAccount": {
            "bankName": bankName ?? "",
            "accountNumber": accountNumber,
          },
          "closingDiscountTime": "00:00",
          "menu": {},
          "staffs": [uid]
        });
        print("Store created with ID: $storeId");
      }
    } catch (e) {
      print("Error creating store: $e");
    }
  }
}
