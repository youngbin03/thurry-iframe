import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/cart_item.dart';
import '../models/store.dart';
import '../../../core/services/firebase_auth_service.dart';

class ReservationService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();
  final FirebaseAuthService _authService;

  ReservationService(this._authService);

  Future<void> createReservations({
    required List<CartItem> items,
    required String paymentMethod,
  }) async {
    final userId = _authService.getCurrentUserUid();
    if (userId == null) throw Exception('사용자가 로그인되어 있지 않습니다.');

    // 매장별로 아이템 그룹화
    final itemsByStore = _groupItemsByStore(items);

    // 각 매장별로 예약 생성
    for (final entry in itemsByStore.entries) {
      final store = entry.key;
      final storeItems = entry.value;

      final storeTotal = storeItems.fold(
        0,
        (sum, item) => sum + (item.product.discountedPrice * item.count),
      );

      final now = DateTime.now();
      final pickupTime = now.add(const Duration(minutes: 30)); // 30분 후 픽업

      final newReservationRef = _database.child('reservations').push();
      await newReservationRef.set({
        'userId': userId,
        'storeName': store.name,
        'storeId': store.id,
        'items': storeItems
            .map((item) => {
                  'productName': item.product.name,
                  'quantity': item.count,
                  'price': item.product.discountedPrice,
                })
            .toList(),
        'totalAmount': storeTotal,
        'paymentMethod': paymentMethod,
        'status': 'pending',
        'createdAt': now.toIso8601String(),
        'pickupTime': pickupTime.toIso8601String(),
      });
    }
  }

  Map<Store, List<CartItem>> _groupItemsByStore(List<CartItem> items) {
    final map = <Store, List<CartItem>>{};

    for (final item in items) {
      if (!map.containsKey(item.store)) {
        map[item.store] = [];
      }
      map[item.store]!.add(item);
    }

    return map;
  }

  //@TODO: 예약 내역 조회
  Stream<List<Reservation>> getReservations() {
    final userId = _authService.getCurrentUserUid();
    if (userId == null) throw Exception('사용자가 로그인되어 있지 않습니다.');

    return _database
        .child('reservations')
        .orderByChild('userId')
        .equalTo(userId)
        .onValue
        .map((event) {
      final Map<dynamic, dynamic>? data = event.snapshot.value as Map?;
      if (data == null) return [];

      return data.entries.map((entry) {
        final reservation = entry.value as Map<dynamic, dynamic>;
        return Reservation(
          id: entry.key.toString(),
          userId: reservation['userId']?.toString() ?? '',
          storeName: reservation['storeName']?.toString() ?? '',
          storeId: reservation['storeId']?.toString() ?? '',
          items: ((reservation['items'] ?? []) as List)
              .map((item) => ReservationItem(
                    productName: item['productName']?.toString() ?? '',
                    quantity: (item['quantity'] as num?)?.toInt() ?? 0,
                    price: (item['price'] as num?)?.toInt() ?? 0,
                  ))
              .toList(),
          totalAmount: (reservation['totalAmount'] as num?)?.toInt() ?? 0,
          paymentMethod: reservation['paymentMethod']?.toString() ?? 'card',
          status: reservation['status']?.toString() ?? 'pending',
          createdAt:
              DateTime.tryParse(reservation['createdAt']?.toString() ?? '') ??
                  DateTime.now(),
          pickupTime:
              DateTime.tryParse(reservation['pickupTime']?.toString() ?? '') ??
                  DateTime.now(),
        );
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // 최신순 정렬
    });
  }
}
