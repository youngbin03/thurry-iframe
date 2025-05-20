import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:Thurry/widgets/notification.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/store.dart';
import '../../../core/services/firebase_auth_service.dart';
import 'dart:math';
import '../services/store_service.dart';

class ReservationService extends ChangeNotifier {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();
  final FirebaseAuthService _authService;
  final StoreService _storeService;
  // 매장별 사용된 예약번호를 저장
  final Map<String, Set<String>> _storeReservationNumbers = {};

  ReservationService(this._authService, this._storeService);

  /// 매장별 예약번호 생성
  String _generateReservationNumber(String storeId) {
    final random = Random();
    String reservationNumber;

    // 해당 매장의 예약번호 Set이 없으면 초기화
    if (!_storeReservationNumbers.containsKey(storeId)) {
      _storeReservationNumbers[storeId] = {};
    }

    do {
      // 3자리 숫자 생성 (001 ~ 999)
      reservationNumber = (random.nextInt(999) + 1).toString().padLeft(3, '0');
    } while (_storeReservationNumbers[storeId]!.contains(reservationNumber));

    // 예약번호를 매장별 Set에 추가
    _storeReservationNumbers[storeId]!.add(reservationNumber);
    return reservationNumber;
  }

  Future<void> createReservations({
    required List<CartItem> items,
    required String paymentMethod,
    required String paymentKey,
  }) async {
    final userId = _authService.getCurrentUserUid();
    if (userId == 'guest') {
      throw Exception('예약하려면 로그인이 필요합니다. 먼저 로그인해주세요.');
    }
    if (userId == null) throw Exception('사용자가 로그인되어 있지 않습니다.');

    final itemsByStore = _groupItemsByStore(items);

    for (final entry in itemsByStore.entries) {
      final store = entry.key;
      final storeItems = entry.value;

      // CartView와 동일한 가격 계산 로직 사용
      final storeTotal = storeItems.fold(
        0,
        (sum, item) =>
            sum +
            (item.product.getDiscountedPrice(
                        _storeService.getDiscountRate(store.id, item.product)) *
                    item.count)
                .round(),
      );

      try {
        final reservationNum = _generateReservationNumber(store.id);
        final now = DateTime.now();
        final pickupTime = now.add(const Duration(minutes: 30));

        final newReservationRef = _database.child('reservations').push();
        await newReservationRef.set({
          'id': newReservationRef.key,
          'userId': userId,
          'storeName': store.name,
          'storeId': store.id,
          'items': storeItems
              .map((item) => {
                    'productName': item.product.name,
                    'quantity': item.count,
                    'price': item.product.getDiscountedPrice(
                        _storeService.getDiscountRate(store.id, item.product)),
                    'imageUrl': item.product.imageUrl,
                  })
              .toList(),
          'totalAmount': storeTotal,
          'paymentMethod': paymentMethod,
          'status': 'pending',
          'createdAt': now.toIso8601String(),
          'pickupTime': pickupTime.toIso8601String(),
          'reservationNum': reservationNum,
          'paymentKey': paymentKey,
        });
      } catch (e) {
        print('예약 생성 실패: $e');
        throw Exception('예약 생성에 실패했습니다.');
      }
    }
  }

  Map<Store, List<CartItem>> _groupItemsByStore(List<CartItem> items) {
    final map = <Store, List<CartItem>>{};
    final itemsByStoreId = <String, List<CartItem>>{};

    // storeId 기준으로 먼저 그룹화
    for (final item in items) {
      final storeId = item.store.id;
      if (!itemsByStoreId.containsKey(storeId)) {
        itemsByStoreId[storeId] = [];
      }
      itemsByStoreId[storeId]!.add(item);
    }

    // 그룹화된 아이템을 Store 객체와 매핑
    for (final entry in itemsByStoreId.entries) {
      final storeId = entry.key;
      final storeItems = entry.value;
      if (storeItems.isNotEmpty) {
        final store = storeItems.first.store;
        map[store] = storeItems;
      }
    }

    return map;
  }

  //@TODO: 예약 내역 조회
  Stream<List<Reservation>> getReservations() {
    final userId = _authService.getCurrentUserUid();
    if (userId == 'guest') {
      // 게스트 사용자는 빈 목록 반환
      return Stream.value([]);
    }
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
          paymentKey: reservation['paymentKey'], // null 허용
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

  // 예약 상태 변경 시 알림 보내기
  Future<void> updateReservationStatus(
      String reservationId, String newStatus) async {
    try {
      await _database
          .child('reservations')
          .child(reservationId)
          .update({'status': newStatus});
    } catch (e) {
      print('예약 상태 업데이트 실패: $e');
      throw Exception('예약 상태 업데이트에 실패했습니다.');
    }
  }
}
