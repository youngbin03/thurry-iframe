import 'package:cloud_firestore/cloud_firestore.dart';

/// 떠리 패스권 모델
class ThurryPassModel {
  final String id;
  final String userId;
  final DateTime createdAt;
  final DateTime startDate;
  final DateTime endDate;
  final PassType passType;
  final bool isEventPass; // 이벤트로 받은 패스권인지 여부
  final PassStatus status;

  ThurryPassModel({
    required this.id,
    required this.userId,
    required this.createdAt,
    required this.startDate,
    required this.endDate,
    required this.passType,
    required this.isEventPass,
    required this.status,
  });

  /// Firestore에서 데이터를 가져올 때 사용
  factory ThurryPassModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return ThurryPassModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      passType: PassType.values.firstWhere(
        (e) => e.toString().split('.').last == data['passType'],
        orElse: () => PassType.weekly,
      ),
      isEventPass: data['isEventPass'] ?? false,
      status: PassStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => PassStatus.active,
      ),
    );
  }

  /// Firestore에 저장할 때 사용
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'createdAt': Timestamp.fromDate(createdAt),
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'passType': passType.toString().split('.').last,
      'isEventPass': isEventPass,
      'status': status.toString().split('.').last,
    };
  }

  /// 패스권이 현재 활성 상태인지 확인
  bool get isActive {
    final now = DateTime.now();
    return status == PassStatus.active &&
        now.isAfter(startDate) &&
        now.isBefore(endDate);
  }

  /// 패스권 남은 일수 계산
  int get remainingDays {
    if (!isActive) return 0;
    final now = DateTime.now();
    final difference = endDate.difference(now);
    return difference.inDays + 1; // 당일도 포함
  }

  /// 패스권 타입별 한국어 텍스트
  String get passTypeText {
    switch (passType) {
      case PassType.weekly:
        return '일주일권';
      case PassType.monthly:
        return '한달권';
    }
  }

  /// 패스권 상태별 한국어 텍스트
  String get statusText {
    switch (status) {
      case PassStatus.active:
        return '활성';
      case PassStatus.expired:
        return '만료';
      case PassStatus.cancelled:
        return '취소';
    }
  }

  ThurryPassModel copyWith({
    String? id,
    String? userId,
    DateTime? createdAt,
    DateTime? startDate,
    DateTime? endDate,
    PassType? passType,
    bool? isEventPass,
    PassStatus? status,
  }) {
    return ThurryPassModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      passType: passType ?? this.passType,
      isEventPass: isEventPass ?? this.isEventPass,
      status: status ?? this.status,
    );
  }
}

/// 패스권 종류
enum PassType {
  weekly, // 일주일권
  monthly, // 한달권
}

/// 패스권 상태
enum PassStatus {
  active, // 활성
  expired, // 만료
  cancelled, // 취소
}

/// 패스권 신청 요청 모델
class PassApplicationRequest {
  final String userId;
  final PassType passType;
  final bool isEventPass;
  final String? referralCode; // 추천인 코드 (카카오톡 공유 시)

  PassApplicationRequest({
    required this.userId,
    required this.passType,
    required this.isEventPass,
    this.referralCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'passType': passType.toString().split('.').last,
      'isEventPass': isEventPass,
      'referralCode': referralCode,
      'requestedAt': Timestamp.now(),
    };
  }
}
