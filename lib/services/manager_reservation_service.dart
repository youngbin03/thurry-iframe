import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import '../features/customer/models/reservation.dart';
import '../core/services/firebase_auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/notification.dart';

class ManagerReservationService extends ChangeNotifier {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();
  final FirebaseAuthService _authService;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  ManagerReservationService(this._authService);

  /// 매장의 모든 예약 조회
  Stream<List<Reservation>> getStoreReservations(String storeId) {
    print('조회하려는 매장 ID: $storeId'); // 디버깅용

    return _database
        .child('reservations')
        .orderByChild('storeId')
        .equalTo(storeId)
        .onValue
        .map((event) {
      if (event.snapshot.value == null) return [];

      try {
        final Map<dynamic, dynamic> rawData =
            event.snapshot.value as Map<dynamic, dynamic>;
        final List<Reservation> reservations = [];

        rawData.forEach((key, value) {
          try {
            final Map<String, dynamic> reservationMap = {
              'id': key,
              'createdAt': value['createdAt'],
              'items': List<Map<String, dynamic>>.from(
                (value['items'] as List).map((item) => {
                      'imageUrl': item['imageUrl'],
                      'price': item['price'],
                      'productName': item['productName'],
                      'quantity': item['quantity'],
                    }),
              ),
              'paymentMethod': value['paymentMethod'],
              'pickupTime': value['pickupTime'],
              'reservationNum': value['reservationNum'],
              'status': value['status'],
              'storeId': value['storeId'],
              'storeName': value['storeName'],
              'totalAmount': value['totalAmount'],
              'userId': value['userId'],
            };

            print('변환된 예약 데이터: $reservationMap'); // 디버깅용
            final reservation = Reservation.fromJson(reservationMap);
            reservations.add(reservation);
          } catch (e) {
            print('개별 예약 변환 에러: $e');
          }
        });

        return reservations..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } catch (e) {
        print('전체 데이터 변환 에러: $e');
        return [];
      }
    });
  }

  /// 예약 상태 업데이트 (준비중 -> 준비완료 -> 픽업완료)
  Future<void> updateReservationStatus(
      String reservationId, String newStatus) async {
    try {
      // 예약 정보 가져오기
      final snapshot =
          await _database.child('reservations').child(reservationId).get();

      if (snapshot.exists) {
        final reservationData = snapshot.value as Map<dynamic, dynamic>;
        final userId = reservationData['userId'] as String;
        final storeName = reservationData['storeName'] as String;
        final storeId = reservationData['storeId'] as String;
        final items = (reservationData['items'] as List)
            .map((item) => item['productName'] as String)
            .toList();

        // 예약이 수락될 때만 재고 업데이트
        if (newStatus == 'ready') {
          final itemsForStock = (reservationData['items'] as List).map((item) {
            return {
              'menuName': item['productName'],
              'quantity': item['quantity'],
            };
          }).toList();

          // 오늘 날짜의 재고 업데이트
          final today =
              DateTime.now().toString().split(' ')[0].replaceAll('-', '');
          for (var item in itemsForStock) {
            final menuName = item['menuName'] as String;
            final quantity = item['quantity'] as int;

            final stockRef = _database
                .child('dailyDiscounts')
                .child(storeId)
                .child(today)
                .child(menuName);

            final stockSnapshot = await stockRef.get();
            if (stockSnapshot.exists) {
              final currentStock =
                  (stockSnapshot.value as Map)['quantity'] as int;
              await stockRef.update({
                'quantity': currentStock - quantity,
              });
            }
          }

          // 알림 전송
          final itemText = items.length > 1
              ? '${items[0]} 외 ${items.length - 1}개'
              : items[0];

          await NotificationService.showNotification(
            userId: userId,
            title: '$storeName 픽업알림',
            body: '$itemText 메뉴가 준비되었습니다.',
          );
        }

        // 상태 업데이트
        await _database
            .child('reservations')
            .child(reservationId)
            .update({'status': newStatus});
      }
    } catch (e) {
      print('예약 상태 업데이트 실패: $e');
      throw Exception('예약 상태 업데이트에 실패했습니다.');
    }
  }

  /// 예약 취소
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

  Stream<List<Reservation>> getStoreReservationsByStatus(
      String storeId, String status) {
    return _database
        .child('reservations')
        .orderByChild('storeId')
        .equalTo(storeId)
        .onValue
        .map((event) {
      if (event.snapshot.value == null) return [];

      try {
        final Map<String, dynamic> rawData =
            Map<String, dynamic>.from(event.snapshot.value as Map);
        final List<Reservation> reservations = [];

        rawData.forEach((key, value) {
          if (value['status'] == status) {
            try {
              final Map<String, dynamic> reservationMap = {
                'id': key,
                'createdAt': value['createdAt'],
                'items': List<Map<String, dynamic>>.from(
                  (value['items'] as List).map((item) => {
                        'imageUrl': item['imageUrl'],
                        'price': item['price'],
                        'productName': item['productName'],
                        'quantity': item['quantity'],
                      }),
                ),
                'paymentMethod': value['paymentMethod'],
                'pickupTime': value['pickupTime'],
                'reservationNum': value['reservationNum'],
                'status': value['status'],
                'storeId': value['storeId'],
                'storeName': value['storeName'],
                'totalAmount': value['totalAmount'],
                'userId': value['userId'],
              };

              reservations.add(Reservation.fromJson(reservationMap));
            } catch (e) {
              print('개별 예약 변환 에러: $e');
            }
          }
        });

        return reservations..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } catch (e) {
        print('데이터 변환 에러: $e');
        return [];
      }
    });
  }

  Stream<List<Reservation>> getStoreReservationsByStatuses(
      String storeId, List<String> statuses) {
    return _database
        .child('reservations')
        .orderByChild('storeId')
        .equalTo(storeId)
        .onValue
        .map((event) {
      if (event.snapshot.value == null) return [];

      try {
        final Map<String, dynamic> rawData =
            Map<String, dynamic>.from(event.snapshot.value as Map);
        final List<Reservation> reservations = [];

        rawData.forEach((key, value) {
          if (statuses.contains(value['status'])) {
            try {
              final Map<String, dynamic> reservationMap = {
                'id': key,
                'createdAt': value['createdAt'],
                'items': List<Map<String, dynamic>>.from(
                  (value['items'] as List).map((item) => {
                        'imageUrl': item['imageUrl'],
                        'price': item['price'],
                        'productName': item['productName'],
                        'quantity': item['quantity'],
                      }),
                ),
                'paymentMethod': value['paymentMethod'],
                'pickupTime': value['pickupTime'],
                'reservationNum': value['reservationNum'],
                'status': value['status'],
                'storeId': value['storeId'],
                'storeName': value['storeName'],
                'totalAmount': value['totalAmount'],
                'userId': value['userId'],
              };

              reservations.add(Reservation.fromJson(reservationMap));
            } catch (e) {
              print('개별 예약 변환 에러: $e');
            }
          }
        });

        return reservations..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } catch (e) {
        print('데이터 변환 에러: $e');
        return [];
      }
    });
  }
}
