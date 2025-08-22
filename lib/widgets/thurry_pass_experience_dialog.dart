import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/theme_service.dart';

/// 떠리패스 체험 다이얼로그
class ThurryPassExperienceDialog extends StatefulWidget {
  final Future<void> Function()? onExperience;
  final Future<void> Function()? onLater;
  final Future<void> Function()? onClose;

  const ThurryPassExperienceDialog({
    Key? key,
    this.onExperience,
    this.onLater,
    this.onClose,
  }) : super(key: key);

  @override
  State<ThurryPassExperienceDialog> createState() =>
      _ThurryPassExperienceDialogState();

  /// 다이얼로그 표시
  static Future<void> show({
    required BuildContext context,
    Future<void> Function()? onExperience,
    Future<void> Function()? onLater,
    Future<void> Function()? onClose,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ThurryPassExperienceDialog(
        onExperience: onExperience,
        onLater: onLater,
        onClose: onClose,
      ),
    );
  }
}

class _ThurryPassExperienceDialogState
    extends State<ThurryPassExperienceDialog> {
  /// 다이얼로그 닫고 콜백 실행
  void _closeAndExecute(Future<void> Function()? callback) {
    // 다이얼로그 먼저 닫기
    Navigator.of(context).pop();

    // 콜백 실행
    callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.all(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 상단 이미지와 닫기 버튼
            Stack(
              children: [
                // 메인 이미지
                ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  child: Image.asset(
                    'assets/onboardings/page03.png',
                    width: double.infinity,
                    height: 360,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: double.infinity,
                        height: 320,
                        color: theme.color.primary.withOpacity(0.1),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.bakery_dining,
                                size: 80,
                                color: theme.color.primary,
                              ),
                              SizedBox(height: 16),
                              Text(
                                '떠리 패스권',
                                style: theme.typo.headline2.copyWith(
                                  color: theme.color.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // 닫기 버튼
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => _closeAndExecute(widget.onClose),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.4),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 하단 콘텐츠
            Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                children: [
                  // 체험하기 버튼
                  Container(
                    width: double.infinity,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.color.primary,
                          theme.color.primary.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ElevatedButton(
                      onPressed: () => _closeAndExecute(widget.onExperience),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '지금 바로 떠리패스 체험하기',
                            style: theme.typo.headline4.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 12),

                  // 다음에 보기 버튼
                  Container(
                    width: double.infinity,
                    height: 48,
                    child: TextButton(
                      onPressed: () => _closeAndExecute(widget.onLater),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.color.subtext,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        '다음에 하기',
                        style: theme.typo.body1.copyWith(
                          color: theme.color.subtext,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
