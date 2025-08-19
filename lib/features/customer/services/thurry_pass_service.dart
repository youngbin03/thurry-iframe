import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/thurry_pass_model.dart';

/// 떠리 패스권 서비스
class ThurryPassService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'thurry-pass';

  /// 사용자의 활성 패스권 조회
  static Future<ThurryPassModel?> getActivePass(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) return null;

      final pass = ThurryPassModel.fromFirestore(querySnapshot.docs.first);

      // 만료된 패스권인 경우 상태 업데이트
      if (!pass.isActive && pass.status == PassStatus.active) {
        await updatePassStatus(pass.id, PassStatus.expired);
        return pass.copyWith(status: PassStatus.expired);
      }

      return pass;
    } catch (e) {
      print('활성 패스권 조회 실패: $e');
      return null;
    }
  }

  /// 사용자의 활성 패스권 조회 (단순 버전) + 날짜 마이그레이션
  static Future<ThurryPassModel?> getActivePassWithMigration(
      String userId) async {
    try {
      // 단순하게 활성 상태만 조회 (인덱스 문제 방지)
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .get();

      if (querySnapshot.docs.isEmpty) return null;

      // 모든 활성 패스권 중 유효한 것 찾기
      ThurryPassModel? validPass;
      DateTime now = DateTime.now();

      for (var doc in querySnapshot.docs) {
        final pass = ThurryPassModel.fromFirestore(doc);

        // 아직 끝나지 않은 패스권만 고려 (활성 + 미래)
        if (pass.endDate.isAfter(now)) {
          if (validPass == null ||
              pass.startDate.isBefore(validPass.startDate)) {
            validPass = pass;
          }
        }
      }

      if (validPass == null) return null;
      final pass = validPass;

      // 2025년 9월 1일 이전 신청된 패스권의 날짜 마이그레이션
      final migrationTargetDate = DateTime(2025, 9, 1);
      final passNeedsMigration = pass.createdAt.isBefore(migrationTargetDate) &&
          pass.startDate.isBefore(migrationTargetDate);

      if (passNeedsMigration) {
        print('🔄 패스권 날짜 마이그레이션 실행: ${pass.id}');

        // 새로운 시작 날짜: 2025년 9월 1일
        final newStartDate = migrationTargetDate;

        // 새로운 종료 날짜 계산
        DateTime newEndDate;
        if (pass.passType == PassType.weekly) {
          newEndDate = newStartDate.add(const Duration(days: 7));
        } else {
          newEndDate = newStartDate.add(const Duration(days: 30));
        }

        // Firestore 업데이트
        await _firestore.collection(_collectionName).doc(pass.id).update({
          'startDate': Timestamp.fromDate(newStartDate),
          'endDate': Timestamp.fromDate(newEndDate),
          'migratedAt': Timestamp.fromDate(DateTime.now()),
        });

        // 업데이트된 패스권 객체 반환
        final updatedPass = pass.copyWith(
          startDate: newStartDate,
          endDate: newEndDate,
        );

        print(
            '✅ 패스권 날짜 마이그레이션 완료: ${pass.id} -> ${newStartDate.toString().substring(0, 10)} ~ ${newEndDate.toString().substring(0, 10)}');
        return updatedPass;
      }

      // 만료된 패스권만 상태 업데이트 (미래 패스권은 그대로 유지)
      if (pass.endDate.isBefore(now) && pass.status == PassStatus.active) {
        print('⏰ 만료된 패스권 상태 업데이트: ${pass.id}');
        await updatePassStatus(pass.id, PassStatus.expired);
        return pass.copyWith(status: PassStatus.expired);
      }

      // 미래 패스권이든 활성 패스권이든 모두 반환
      print(
          '✅ 유효한 패스권 반환: ${pass.id} (시작: ${pass.startDate.toString().substring(0, 10)})');
      return pass;
    } catch (e) {
      print('❌ 활성 패스권 조회 및 마이그레이션 실패: $e');
      return null;
    }
  }

  /// 사용자의 모든 패스권 히스토리 조회
  static Future<List<ThurryPassModel>> getPassHistory(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => ThurryPassModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('패스권 히스토리 조회 실패: $e');
      return [];
    }
  }

  /// 패스권 신청 및 생성
  static Future<ThurryPassModel?> createPass(
      PassApplicationRequest request) async {
    try {
      // 기존 활성 패스권 확인
      final existingPass = await getActivePass(request.userId);
      if (existingPass != null) {
        throw Exception('이미 활성화된 패스권이 있습니다.');
      }

      // 패스권 시작일 계산
      final now = DateTime.now();
      final targetDate = DateTime(2024, 9, 1); // 9월 1일 기준

      DateTime startDate;
      if (now.isBefore(targetDate)) {
        startDate = targetDate; // 9월 1일 이전이면 9월 1일부터
      } else {
        startDate = DateTime(now.year, now.month, now.day); // 당일부터
      }

      // 패스권 종료일 계산
      DateTime endDate;
      switch (request.passType) {
        case PassType.weekly:
          endDate = startDate.add(Duration(days: 7));
          break;
        case PassType.monthly:
          endDate = startDate.add(Duration(days: 30));
          break;
      }

      // 패스권 생성
      final passData = ThurryPassModel(
        id: '', // Firestore에서 자동 생성
        userId: request.userId,
        createdAt: now,
        startDate: startDate,
        endDate: endDate,
        passType: request.passType,
        isEventPass: request.isEventPass,
        status: PassStatus.active,
      );

      // Firestore에 저장
      final docRef = await _firestore
          .collection(_collectionName)
          .add(passData.toFirestore());

      return passData.copyWith(id: docRef.id);
    } catch (e) {
      print('패스권 생성 실패: $e');
      return null;
    }
  }

  /// 패스권 상태 업데이트
  static Future<bool> updatePassStatus(String passId, PassStatus status) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(passId)
          .update({'status': status.toString().split('.').last});
      return true;
    } catch (e) {
      print('패스권 상태 업데이트 실패: $e');
      return false;
    }
  }

  /// 만료된 패스권들 일괄 업데이트 (배치 작업용)
  static Future<void> updateExpiredPasses() async {
    try {
      final now = DateTime.now();
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('status', isEqualTo: 'active')
          .where('endDate', isLessThan: Timestamp.fromDate(now))
          .get();

      final batch = _firestore.batch();

      for (final doc in querySnapshot.docs) {
        batch.update(doc.reference, {'status': 'expired'});
      }

      await batch.commit();
      print('만료된 패스권 ${querySnapshot.docs.length}개 업데이트 완료');
    } catch (e) {
      print('만료된 패스권 업데이트 실패: $e');
    }
  }

  /// 패스권 통계 조회 (관리자용)
  static Future<Map<String, int>> getPassStatistics() async {
    try {
      final totalQuery =
          await _firestore.collection(_collectionName).count().get();
      final activeQuery = await _firestore
          .collection(_collectionName)
          .where('status', isEqualTo: 'active')
          .count()
          .get();
      final eventQuery = await _firestore
          .collection(_collectionName)
          .where('isEventPass', isEqualTo: true)
          .count()
          .get();

      return {
        'total': totalQuery.count ?? 0,
        'active': activeQuery.count ?? 0,
        'event': eventQuery.count ?? 0,
      };
    } catch (e) {
      print('패스권 통계 조회 실패: $e');
      return {
        'total': 0,
        'active': 0,
        'event': 0,
      };
    }
  }

  /// 2025년 9월 1일 이전 신청된 모든 패스권 일괄 마이그레이션
  static Future<void> migrateAllPreSeptemberPasses() async {
    try {
      final migrationTargetDate = DateTime(2025, 9, 1);

      print('🔄 2025년 9월 1일 이전 패스권 일괄 마이그레이션 시작...');

      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('status', isEqualTo: 'active')
          .where('createdAt',
              isLessThan: Timestamp.fromDate(migrationTargetDate))
          .get();

      if (querySnapshot.docs.isEmpty) {
        print('✅ 마이그레이션 대상 패스권 없음');
        return;
      }

      final batch = _firestore.batch();
      int migrationCount = 0;

      for (var doc in querySnapshot.docs) {
        final pass = ThurryPassModel.fromFirestore(doc);

        // 시작 날짜가 2025년 9월 1일 이전인 패스권만 마이그레이션
        if (pass.startDate.isBefore(migrationTargetDate)) {
          final newStartDate = migrationTargetDate;
          DateTime newEndDate;

          if (pass.passType == PassType.weekly) {
            newEndDate = newStartDate.add(const Duration(days: 7));
          } else {
            newEndDate = newStartDate.add(const Duration(days: 30));
          }

          batch.update(doc.reference, {
            'startDate': Timestamp.fromDate(newStartDate),
            'endDate': Timestamp.fromDate(newEndDate),
            'migratedAt': Timestamp.fromDate(DateTime.now()),
          });

          migrationCount++;
          print(
              '📅 마이그레이션: ${pass.id} -> ${newStartDate.toString().substring(0, 10)} ~ ${newEndDate.toString().substring(0, 10)}');
        }
      }

      if (migrationCount > 0) {
        await batch.commit();
        print('✅ 패스권 일괄 마이그레이션 완료: ${migrationCount}개 패스권 업데이트');
      } else {
        print('✅ 마이그레이션 대상 패스권 없음');
      }
    } catch (e) {
      print('❌ 패스권 일괄 마이그레이션 실패: $e');
    }
  }
}
