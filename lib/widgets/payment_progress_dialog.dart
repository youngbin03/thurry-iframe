import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/theme_service.dart';
import '../theme/foundation/app_theme.dart';

/// 결제 진행 상황을 보여주는 다이얼로그
class PaymentProgressDialog extends StatefulWidget {
  final PaymentState state;
  final String? message;
  final VoidCallback? onClose;

  const PaymentProgressDialog({
    Key? key,
    required this.state,
    this.message,
    this.onClose,
  }) : super(key: key);

  @override
  State<PaymentProgressDialog> createState() => _PaymentProgressDialogState();

  /// 결제 진행 다이얼로그 표시
  static Future<void> show(
    BuildContext context, {
    required PaymentState state,
    String? message,
    VoidCallback? onClose,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PaymentProgressDialog(
        state: state,
        message: message,
        onClose: onClose,
      ),
    );
  }
}

class _PaymentProgressDialogState extends State<PaymentProgressDialog>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  late AnimationController _scaleController;
  late Animation<double> _waveAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // 파도 애니메이션 컨트롤러
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // 스케일 애니메이션 컨트롤러
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _waveAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _waveController,
      curve: Curves.easeInOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    // 로딩 상태일 때만 파도 애니메이션 실행
    if (widget.state == PaymentState.verifying) {
      _waveController.repeat();
    }

    // 스케일 애니메이션 시작
    _scaleController.forward();
  }

  @override
  void didUpdateWidget(PaymentProgressDialog oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 상태 변경 시 애니메이션 조정
    if (oldWidget.state != widget.state) {
      if (widget.state == PaymentState.verifying) {
        _waveController.repeat();
      } else {
        _waveController.stop();
      }
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeService>().theme;
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 375;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              padding: EdgeInsets.all(isSmallScreen ? 24 : 32),
              decoration: BoxDecoration(
                color: theme.color.surface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 이미지 및 로딩 애니메이션
                  _buildImageSection(theme),

                  SizedBox(height: isSmallScreen ? 8 : 10),

                  // 상태 텍스트
                  Text(
                    _getStateTitle(),
                    style: theme.typo.headline2.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _getStateColor(theme),
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 8),

                  // 상세 메시지
                  if (widget.message != null)
                    Text(
                      widget.message!,
                      style: theme.typo.body2.copyWith(
                        color: theme.color.subtext,
                      ),
                      textAlign: TextAlign.center,
                    ),

                  // 닫기 버튼 (성공/실패 시에만)
                  if (widget.state != PaymentState.verifying) ...[
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onClose?.call();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.color.primary,
                          foregroundColor: theme.color.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          '확인',
                          style: theme.typo.headline3.copyWith(
                            color: theme.color.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildImageSection(AppTheme theme) {
    return SizedBox(
      width: 140,
      height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 파도 애니메이션 (로딩 상태일 때만)
          if (widget.state == PaymentState.verifying)
            AnimatedBuilder(
              animation: _waveAnimation,
              builder: (context, child) {
                return CustomPaint(
                  size: const Size(140, 140),
                  painter: WaveLoadingPainter(
                    animationValue: _waveAnimation.value,
                    color: theme.color.primary,
                  ),
                );
              },
            ),

          // 메인 이미지
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.color.surface,
            ),
            child: ClipOval(
              child: Image.asset(
                _getStateImage(),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.color.hint.withOpacity(0.1),
                    ),
                    child: Icon(
                      _getStateIcon(),
                      size: 50,
                      color: _getStateColor(theme),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getStateImage() {
    switch (widget.state) {
      case PaymentState.verifying:
        return 'assets/images/donut_hi.png';
      case PaymentState.success:
        return 'assets/images/donut_enjoy.png';
      case PaymentState.failed:
        return 'assets/images/donut_sorry.png';
    }
  }

  IconData _getStateIcon() {
    switch (widget.state) {
      case PaymentState.verifying:
        return Icons.payment;
      case PaymentState.success:
        return Icons.check_circle;
      case PaymentState.failed:
        return Icons.error;
    }
  }

  String _getStateTitle() {
    switch (widget.state) {
      case PaymentState.verifying:
        return '결제를 확인하고 있어요';
      case PaymentState.success:
        return '결제가 완료되었어요!';
      case PaymentState.failed:
        return '결제에 실패했어요';
    }
  }

  Color _getStateColor(AppTheme theme) {
    switch (widget.state) {
      case PaymentState.verifying:
        return theme.color.primary;
      case PaymentState.success:
        return Colors.green;
      case PaymentState.failed:
        return theme.color.tertiary;
    }
  }
}

/// 파도 로딩 애니메이션 페인터
class WaveLoadingPainter extends CustomPainter {
  final double animationValue;
  final Color color;

  WaveLoadingPainter({
    required this.animationValue,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final center = Offset(size.width / 2, size.height / 2);

    // 3개의 파도 원 그리기
    for (int i = 0; i < 3; i++) {
      final progress = (animationValue + i * 0.3) % 1.0;
      final radius = progress * (size.width / 2);
      final opacity = (1.0 - progress).clamp(0.0, 1.0);

      paint.color = color.withOpacity(opacity * 0.4);

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// 결제 상태 열거형
enum PaymentState {
  verifying, // 결제 확인 중
  success, // 결제 성공
  failed, // 결제 실패
}
