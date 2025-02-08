import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _localNotifications = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    print('디버깅: 알림 서비스 초기화 시작'); // 디버깅 로그
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings();

      await _localNotifications.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
      );
      print('디버깅: 알림 서비스 초기화 성공'); // 디버깅 로그
    } catch (e) {
      print('디버깅: 알림 서비스 초기화 실패 - $e'); // 디버깅 로그
    }
  }

  static Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    print('디버깅: 로컬 알림 표시 시도 - 제목: $title, 내용: $body'); // 디버깅 로그
    try {
      const androidDetails = AndroidNotificationDetails(
        'reservation_status',
        '예약 상태 알림',
        importance: Importance.high,
        priority: Priority.high,
      );
      const iosDetails = DarwinNotificationDetails();

      await _localNotifications.show(
        0,
        title,
        body,
        const NotificationDetails(android: androidDetails, iOS: iosDetails),
      );
      print('디버깅: 로컬 알림 표시 성공'); // 디버깅 로그
    } catch (e) {
      print('디버깅: 로컬 알림 표시 실패 - $e'); // 디버깅 로그
      rethrow;
    }
  }
}
