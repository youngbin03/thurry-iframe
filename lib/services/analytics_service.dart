import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Firebase Analytics 서비스
class AnalyticsService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'user-analytics';

  /// 떠리패스 체험 다이얼로그 이벤트 기록
  static Future<void> trackPassExperienceDialog({
    required String
        action, // 'shown', 'experience_clicked', 'later_clicked', 'closed'
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final userId = user?.uid ?? 'anonymous';

      final eventData = {
        'event_type': 'thurry_pass_experience_dialog',
        'action': action,
        'user_id': userId,
        'timestamp': FieldValue.serverTimestamp(),
        'app_version': '1.0.0', // TODO: 실제 앱 버전으로 교체
        ...?additionalData,
      };

      await _firestore.collection(_collectionName).add(eventData);

      print('📊 Analytics: $action 이벤트 기록 완료');
    } catch (e) {
      print('❌ Analytics 기록 실패: $e');
    }
  }

  /// 온보딩 관련 이벤트 기록
  static Future<void> trackOnboardingEvent({
    required String action, // 'started', 'completed', 'skipped'
    String? onboardingType, // 'old_4_pages', 'new_pass_experience'
    int? currentPage,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final userId = user?.uid ?? 'anonymous';

      final eventData = {
        'event_type': 'onboarding',
        'action': action,
        'onboarding_type': onboardingType,
        'current_page': currentPage,
        'user_id': userId,
        'timestamp': FieldValue.serverTimestamp(),
        'app_version': '1.0.0',
        ...?additionalData,
      };

      await _firestore.collection(_collectionName).add(eventData);

      print('📊 Analytics: 온보딩 $action 이벤트 기록 완료');
    } catch (e) {
      print('❌ Analytics 기록 실패: $e');
    }
  }

  /// 사용자 첫 방문 기록
  static Future<void> trackFirstVisit() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final userId = user?.uid ?? 'anonymous';

      final eventData = {
        'event_type': 'first_visit',
        'action': 'app_opened',
        'user_id': userId,
        'timestamp': FieldValue.serverTimestamp(),
        'app_version': '1.0.0',
      };

      await _firestore.collection(_collectionName).add(eventData);

      print('📊 Analytics: 첫 방문 기록 완료');
    } catch (e) {
      print('❌ Analytics 기록 실패: $e');
    }
  }

  /// 사용자 행동 분석 데이터 조회 (관리자용)
  static Future<Map<String, dynamic>> getUserBehaviorStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = _firestore.collection(_collectionName);

      if (startDate != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      if (endDate != null) {
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final snapshot = await query.get();

      Map<String, int> eventCounts = {};
      Map<String, int> actionCounts = {};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final eventType = data['event_type'] as String? ?? 'unknown';
        final action = data['action'] as String? ?? 'unknown';

        eventCounts[eventType] = (eventCounts[eventType] ?? 0) + 1;
        actionCounts[action] = (actionCounts[action] ?? 0) + 1;
      }

      return {
        'total_events': snapshot.docs.length,
        'event_types': eventCounts,
        'actions': actionCounts,
        'date_range': {
          'start': startDate?.toIso8601String(),
          'end': endDate?.toIso8601String(),
        },
      };
    } catch (e) {
      print('❌ 사용자 행동 분석 조회 실패: $e');
      return {
        'total_events': 0,
        'event_types': {},
        'actions': {},
        'error': e.toString(),
      };
    }
  }
}
