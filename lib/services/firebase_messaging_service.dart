import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

class FirebaseMessagingService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final GlobalKey<NavigatorState> navigatorKey;

  FirebaseMessagingService({required this.navigatorKey});

  Future<void> initialize() async {
    // FCM 권한 요청 (iOS)
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 로컬 알림 초기화
    await _initializeLocalNotifications();

    // 포그라운드 메시지 핸들링
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 백그라운드 메시지 핸들링 설정
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 알림 클릭 핸들링
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
  }

  Future<void> _initializeLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _localNotifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _handleNotificationTap,
    );

    // Android 알림 채널 생성
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'reservation_channel',
            'Reservation Notifications',
            importance: Importance.high,
            sound: RawResourceAndroidNotificationSound('notification_sound'),
          ),
        );
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    // 포그라운드에서 로컬 알림 표시
    final notification = message.notification;
    if (notification != null) {
      await _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'reservation_channel',
            'Reservation Notifications',
            importance: Importance.high,
            priority: Priority.high,
            sound:
                const RawResourceAndroidNotificationSound('notification_sound'),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'notification_sound.aiff',
          ),
        ),
        payload: message.data['type'],
      );
    }
  }

  void _handleNotificationTap(NotificationResponse response) {
    // 알림 탭 시 처리 로직
    final payload = response.payload;
    if (payload != null) {
      switch (payload) {
        case 'new_reservation':
          // 예약 목록 화면으로 이동
          break;
        case 'reservation_accepted':
          // 예약 상세 화면으로 이동
          break;
        case 'reservation_rejected':
          // 적절한 화면으로 이동
          break;
      }
    }
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    final type = message.data['type'];
    final reservationId = message.data['reservationId'];

    if (type != null && reservationId != null) {
      switch (type) {
        case 'new_reservation':
          // 사장님용 - 예약 관리 화면으로 이동
          navigatorKey.currentState
              ?.pushNamed('/manager_receipt_view', arguments: reservationId);
          break;
        case 'reservation_accepted':
        case 'reservation_rejected':
          // 고객용 - 예약 내역 화면으로 이동
          navigatorKey.currentState?.pushNamed('/reservation_history_view',
              arguments: reservationId);
          break;
      }
    }
  }

  // FCM 토큰 저장
  Future<void> saveTokenToDatabase(String userId) async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .update({'fcmToken': token});
        print('FCM 토큰 저장됨: $token');
      }
    } catch (e) {
      print('FCM 토큰 저장 실패: $e');
    }
  }
}

// 백그라운드 메시지 핸들러 (top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // 백그라운드 메시지 처리
  await Firebase.initializeApp();
  print('백그라운드 메시지 수신: ${message.messageId}');
}
