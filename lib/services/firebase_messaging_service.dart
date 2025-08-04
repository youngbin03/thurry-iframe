import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';

class FirebaseMessagingService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  FirebaseMessagingService();

  static Future<void> initialize() async {
    print('[FCM] 초기화 시작');

    final service = FirebaseMessagingService();

    // 로컬 알림 초기화 (포그라운드 알림을 위해 필수)
    await service._initializeLocalNotifications();

    // FCM 권한 요청
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    print('[FCM] 권한 상태: ${settings.authorizationStatus}');

    // FCM 토큰 가져오기
    final token = await FirebaseMessaging.instance.getToken();
    print('[FCM] 현재 토큰: $token');

    // 토큰 갱신 리스너
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      print('[FCM] 토큰 갱신: $newToken');
    });

    // 포그라운드 메시지 핸들러 - 중요: 실제 알림 표시
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('[FCM] 포그라운드 메시지 수신:');
      print('  제목: ${message.notification?.title}');
      print('  내용: ${message.notification?.body}');
      print('  데이터: ${message.data}');

      // 포그라운드에서 로컬 알림 표시
      service._handleForegroundMessage(message);
    });

    // 백그라운드 메시지 핸들러
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 알림 클릭 핸들링
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    print('[FCM] 초기화 완료');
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

    // Android 알림 채널 생성 - 예약용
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

    // Android 알림 채널 생성 - 새 메뉴용
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'new_menu_channel',
            'New Menu Notifications',
            description: '새로운 메뉴 등록 알림',
            importance: Importance.high,
            sound: RawResourceAndroidNotificationSound('notification_sound'),
          ),
        );

    // Android 알림 채널 생성 - 미처리 예약 리마인더용
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'urgent_notifications',
            'Urgent Reminder Notifications',
            description: '미처리 예약 긴급 알림',
            importance: Importance.max,
            sound: RawResourceAndroidNotificationSound('notification_sound'),
            enableVibration: true,
          ),
        );
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    // 포그라운드에서 로컬 알림 표시
    final notification = message.notification;
    if (notification != null) {
      // 알림 타입에 따라 다른 채널 사용
      final notificationType = message.data['type'] ?? 'reservation';

      String channelId;
      String channelName;
      Importance importance;
      Priority priority;

      switch (notificationType) {
        case 'new_menu':
        case 'store_open':
          channelId = 'new_menu_channel';
          channelName = 'New Menu Notifications';
          importance = Importance.high;
          priority = Priority.high;
          break;
        case 'pending_reservation_reminder':
          channelId = 'urgent_notifications';
          channelName = 'Urgent Reminder Notifications';
          importance = Importance.max;
          priority = Priority.max;
          break;
        default:
          channelId = 'reservation_channel';
          channelName = 'Reservation Notifications';
          importance = Importance.high;
          priority = Priority.high;
          break;
      }

      await _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            importance: importance,
            priority: priority,
            sound:
                const RawResourceAndroidNotificationSound('notification_sound'),
            enableVibration: notificationType == 'pending_reservation_reminder',
            vibrationPattern: notificationType == 'pending_reservation_reminder'
                ? Int64List.fromList([0, 500, 250, 500]) // 긴급 알림을 위한 진동 패턴
                : null,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: notificationType == 'pending_reservation_reminder'
                ? 'notification_sound.aiff'
                : 'notification_sound.aiff',
            interruptionLevel:
                notificationType == 'pending_reservation_reminder'
                    ? InterruptionLevel.critical
                    : InterruptionLevel.active,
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
        case 'pending_reservation_reminder':
          // 예약 목록 화면으로 이동 (매니저 메인 화면)
          navigatorKey.currentState?.pushNamed('/manager_main');
          break;
        case 'reservation_accepted':
        case 'reservation_rejected':
          // 예약 상세 화면으로 이동
          navigatorKey.currentState?.pushNamed('/reservation');
          break;
        case 'new_menu':
        case 'store_open':
          // 고객 메인 화면으로 이동
          navigatorKey.currentState?.pushNamed('/customer_main');
          break;
      }
    }
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    final type = message.data['type'];

    if (type != null) {
      switch (type) {
        case 'new_reservation':
        case 'pending_reservation_reminder':
          // 매니저 메인 화면으로 이동 (예약 목록 확인 가능)
          navigatorKey.currentState?.pushNamed('/manager_main');
          break;
        case 'reservation_accepted':
        case 'reservation_rejected':
          // 예약 내역 화면으로 이동
          navigatorKey.currentState?.pushNamed('/reservation');
          break;
        case 'new_menu':
        case 'store_open':
          // 고객 메인 화면으로 이동
          navigatorKey.currentState?.pushNamed('/customer_main');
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
