import 'package:flutter/material.dart';
import '../theme/foundation/app_theme.dart';

/// 카카오톡 공유 결과 다이얼로그
class KakaoShareResultDialog extends StatelessWidget {
  final bool isSuccess;
  final String title;
  final String message;
  final VoidCallback? onConfirm;
  final AppTheme theme;

  const KakaoShareResultDialog({
    Key? key,
    required this.isSuccess,
    required this.title,
    required this.message,
    this.onConfirm,
    required this.theme,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 결과 이미지
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: isSuccess
                    ? theme.color.primary.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(60),
              ),
              child: Center(
                child: Image.asset(
                  isSuccess
                      ? 'assets/images/bread_okay.png'
                      : 'assets/images/donut_sorry.png',
                  width: 80,
                  height: 80,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    // 이미지 로드 실패시 아이콘으로 대체
                    return Icon(
                      isSuccess ? Icons.check_circle : Icons.error,
                      size: 80,
                      color: isSuccess ? theme.color.primary : Colors.orange,
                    );
                  },
                ),
              ),
            ),

            SizedBox(height: 24),

            // 제목
            Text(
              title,
              style: theme.typo.headline2.copyWith(
                color: theme.color.text,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: 12),

            // 메시지
            Text(
              message,
              style: theme.typo.body1.copyWith(
                color: theme.color.subtext,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: 32),

            // 확인 버튼
            Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isSuccess
                      ? [
                          theme.color.primary,
                          theme.color.primary.withOpacity(0.8),
                        ]
                      : [
                          Colors.orange,
                          Colors.orange.withOpacity(0.8),
                        ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  if (onConfirm != null) {
                    onConfirm!();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  '확인',
                  style: theme.typo.headline4.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 성공 다이얼로그 표시
  static Future<void> showSuccess({
    required BuildContext context,
    required AppTheme theme,
    String? title,
    String? message,
    VoidCallback? onConfirm,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => KakaoShareResultDialog(
        isSuccess: true,
        title: title ?? '공유를 완료했어요!',
        message: message ?? '초대가 성공적으로 완료되었어요.\n떠리 패스권이 발급되었어요!',
        onConfirm: onConfirm,
        theme: theme,
      ),
    );
  }

  /// 실패 다이얼로그 표시
  static Future<void> showFailure({
    required BuildContext context,
    required AppTheme theme,
    String? title,
    String? message,
    VoidCallback? onConfirm,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => KakaoShareResultDialog(
        isSuccess: false,
        title: title ?? '😅 공유 확인 중...',
        message: message ?? '카카오톡 공유를 확인하고 있어요.\n잠시 후 다시 시도해주세요!',
        onConfirm: onConfirm,
        theme: theme,
      ),
    );
  }
}
