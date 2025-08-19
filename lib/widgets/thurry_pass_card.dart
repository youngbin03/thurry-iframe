import 'package:flutter/material.dart';
import '../theme/foundation/app_theme.dart';
import '../features/customer/models/thurry_pass_model.dart';

/// 떠리 패스권 카드 위젯
class ThurryPassCard extends StatelessWidget {
  final ThurryPassModel pass;
  final VoidCallback? onTap;
  final bool showDetails;
  final AppTheme theme;

  const ThurryPassCard({
    Key? key,
    required this.pass,
    this.onTap,
    this.showDetails = true,
    required this.theme,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _getCardColor(theme).withOpacity(0.3),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _getGradientColors(theme),
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: _buildCardContent(theme),
          ),
        ),
      ),
    );
  }

  /// 카드 내용 구성
  Widget _buildCardContent(AppTheme theme) {
    return Stack(
      children: [
        // 배경 패턴
        Positioned(
          right: -20,
          top: -20,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
        ),
        Positioned(
          right: 40,
          bottom: -30,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.05),
            ),
          ),
        ),

        // 메인 콘텐츠
        Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(theme),
              SizedBox(height: 16),
              _buildPassInfo(theme),
              if (showDetails) ...[
                SizedBox(height: 12),
                _buildDetails(theme),
              ],
              SizedBox(height: 16),
              _buildProgressBar(theme),
            ],
          ),
        ),
      ],
    );
  }

  /// 헤더 (제목 + 상태)
  Widget _buildHeader(AppTheme theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              '🍞',
              style: TextStyle(fontSize: 24),
            ),
            SizedBox(width: 8),
            Text(
              '떠리 패스권',
              style: theme.typo.headline2.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _getStatusColor().withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _getStatusColor().withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Text(
            _getStatusText(),
            style: theme.typo.body2.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  /// 패스권 기본 정보
  Widget _buildPassInfo(AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          pass.passTypeText,
          style: theme.typo.headline4.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 4),
        Text(
          '매일 무료빵 1개씩!',
          style: theme.typo.body1.copyWith(
            color: Colors.white.withOpacity(0.9),
          ),
        ),
        if (pass.isEventPass) ...[
          SizedBox(height: 4),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '🎉 이벤트 패스권',
              style: theme.typo.body2.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 상세 정보
  Widget _buildDetails(AppTheme theme) {
    return Column(
      children: [
        _buildDetailRow(
          theme,
          '시작일',
          _formatDate(pass.startDate),
        ),
        SizedBox(height: 4),
        _buildDetailRow(
          theme,
          '종료일',
          _formatDate(pass.endDate),
        ),
        if (pass.isActive) ...[
          SizedBox(height: 4),
          _buildDetailRow(
            theme,
            '남은 기간',
            '${pass.remainingDays}일',
            highlight: true,
          ),
        ],
      ],
    );
  }

  /// 상세 정보 행
  Widget _buildDetailRow(
    AppTheme theme,
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.typo.body2.copyWith(
            color: Colors.white.withOpacity(0.8),
          ),
        ),
        Text(
          value,
          style: theme.typo.body2.copyWith(
            color: highlight ? Colors.white : Colors.white.withOpacity(0.9),
            fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  /// 진행률 바
  Widget _buildProgressBar(AppTheme theme) {
    if (!pass.isActive) return SizedBox.shrink();

    final totalDays = pass.passType == PassType.weekly ? 7 : 30;
    final usedDays = totalDays - pass.remainingDays + 1;
    final progress = (usedDays / totalDays).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '사용 진행률',
              style: theme.typo.body2.copyWith(
                color: Colors.white.withOpacity(0.8),
              ),
            ),
            Text(
              '${(progress * 100).toInt()}%',
              style: theme.typo.body2.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        SizedBox(height: 8),
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  /// 패스권 상태에 따른 카드 색상
  Color _getCardColor(AppTheme theme) {
    switch (pass.status) {
      case PassStatus.active:
        return theme.color.primary;
      case PassStatus.expired:
        return theme.color.text.withOpacity(0.5);
      case PassStatus.cancelled:
        return theme.color.tertiary;
    }
  }

  /// 그라데이션 색상
  List<Color> _getGradientColors(AppTheme theme) {
    final baseColor = _getCardColor(theme);

    switch (pass.status) {
      case PassStatus.active:
        return [
          baseColor,
          baseColor.withOpacity(0.8),
        ];
      case PassStatus.expired:
        return [
          Colors.grey.shade600,
          Colors.grey.shade700,
        ];
      case PassStatus.cancelled:
        return [
          theme.color.tertiary,
          theme.color.tertiary.withOpacity(0.8),
        ];
    }
  }

  /// 상태 색상
  Color _getStatusColor() {
    switch (pass.status) {
      case PassStatus.active:
        return Colors.green;
      case PassStatus.expired:
        return Colors.orange;
      case PassStatus.cancelled:
        return Colors.red;
    }
  }

  /// 상태 텍스트
  String _getStatusText() {
    switch (pass.status) {
      case PassStatus.active:
        return pass.isActive ? '사용 중' : '대기 중';
      case PassStatus.expired:
        return '만료됨';
      case PassStatus.cancelled:
        return '취소됨';
    }
  }

  /// 날짜 포맷팅
  String _formatDate(DateTime date) {
    return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }
}

/// 간단한 패스권 요약 카드
class ThurryPassSummaryCard extends StatelessWidget {
  final ThurryPassModel? pass;
  final VoidCallback? onTap;
  final AppTheme theme;

  const ThurryPassSummaryCard({
    Key? key,
    this.pass,
    this.onTap,
    required this.theme,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 패스권이 없을 때만 "받기" 카드 표시
    if (pass == null) {
      return _buildNoPassCard(theme);
    }

    // 패스권이 있을 때는 패스권 정보 카드 표시
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.color.primary,
              theme.color.primary.withOpacity(0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text('🍞', style: TextStyle(fontSize: 32)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '떠리 패스권',
                    style: theme.typo.headline4.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    _getPassStatusText(),
                    style: theme.typo.body2.copyWith(
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  /// 패스권 상태 텍스트 (단순 버전)
  String _getPassStatusText() {
    final now = DateTime.now();

    // 미래에 시작하는 패스권
    if (pass!.startDate.isAfter(now)) {
      final daysUntilStart = pass!.startDate.difference(now).inDays + 1;
      return '${daysUntilStart}일 후 시작';
    }

    // 현재 활성인 패스권
    if (pass!.endDate.isAfter(now)) {
      final remainingDays = pass!.endDate.difference(now).inDays + 1;
      return '${remainingDays}일 남음';
    }

    // 만료된 패스권
    return '만료됨';
  }

  /// 패스권 없을 때 카드
  Widget _buildNoPassCard(AppTheme theme) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.color.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.color.hint.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.color.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.card_giftcard,
                color: theme.color.primary,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '떠리 패스권 받기',
                    style: theme.typo.headline4.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '카카오톡 공유하고 무료 패스권 받아보세요!',
                    style: theme.typo.body2.copyWith(
                      color: theme.color.subtext,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: theme.color.subtext,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
