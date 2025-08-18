import 'package:cloud_firestore/cloud_firestore.dart';

class Reservation {
  final String id;
  final String userId;
  final String storeName;
  final String storeId;
  final List<ReservationItem> items;
  final int totalAmount;
  final String paymentMethod;
  final String status;
  final DateTime createdAt;
  final DateTime pickupTime;
  final String reservationNum;
  final String? paymentKey;
  final String? autoRefundReason; // 자동 환불 사유
  final List<String>? unavailableMenus; // 품절된 메뉴 목록
  final DateTime? autoRefundedAt; // 자동 환불 시간

  const Reservation({
    this.id = '',
    required this.userId,
    required this.storeName,
    required this.storeId,
    required this.items,
    required this.totalAmount,
    required this.paymentMethod,
    this.status = 'pending',
    required this.createdAt,
    required this.pickupTime,
    required this.reservationNum,
    this.paymentKey, // 추가
    this.autoRefundReason,
    this.unavailableMenus,
    this.autoRefundedAt,
  });

  factory Reservation.fromJson(Map<String, dynamic> json) {
    return Reservation(
      id: json['id'] as String,
      userId: json['userId'] as String,
      storeName: json['storeName'] as String,
      storeId: json['storeId'] as String,
      items: (json['items'] as List)
          .map((item) => ReservationItem.fromJson(item))
          .toList(),
      totalAmount: json['totalAmount'] as int,
      paymentMethod: json['paymentMethod'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      pickupTime: DateTime.parse(json['pickupTime'] as String),
      reservationNum: json['reservationNum'] as String,
      paymentKey: json['paymentKey'] as String?,
      autoRefundReason: json['autoRefundReason'] as String?,
      unavailableMenus: (json['unavailableMenus'] as List?)?.cast<String>(),
      autoRefundedAt: json['autoRefundedAt'] != null
          ? DateTime.parse(json['autoRefundedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'storeName': storeName,
      'storeId': storeId,
      'items': items.map((item) => item.toJson()).toList(),
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'pickupTime': pickupTime.toIso8601String(),
      'reservationNum': reservationNum,
    };
  }

  static Reservation fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    data['id'] = doc.id;
    return Reservation.fromJson(data);
  }
}

class ReservationItem {
  final String productName;
  final int quantity;
  final int price;
  final String imageUrl;

  const ReservationItem({
    required this.productName,
    required this.quantity,
    required this.price,
    required this.imageUrl,
  });

  factory ReservationItem.fromJson(Map<String, dynamic> json) {
    return ReservationItem(
      productName: json['productName'] as String,
      quantity: json['quantity'] as int,
      price: json['price'] as int,
      imageUrl: json['imageUrl'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productName': productName,
      'quantity': quantity,
      'price': price,
      'imageUrl': imageUrl,
    };
  }
}
