import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

class FirebaseMessagingService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  FirebaseMessagingService();

  static Future<void> initialize() async {
    //print('[FCM] 초기화 시작');

    // FCM 권한 요청
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    //print('[FCM] 권한 상태: ${settings.authorizationStatus}');

    // FCM 토큰 가져오기
    final token = await FirebaseMessaging.instance.getToken();
    //print('[FCM] 현재 토큰: $token');

    // 토큰 갱신 리스너
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      //print('[FCM] 토큰 갱신: $newToken');
    });

    // 포그라운드 메시지 핸들러
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      //print('[FCM] 포그라운드 메시지 수신:');
      //print('  제목: ${message.notification?.title}');
      //print('  내용: ${message.notification?.body}');
      //print('  데이터: ${message.data}');
    });

    // 백그라운드 메시지 핸들러
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 알림 클릭 핸들링
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    //print('[FCM] 초기화 완료');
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

  static void _handleMessageOpenedApp(RemoteMessage message) {
    final type = message.data['type'];
    final reservationId = message.data['reservationId'];

    if (type != null && reservationId != null) {
      switch (type) {
        case 'new_reservation':
          navigatorKey.currentState
              ?.pushNamed('/manager_receipt_view', arguments: reservationId);
          break;
        case 'reservation_accepted':
        case 'reservation_rejected':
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
        //print('FCM 토큰 저장됨: $token');
      }
    } catch (e) {
      //print('FCM 토큰 저장 실패: $e');
    }
  }
}

// 백그라운드 메시지 핸들러 (top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // 백그라운드 메시지 처리
  await Firebase.initializeApp();
  //print('백그라운드 메시지 수신: ${message.messageId}');
}
