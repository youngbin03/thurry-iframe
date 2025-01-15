import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/cart_item.dart';
import '../models/store.dart';
import '../../../core/services/firebase_auth_service.dart';

class ReservationService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();
  final FirebaseAuthService _authService;

  ReservationService(this._authService);

  // 매장별 마지막 예약번호를 가져오는 함수
  Future<int> _getLastReservationNumber(String storeId) async {
    try {
      final snapshot = await _database
          .child('reservations')
          .orderByChild('storeId')
          .equalTo(storeId)
          .get();

      if (!snapshot.exists) return 0;

      final reservations = snapshot.value as Map<dynamic, dynamic>;
      int maxNumber = 0;

      reservations.forEach((_, value) {
        final reservation = value as Map<dynamic, dynamic>;
        final numStr = reservation['reservationNum']?.toString() ?? '0';
        final num = int.tryParse(numStr) ?? 0;
        if (num > maxNumber) maxNumber = num;
      });

      return maxNumber;
    } catch (e) {
      print('마지막 예약번호 조회 실패: $e');
      return 0;
    }
  }

  Future<void> createReservations({
    required List<CartItem> items,
    required String paymentMethod,
  }) async {
    final userId = _authService.getCurrentUserUid();
    if (userId == null) throw Exception('사용자가 로그인되어 있지 않습니다.');

    final itemsByStore = _groupItemsByStore(items);

    for (final entry in itemsByStore.entries) {
      final store = entry.key;
      final storeItems = entry.value;

      // 해당 매장의 마지막 예약번호 조회
      final lastNumber = await _getLastReservationNumber(store.id);
      final newNumber = lastNumber + 1;

      // 3자리 형식으로 변환 (1 -> '001')
      final reservationNum = newNumber.toString().padLeft(3, '0');

      final storeTotal = storeItems.fold(
        0,
        (sum, item) => sum + (item.product.discountedPrice * item.count),
      );

      final now = DateTime.now();
      final pickupTime = now.add(const Duration(minutes: 30));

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
                  'imageUrl': item.product.imageUrl,
                })
            .toList(),
        'totalAmount': storeTotal,
        'paymentMethod': paymentMethod,
        'status': 'pending',
        'createdAt': now.toIso8601String(),
        'pickupTime': pickupTime.toIso8601String(),
        'reservationNum': reservationNum,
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
          id: entry.key,
          userId: reservation['userId'] ?? '',
          storeName: reservation['storeName'] ?? '',
          storeId: reservation['storeId'] ?? '',
          items: ((reservation['items'] ?? []) as List).map((item) {
            final itemMap = item as Map<dynamic, dynamic>;
            return ReservationItem(
              productName: itemMap['productName'] ?? '',
              quantity: itemMap['quantity'] ?? 0,
              price: itemMap['price'] ?? 0,
              imageUrl: itemMap['imageUrl'] ?? '',
            );
          }).toList(),
          totalAmount: reservation['totalAmount'] ?? 0,
          paymentMethod: reservation['paymentMethod'] ?? 'card',
          status: reservation['status'] ?? 'pending',
          createdAt: DateTime.tryParse(reservation['createdAt'] ?? '') ??
              DateTime.now(),
          pickupTime: DateTime.tryParse(reservation['pickupTime'] ?? '') ??
              DateTime.now(),
          reservationNum: reservation['reservationNum']?.toString() ?? '',
        );
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Future<void> cancelReservation(String reservationId) async {
    try {
      await _database
          .child('reservations')
          .child(reservationId)
          .update({'status': 'cancelled'});
    } catch (e) {
      print('예약 취소 실패: $e');
      throw Exception('예약 취소에 실패했습니다.');
    }
  }
}
