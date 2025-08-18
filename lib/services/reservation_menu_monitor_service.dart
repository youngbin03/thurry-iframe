import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../features/customer/models/reservation.dart';
import '../features/customer/services/payment_service.dart';
import '../features/customer/services/reservation_service.dart';
import '../core/services/firebase_auth_service.dart';

/// 예약된 메뉴의 실시간 상태를 모니터링하고 삭제 시 자동 환불 처리하는 서비스
class ReservationMenuMonitorService {
  static final ReservationMenuMonitorService _instance =
      ReservationMenuMonitorService._internal();
  factory ReservationMenuMonitorService() => _instance;
  ReservationMenuMonitorService._internal();

  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final Map<String, StreamSubscription> _activeMonitors = {};
  final Map<String, List<String>> _reservationMenus =
      {}; // reservationId -> menuNames

  /// 예약의 메뉴 상태 모니터링 시작
  Future<void> startMonitoring(Reservation reservation) async {
    // 이미 모니터링 중이면 중단
    if (_activeMonitors.containsKey(reservation.id)) {
      print('🔍 [MenuMonitor] 이미 모니터링 중: ${reservation.id}');
      return;
    }

    // pending 상태가 아니면 모니터링하지 않음
    if (reservation.status != 'pending') {
      print('🔍 [MenuMonitor] pending 상태가 아님: ${reservation.status}');
      return;
    }

    // 예약 메뉴 목록 저장
    final menuNames =
        reservation.items.map((item) => item.productName).toList();
    _reservationMenus[reservation.id] = menuNames;

    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final dailyDiscountsRef =
        _database.ref('dailyDiscounts').child(reservation.storeId).child(today);

    print('🔍 [MenuMonitor] 모니터링 시작: ${reservation.id}, 메뉴: $menuNames');

    // 실시간 메뉴 상태 모니터링
    final subscription = dailyDiscountsRef.onValue.listen((event) {
      _checkMenuAvailability(reservation, event.snapshot);
    });

    _activeMonitors[reservation.id] = subscription;
  }

  /// 예약의 메뉴 상태 모니터링 중단
  void stopMonitoring(String reservationId) {
    final subscription = _activeMonitors.remove(reservationId);
    subscription?.cancel();
    _reservationMenus.remove(reservationId);
    print('🔍 [MenuMonitor] 모니터링 중단: $reservationId');
  }

  /// 모든 모니터링 중단
  void stopAllMonitoring() {
    for (final subscription in _activeMonitors.values) {
      subscription.cancel();
    }
    _activeMonitors.clear();
    _reservationMenus.clear();
    print('🔍 [MenuMonitor] 모든 모니터링 중단');
  }

  /// 메뉴 가용성 체크 및 자동 환불 처리
  Future<void> _checkMenuAvailability(
      Reservation reservation, DataSnapshot snapshot) async {
    try {
      final reservationMenus = _reservationMenus[reservation.id];
      if (reservationMenus == null || reservationMenus.isEmpty) return;

      // 현재 사용 가능한 메뉴 목록 생성
      final availableMenus = <String>{};

      if (snapshot.exists && snapshot.value != null) {
        final data = snapshot.value as Map<dynamic, dynamic>;

        data.forEach((menuId, menuData) {
          if (menuData is Map) {
            final menuName = menuData['menuName']?.toString();
            final quantity = menuData['quantity'] ?? 0;

            // 재고가 있는 메뉴만 사용 가능으로 간주
            if (menuName != null && quantity > 0) {
              availableMenus.add(menuName);
            }
          }
        });
      }

      // 예약한 메뉴 중 삭제되거나 품절된 메뉴 찾기
      final unavailableMenus = <String>[];
      for (final menuName in reservationMenus) {
        if (!availableMenus.contains(menuName)) {
          unavailableMenus.add(menuName);
        }
      }

      // 삭제된 메뉴가 있으면 자동 환불 처리
      if (unavailableMenus.isNotEmpty) {
        print('🚨 [MenuMonitor] 삭제된 메뉴 발견: $unavailableMenus');
        await _processAutoRefund(reservation, unavailableMenus);
      }
    } catch (e) {
      print('🔴 [MenuMonitor] 메뉴 가용성 체크 실패: $e');
    }
  }

  /// 자동 환불 처리
  Future<void> _processAutoRefund(
      Reservation reservation, List<String> unavailableMenus) async {
    try {
      print('🔄 [MenuMonitor] 자동 환불 처리 시작: ${reservation.id}');

      // 모니터링 중단 (중복 처리 방지)
      stopMonitoring(reservation.id);

      // 1. 결제 취소 (paymentKey가 있는 경우)
      if (reservation.paymentKey != null &&
          reservation.paymentKey!.isNotEmpty) {
        await PaymentService.cancelPayment(
          paymentKey: reservation.paymentKey!,
          cancelReason:
              '주문한 메뉴가 품절되어 자동 환불 처리됨 (${unavailableMenus.join(', ')})',
        );
        print('✅ [MenuMonitor] 결제 취소 완료');
      }

      // 2. 예약 상태를 'auto_refunded'로 변경
      await _database.ref('reservations').child(reservation.id).update({
        'status': 'auto_refunded',
        'autoRefundReason': '주문한 메뉴가 품절되어 자동 환불됨',
        'unavailableMenus': unavailableMenus,
        'autoRefundedAt': DateTime.now().toIso8601String(),
      });

      print('✅ [MenuMonitor] 예약 상태 업데이트 완료');

      // 3. 사용자에게 알림 전송 (FCM)
      await _sendRefundNotification(reservation, unavailableMenus);
    } catch (e) {
      print('🔴 [MenuMonitor] 자동 환불 처리 실패: $e');

      // 실패 시 다시 모니터링 시작
      Future.delayed(const Duration(seconds: 5), () {
        startMonitoring(reservation);
      });
    }
  }

  /// 환불 알림 전송
  Future<void> _sendRefundNotification(
      Reservation reservation, List<String> unavailableMenus) async {
    try {
      // Firebase Realtime Database를 통해 FCM 알림 트리거
      final notificationRef = _database.ref('notifications').push();
      await notificationRef.set({
        'userId': reservation.userId,
        'type': 'auto_refund',
        'title': '자동 환불 처리됨',
        'body':
            '${reservation.storeName}에서 주문하신 ${unavailableMenus.join(', ')} 메뉴가 품절되어 자동으로 환불 처리되었습니다.',
        'reservationId': reservation.id,
        'storeName': reservation.storeName,
        'unavailableMenus': unavailableMenus,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });

      print('✅ [MenuMonitor] 환불 알림 전송 완료');
    } catch (e) {
      print('🔴 [MenuMonitor] 환불 알림 전송 실패: $e');
    }
  }

  /// 현재 모니터링 중인 예약 목록 반환
  List<String> get activeReservations => _activeMonitors.keys.toList();

  /// 특정 예약이 모니터링 중인지 확인
  bool isMonitoring(String reservationId) =>
      _activeMonitors.containsKey(reservationId);

  /// 서비스 종료 시 정리
  void dispose() {
    stopAllMonitoring();
  }
}

/// 예약 상태 확장
extension ReservationStatusExtension on String {
  bool get isAutoRefunded => this == 'auto_refunded';
  bool get isPending => this == 'pending';
  bool get isReady => this == 'ready';
  bool get isCompleted => this == 'completed';
  bool get isRejected => this == 'rejected';
  bool get isCancelled => this == 'cancelled';
}
