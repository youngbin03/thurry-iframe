import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import '../features/customer/models/reservation.dart';
import '../core/services/firebase_auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/notification.dart';
import 'package:intl/intl.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class ManagerReservationService extends ChangeNotifier {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();
  final FirebaseAuthService _authService;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription? _reservationSubscription;

  ManagerReservationService(this._authService);

  /// 매장의 모든 예약 조회
  Stream<List<Reservation>> getStoreReservations(String storeId) {
    //print('조회하려는 매장 ID: $storeId'); // 디버깅용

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

            //print('변환된 예약 데이터: $reservationMap'); // 디버깅용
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
      final reservationSnapshot =
          await _database.child('reservations').child(reservationId).get();

      if (!reservationSnapshot.exists) return;

      final reservationData =
          reservationSnapshot.value as Map<dynamic, dynamic>;

      // ✅ 이미 재고를 차감한 예약인지 확인
      final bool isChecked = reservationData['isChecked'] ?? false;

      // 예약이 수락 상태로 변경될 때 FCM 알림 전송
      if (newStatus == 'ready' && !isChecked) {
        try {
          final userId = reservationData['userId'] as String;
          final storeName = reservationData['storeName'] as String;

          // 메뉴 정보 가져오기
          final items = List<Map<dynamic, dynamic>>.from(
              reservationData['items'] as List);
          final itemText = items.length > 1
              ? '${items[0]['productName']} 외 ${items.length - 1}개'
              : items[0]['productName'];

          // Firestore에서 사용자의 FCM 토큰 가져오기
          final userDoc = await _db.collection('users').doc(userId).get();
          final fcmToken = userDoc.data()?['fcmToken'] as String?;

          if (fcmToken != null) {
            // Firestore에 알림 문서 생성 (Cloud Functions 트리거용)
            await _db.collection('notifications').add({
              'token': fcmToken,
              'title': '예약이 수락되었습니다',
              'body': '$storeName에서 $itemText 메뉴가 준비되었습니다.',
              'userId': userId,
              'type': 'reservation_ready',
              'reservationId': reservationId,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        } catch (e) {
          print('푸시 알림 전송 실패: $e');
        }

        // 재고 업데이트 로직
        final storeId = reservationData['storeId'] as String;
        final items =
            List<Map<dynamic, dynamic>>.from(reservationData['items'] as List);

        // 오늘 날짜의 dailyDiscounts 참조
        final today = DateFormat('yyyyMMdd').format(DateTime.now());
        final dailyDiscountsRef =
            _database.child('dailyDiscounts/$storeId/$today');

        // 현재 dailyDiscounts 데이터 가져오기
        final dailyDiscountsSnapshot = await dailyDiscountsRef.get();
        if (!dailyDiscountsSnapshot.exists) return;

        final dailyDiscounts =
            dailyDiscountsSnapshot.value as Map<dynamic, dynamic>;

        // 각 메뉴의 재고 업데이트
        final updates = <String, dynamic>{};

        for (final item in items) {
          final menuName = item['productName'] as String;
          final orderQuantity = item['quantity'] as int;

          // dailyDiscounts에서 해당 메뉴 찾기
          dailyDiscounts.forEach((menuId, menuData) {
            if (menuData['menuName'] == menuName) {
              final currentQuantity = menuData['quantity'] as int;
              final newQuantity = currentQuantity - orderQuantity;

              // 재고가 0 이하면 해당 메뉴 삭제, 아니면 수량 업데이트
              if (newQuantity <= 0) {
                updates['$today/$menuId'] = null;
              } else {
                updates['$today/$menuId/quantity'] = newQuantity;
              }
            }
          });
        }

        // dailyDiscounts 업데이트
        if (updates.isNotEmpty) {
          await _database.child('dailyDiscounts/$storeId').update(updates);
        }
        // isChecked를 true로 설정하여 재고가 다시 차감되지 않도록 함
        await _database
            .child('reservations')
            .child(reservationId)
            .update({'isChecked': true});
      }

      // 기존 예약 상태 업데이트 로직
      await _database
          .child('reservations')
          .child(reservationId)
          .update({'status': newStatus});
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
    print('DEBUG: 예약 조회 시작 - 매장 ID: $storeId, 상태: $status');

    // 특정 예약 ID 직접 조회 (디버깅용)
    _debugSpecificReservation('-OSEbkWJyOLZAOwQohx3');

    return _database
        .child('reservations')
        .orderByChild('storeId')
        .equalTo(storeId)
        .onValue
        .map((event) {
      print('DEBUG: Firebase 응답 받음 - exists: ${event.snapshot.exists}');

      if (event.snapshot.value == null) {
        print('DEBUG: 예약 데이터가 null입니다');
        return [];
      }

      try {
        final Map<String, dynamic> rawData =
            Map<String, dynamic>.from(event.snapshot.value as Map);
        print('DEBUG: 전체 예약 수: ${rawData.length}');

        final List<Reservation> reservations = [];

        rawData.forEach((key, value) {
          print(
              'DEBUG: 예약 확인 - ID: $key, 상태: ${value['status']}, 요청 상태: $status');

          if (value['status'] == status) {
            try {
              // null 값 안전 처리
              final Map<String, dynamic> reservationMap = {
                'id': key,
                'createdAt': value['createdAt'] ?? '',
                'items': value['items'] != null
                    ? List<Map<String, dynamic>>.from(
                        (value['items'] as List).map((item) => {
                              'imageUrl': item['imageUrl'] ?? '',
                              'price': item['price'] ?? 0,
                              'productName': item['productName'] ?? '',
                              'quantity': item['quantity'] ?? 0,
                            }),
                      )
                    : [],
                'paymentMethod': value['paymentMethod'] ?? '',
                'pickupTime': value['pickupTime'] ?? '',
                'reservationNum': value['reservationNum'] ?? '',
                'status': value['status'] ?? '',
                'storeId': value['storeId'] ?? '',
                'storeName': value['storeName'] ?? '',
                'totalAmount': value['totalAmount'] ?? 0,
                'userId': value['userId'] ?? '',
              };

              reservations.add(Reservation.fromJson(reservationMap));
              print('DEBUG: 예약 추가됨 - ${value['reservationNum'] ?? 'Unknown'}');
            } catch (e) {
              print('DEBUG: 개별 예약 변환 에러: $e');
              print('DEBUG: 문제가 된 데이터: $value');
            }
          }
        });

        print('DEBUG: 필터링된 예약 수: ${reservations.length}');
        return reservations..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } catch (e) {
        print('DEBUG: 데이터 변환 에러: $e');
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
              // null 값 안전 처리
              final Map<String, dynamic> reservationMap = {
                'id': key,
                'createdAt': value['createdAt'] ?? '',
                'items': value['items'] != null
                    ? List<Map<String, dynamic>>.from(
                        (value['items'] as List).map((item) => {
                              'imageUrl': item['imageUrl'] ?? '',
                              'price': item['price'] ?? 0,
                              'productName': item['productName'] ?? '',
                              'quantity': item['quantity'] ?? 0,
                            }),
                      )
                    : [],
                'paymentMethod': value['paymentMethod'] ?? '',
                'pickupTime': value['pickupTime'] ?? '',
                'reservationNum': value['reservationNum'] ?? '',
                'status': value['status'] ?? '',
                'storeId': value['storeId'] ?? '',
                'storeName': value['storeName'] ?? '',
                'totalAmount': value['totalAmount'] ?? 0,
                'userId': value['userId'] ?? '',
              };

              reservations.add(Reservation.fromJson(reservationMap));
            } catch (e) {
              print('개별 예약 변환 에러: $e');
              print('문제가 된 데이터: $value');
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

  Future<bool> getIsChecked(String reservationId) async {
    try {
      final snapshot = await _database
          .child('reservations')
          .child(reservationId)
          .child('isChecked')
          .get();

      if (snapshot.exists) {
        return snapshot.value as bool; // `isChecked` 값이 있으면 반환
      } else {
        return false; // 기본값 false (isChecked가 없는 경우)
      }
    } catch (e) {
      print('isChecked 가져오기 실패: $e');
      return false; // 오류 발생 시 기본값 false 반환
    }
  }

  Future<Map<String, int>> checkStockAvailability(
      String storeId, List<ReservationItem> items) async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final dailyDiscountsRef = _database.child('dailyDiscounts/$storeId/$today');
    final snapshot = await dailyDiscountsRef.get();

    Map<String, int> insufficientItems = {};

    if (snapshot.exists) {
      final dailyDiscounts = snapshot.value as Map<dynamic, dynamic>;

      for (final item in items) {
        dailyDiscounts.forEach((menuId, menuData) {
          if (menuData['menuName'] == item.productName) {
            final currentStock = menuData['quantity'] as int;
            if (item.quantity > currentStock) {
              insufficientItems[item.productName] = currentStock;
            }
          }
        });
      }
    }

    return insufficientItems;
  }

  void listenToNewReservations(
    String storeId, {
    required Function(Reservation) onNewReservation,
  }) {
    _reservationSubscription?.cancel();

    final reservationsRef = _database
        .child('reservations')
        .orderByChild('storeId')
        .equalTo(storeId);

    _reservationSubscription = reservationsRef.onChildAdded.listen((event) {
      if (event.snapshot.value == null) return;

      // try {
      //   final data = Map<String, dynamic>.from(
      //       event.snapshot.value as Map<dynamic, dynamic>);
      //   data['id'] = event.snapshot.key;

      //   final reservation = Reservation.fromJson(data);

      //   // 새로운 예약(pending)일 경우에만 알림 표시
      //   if (reservation.status == 'pending') {
      //     // 로컬 알림 표시
      //     NotificationService.showLocalNotification(
      //       title: '새로운 예약이 들어왔습니다',
      //       body:
      //           '${reservation.items.first.productName} 외 ${reservation.items.length - 1}개, ${NumberFormat('#,###').format(reservation.totalAmount)}원',
      //     );

      //     onNewReservation(reservation);
      //   }
      // } catch (e) {
      //   print('예약 알림 처리 중 오류 발생 2: $e');
      // }
    });
  }

  void disposeReservationListener() {
    _reservationSubscription?.cancel();
    _reservationSubscription = null;
  }

  // 마감시간 이후 미처리된 예약 자동 거절
  Future<void> autoRejectPendingReservations(
      String storeId, String closingTime) async {
    try {
      // 현재 시간 가져오기
      final now = DateTime.now();

      // 마감시간 파싱 (예: "21:00")
      final parts = closingTime.split(':');
      final closingHour = int.parse(parts[0]);
      final closingMinute = int.parse(parts[1]);

      // 오늘 마감시간 + 30분 계산
      final closingDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        closingHour,
        closingMinute,
      ).add(const Duration(minutes: 30));

      // 현재 시간이 마감시간 + 30분을 지났는지 확인
      if (now.isAfter(closingDateTime)) {
        // pending 상태의 예약 가져오기
        final snapshot = await _database
            .child('reservations')
            .orderByChild('storeId')
            .equalTo(storeId)
            .get();

        if (!snapshot.exists) return;

        final reservations = snapshot.value as Map<dynamic, dynamic>;
        final updates = <String, dynamic>{};

        // pending 상태의 예약을 rejected로 변경
        reservations.forEach((key, value) {
          if (value['status'] == 'pending') {
            updates['/reservations/$key/status'] = 'rejected';
          }
        });

        // 일괄 업데이트
        if (updates.isNotEmpty) {
          await _database.update(updates);
          print('마감시간 이후 미처리 예약 자동 거절 완료');
        }
      }
    } catch (e) {
      print('자동 예약 거절 처리 중 오류 발생: $e');
    }
  }

  void _debugSpecificReservation(String reservationId) {
    _database.child('reservations').child(reservationId).get().then((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        print('DEBUG: 특정 예약 데이터 조회 성공');
        print('DEBUG: 예약 ID: $reservationId');
        print('DEBUG: 매장 ID: ${data['storeId']}');
        print('DEBUG: 상태: ${data['status']}');
        print('DEBUG: 예약번호: ${data['reservationNum']}');
        print('DEBUG: 전체 데이터: $data');
      } else {
        print('DEBUG: 예약 ID $reservationId를 찾을 수 없음');
      }
    }).catchError((error) {
      print('DEBUG: 예약 조회 중 에러: $error');
    });
  }
}
