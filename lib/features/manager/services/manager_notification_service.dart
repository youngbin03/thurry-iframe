import 'dart:async';
import 'package:Thurry/widgets/notification.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ManagerNotificationService {
  static final DatabaseReference _reservationsRef =
      FirebaseDatabase.instance.ref().child('reservations');
  static final DatabaseReference _storesRef =
      FirebaseDatabase.instance.ref().child('stores');

  static StreamSubscription? _reservationSubscription;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    //print('[로컬알림] 초기화 시작');
    try {
      // FCM 권한 요청
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      //print('[로컬알림] FCM 권한 상태: ${settings.authorizationStatus}');

      // 로컬 알림 초기화
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestSoundPermission: true,
        requestBadgePermission: true,
        requestAlertPermission: true,
      );
      const initSettings =
          InitializationSettings(android: androidInit, iOS: iosInit);

      final initialized = await _localNotifications.initialize(initSettings);
      //print('[로컬알림] 초기화 완료: $initialized');
    } catch (e) {
      print('[로컬알림] 초기화 중 오류: $e');
    }
  }

  static void startListening() {
    //print('[로컬알림] 리스너 시작');

    // 현재 시간 기준으로 1분 전까지의 예약만 처리
    final now = DateTime.now();
    final oneMinuteAgo = now.subtract(const Duration(minutes: 1));
    final startTime = oneMinuteAgo.millisecondsSinceEpoch;

    _reservationSubscription = _reservationsRef
        .orderByChild('createdAt')
        .startAt(startTime) // 1분 전 이후의 예약만 조회
        .onChildAdded
        .listen((event) async {
      try {
        //print('[로컬알림] 새 예약 이벤트 감지');

        if (event.snapshot.value == null) {
          print('[로컬알림] 예약 데이터 없음');
          return;
        }

        // 예약 데이터 파싱
        final rawData = event.snapshot.value as Map<Object?, Object?>;
        final data = Map<String, dynamic>.from(rawData);

        // createdAt 시간 확인
        final createdAt = data['createdAt'] is String
            ? int.parse(data['createdAt'])
            : data['createdAt'] as int;
        if (createdAt < startTime) {
          //print('[로컬알림] 과거 예약 무시: ${DateTime.fromMillisecondsSinceEpoch(createdAt)}');
          return;
        }

        final storeId = data['storeId'] as String;

        //print('[로컬알림] 예약 데이터 파싱 완료: ${data.toString()}');

        // 현재 로그인한 사용자의 ID 가져오기
        final currentUserId = FirebaseAuth.instance.currentUser?.uid;
        if (currentUserId == null) return;

        // 해당 매장의 스태프 목록 확인
        final storeSnapshot = await _storesRef.child(storeId).get();

        if (!storeSnapshot.exists) {
          print('[로컬알림] 가게 정보 없음: $storeId');
          return;
        }

        final rawStoreData = storeSnapshot.value as Map<Object?, Object?>;
        final storeData = Map<String, dynamic>.from(rawStoreData);
        final staffs = List<String>.from(storeData['staffs'] ?? []);

        //print('[로컬알림] 스태프 목록: $staffs');

        // 현재 사용자가 해당 매장의 스태프인 경우에만 알림 전송
        if (staffs.contains(currentUserId)) {
          // 메뉴 정보 처리
          final rawItems = data['items'] as List<Object?>;
          final menuInfo = rawItems.map((item) {
            final menuItem =
                Map<String, dynamic>.from(item as Map<Object?, Object?>);
            return '${menuItem['productName']} ${menuItem['quantity']}개';
          }).join(', ');

          print('[로컬알림] 메뉴 정보: $menuInfo');

          // 픽업 시간 포맷팅
          final pickupTime = DateTime.parse(data['pickupTime'] as String);
          final formattedTime =
              '${pickupTime.hour.toString().padLeft(2, '0')}:${pickupTime.minute.toString().padLeft(2, '0')}';

          //print('[로컬알림] 픽업 시간: $formattedTime');

          // 로컬 알림 전송
          await NotificationService.showLocalNotification(
            title: '떠리 주문알림',
            body: '$menuInfo 예약이 들어왔어요',
          );
        }
      } catch (e, stackTrace) {
        print('[로컬알림] 예약 알림 처리 중 오류: $e');
        print('[로컬알림] 스택 트레이스: $stackTrace');
      }
    });
  }

  static void stopListening() {
    _reservationSubscription?.cancel();
    _reservationSubscription = null;
  }
}
