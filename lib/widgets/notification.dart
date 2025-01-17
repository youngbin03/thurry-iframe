import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<void> initialize() async {
    // FCM 권한 요청
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // FCM 토큰 얻기 및 저장
    String? token = await _fcm.getToken();
    if (token != null) {
      await _saveTokenToDatabase(token);
    }

    // 토큰 갱신 리스너
    _fcm.onTokenRefresh.listen(_saveTokenToDatabase);

    // 포그라운드 메시지 핸들링
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("포그라운드 메시지 수신: ${message.notification?.title}");
    });
  }

  static Future<void> _saveTokenToDatabase(String token) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      await _db.collection('users').doc(userId).update({
        'fcmToken': token,
        'lastTokenUpdate': FieldValue.serverTimestamp(),
      });
    }
  }

  static Future<void> sendNotification({
    required String userId,
    required String title,
    required String body,
  }) async {
    try {
      // 사용자의 FCM 토큰 가져오기
      final userDoc = await _db.collection('users').doc(userId).get();
      final fcmToken = userDoc.data()?['fcmToken'] as String?;

      if (fcmToken != null) {
        // Cloud Functions를 통해 FCM 메시지 전송
        await _db.collection('notifications').add({
          'token': fcmToken,
          'title': title,
          'body': body,
          'userId': userId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('FCM 알림 전송 실패: $e');
    }
  }
}
