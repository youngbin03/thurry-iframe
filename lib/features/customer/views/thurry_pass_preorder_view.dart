import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/custom_toast.dart';
import '../../../core/services/firebase_auth_service.dart';
import '../services/thurry_pass_service.dart';
import '../models/thurry_pass_model.dart';
import '../../../services/kakao_share_service.dart';
import '../../../widgets/kakao_share_result_dialog.dart';

/// 떠리 패스권 사전예약 화면
class ThurryPassPreorderView extends StatefulWidget {
  const ThurryPassPreorderView({Key? key}) : super(key: key);

  @override
  State<ThurryPassPreorderView> createState() => _ThurryPassPreorderViewState();
}

class _ThurryPassPreorderViewState extends State<ThurryPassPreorderView> {
  ThurryPassModel? _currentPass;
  bool _isLoading = true;
  bool _isApplying = false;
  bool _isPreregistered = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentPass();
    _checkPreregistrationStatus();
  }

  /// 사전신청 상태 확인
  Future<void> _checkPreregistrationStatus() async {
    try {
      final authService = FirebaseAuthService();
      final userId = authService.getCurrentUserUid();
      if (userId == null || userId == 'guest') return;

      final database = FirebaseDatabase.instance;
      final preregRef = database.ref('preregistrations');
      final snapshot = await preregRef.child(userId).get();

      setState(() {
        _isPreregistered = snapshot.exists;
      });
    } catch (e) {
      print('사전신청 상태 확인 실패: $e');
    }
  }

  /// 사전신청 토글
  Future<void> _togglePreregistration() async {
    setState(() => _isApplying = true);

    try {
      final authService = FirebaseAuthService();
      final userId = authService.getCurrentUserUid();
      if (userId == null || userId == 'guest') {
        throw Exception('로그인이 필요합니다.');
      }

      final database = FirebaseDatabase.instance;
      final preregRef = database.ref('preregistrations');

      if (_isPreregistered) {
        // 사전신청 취소
        await preregRef.child(userId).remove();
        if (mounted) {
          showCustomToast(
            context: context,
            message: '사전신청이 취소되었습니다.',
            theme: context.read<ThemeService>().theme,
            isSuccess: true,
          );
        }
      } else {
        // 사전신청
        await preregRef.child(userId).set({
          'timestamp': ServerValue.timestamp,
          'userId': userId,
        });
        if (mounted) {
          showCustomToast(
            context: context,
            message: '사전신청이 완료되었습니다.',
            theme: context.read<ThemeService>().theme,
            isSuccess: true,
          );
        }
      }

      setState(() {
        _isPreregistered = !_isPreregistered;
      });
    } catch (e) {
      if (mounted) {
        showCustomToast(
          context: context,
          message: e.toString(),
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
    } finally {
      setState(() => _isApplying = false);
    }
  }

  /// 현재 활성 패스권 조회
  Future<void> _loadCurrentPass() async {
    setState(() => _isLoading = true);

    try {
      final authService = FirebaseAuthService();
      final userId = authService.getCurrentUserUid();
      if (userId != null && userId != 'guest') {
        // 마이그레이션을 포함한 패스권 조회
        final pass = await ThurryPassService.getActivePassWithMigration(userId);
        setState(() => _currentPass = pass);
      }
    } catch (e) {
      print('패스권 조회 실패: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// 카카오톡 공유하고 패스권 받기
  Future<void> _shareAndGetPass() async {
    setState(() => _isApplying = true);

    try {
      final authService = FirebaseAuthService();
      final userId = authService.getCurrentUserUid();
      final user = authService.getCurrentUser();
      final userName = user?.displayName ?? '사용자';

      if (userId == null || userId == 'guest') {
        throw Exception('로그인이 필요합니다.');
      }

      // 카카오톡 공유하기
      final shareSuccess = await KakaoShareService.shareThurryPassPreorder(
        userId: userId,
        userName: userName,
      );

      if (!shareSuccess) {
        throw Exception('카카오톡 공유에 실패했습니다.');
      }

      // 공유 성공 후 패스권 확인 (잠시 대기 후)
      await _checkPassAfterShare(userId);
    } catch (e) {
      if (mounted) {
        await KakaoShareResultDialog.showFailure(
          context: context,
          theme: context.read<ThemeService>().theme,
          title: '😅 공유 실패',
          message: '카카오톡 공유 중 문제가 발생했어요.\n다시 시도해주세요!',
        );
      }
    } finally {
      setState(() => _isApplying = false);
    }
  }

  /// 공유 후 패스권 확인
  Future<void> _checkPassAfterShare(String userId) async {
    // 웹훅 처리를 위해 3초 대기
    await Future.delayed(Duration(seconds: 3));

    try {
      // 패스권 재조회
      final pass = await ThurryPassService.getActivePassWithMigration(userId);

      if (mounted) {
        if (pass != null) {
          // 패스권 발급 성공
          setState(() {
            _currentPass = pass;
          });

          await KakaoShareResultDialog.showSuccess(
            context: context,
            theme: context.read<ThemeService>().theme,
            onConfirm: () {
              // 성공 시 패스권 상세 정보로 이동
              _loadCurrentPass();
            },
          );
        } else {
          // 패스권 확인되지 않음 (웹훅 지연 가능성)
          await KakaoShareResultDialog.showFailure(
            context: context,
            theme: context.read<ThemeService>().theme,
            title: '⏰ 확인 중...',
            message: '카카오톡 공유를 확인하고 있어요.\n잠시 후 앱을 다시 확인해주세요!',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        await KakaoShareResultDialog.showFailure(
          context: context,
          theme: context.read<ThemeService>().theme,
          title: '😅 확인 실패',
          message: '패스권 확인 중 문제가 발생했어요.\n잠시 후 다시 확인해주세요!',
        );
      }
    }
  }

  /// 직접 패스권 신청하기 (테스트용 - 실제로는 결제 연동)
  Future<void> _applyDirectly() async {
    setState(() => _isApplying = true);

    try {
      final authService = FirebaseAuthService();
      final userId = authService.getCurrentUserUid();
      if (userId == null || userId == 'guest') {
        throw Exception('로그인이 필요합니다.');
      }

      final request = PassApplicationRequest(
        userId: userId,
        passType: PassType.weekly,
        isEventPass: false, // 직접 신청은 이벤트 패스가 아님
      );

      final newPass = await ThurryPassService.createPass(request);

      if (newPass != null) {
        setState(() => _currentPass = newPass);

        if (mounted) {
          showCustomToast(
            context: context,
            message: '떠리 패스권이 발급되었습니다!',
            theme: context.read<ThemeService>().theme,
            isSuccess: true,
          );
        }
      } else {
        throw Exception('패스권 발급에 실패했습니다.');
      }
    } catch (e) {
      if (mounted) {
        showCustomToast(
          context: context,
          message: e.toString(),
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
    } finally {
      setState(() => _isApplying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      backgroundColor: theme.color.surface,
      appBar: AppBar(
        title: Text(
          '떠리 패스권',
          style: theme.typo.headline2.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: theme.color.surface,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _currentPass != null
              ? _buildHasPassView(theme)
              : _buildNoPassView(theme),
    );
  }

  /// 패스권이 있을 때의 뷰
  Widget _buildHasPassView(AppTheme theme) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 이벤트 알림 (패스권 보유자용)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            margin: EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: theme.color.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.color.primary.withOpacity(0.15),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.celebration,
                  color: theme.color.primary,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '9월 1일부터 떠리패스권 혜택이 시작됩니다! 🎉',
                    style: theme.typo.body2.copyWith(
                      color: theme.color.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 현재 패스권 정보
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20),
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
              boxShadow: [
                BoxShadow(
                  color: theme.color.primary.withOpacity(0.3),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '🍞 떠리 패스권',
                      style: theme.typo.headline2.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _currentPass!.passTypeText,
                        style: theme.typo.body2.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Text(
                  '매일 무료빵 1개씩!',
                  style: theme.typo.headline4.copyWith(
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '남은 기간: ${_currentPass!.remainingDays}일',
                  style: theme.typo.body1.copyWith(
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '${_formatDate(_currentPass!.startDate)} ~ ${_formatDate(_currentPass!.endDate)}',
                  style: theme.typo.body2.copyWith(
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 24),

          // 친구 초대하기 섹션
          _buildInviteFriendsSection(theme),
        ],
      ),
    );
  }

  /// 패스권이 없을 때의 뷰
  Widget _buildNoPassView(AppTheme theme) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더 이미지/아이콘
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/onboardings/page03.png',
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),

          SizedBox(height: 24),

          // 9월 1일 이벤트 시작 안내
          // Container(
          //   width: double.infinity,
          //   padding: EdgeInsets.all(20),
          //   decoration: BoxDecoration(
          //     gradient: LinearGradient(
          //       colors: [
          //         theme.color.primary.withOpacity(0.1),
          //         theme.color.primary.withOpacity(0.05),
          //       ],
          //       begin: Alignment.topLeft,
          //       end: Alignment.bottomRight,
          //     ),
          //     borderRadius: BorderRadius.circular(16),
          //     border: Border.all(
          //       color: theme.color.primary.withOpacity(0.2),
          //       width: 1,
          //     ),
          //   ),
          //   child: Column(
          //     children: [
          //       Row(
          //         children: [
          //           Container(
          //             padding: EdgeInsets.all(8),
          //             decoration: BoxDecoration(
          //               color: Colors.white,
          //               borderRadius: BorderRadius.circular(8),
          //             ),
          //             child: Icon(
          //               Icons.celebration,
          //               color: theme.color.primary,
          //               size: 24,
          //             ),
          //           ),
          //           SizedBox(width: 12),
          //           Expanded(
          //             child: Column(
          //               crossAxisAlignment: CrossAxisAlignment.start,
          //               children: [
          //                 Text(
          //                   '이벤트 시작 예정',
          //                   style: theme.typo.headline4.copyWith(
          //                     fontWeight: FontWeight.bold,
          //                     color: theme.color.primary,
          //                   ),
          //                 ),
          //                 SizedBox(height: 4),
          //                 Text(
          //                   '2024년 9월 8일부터',
          //                   style: theme.typo.body1.copyWith(
          //                     color: theme.color.text,
          //                     fontWeight: FontWeight.w600,
          //                   ),
          //                 ),
          //               ],
          //             ),
          //           ),
          //         ],
          //       ),
          //       SizedBox(height: 16),
          //       Container(
          //         width: double.infinity,
          //         padding: EdgeInsets.all(12),
          //         decoration: BoxDecoration(
          //           color: Colors.white.withOpacity(0.8),
          //           borderRadius: BorderRadius.circular(12),
          //         ),
          //         child: Text(
          //           '떠리 패스권 서비스가 곧 시작됩니다!\n성동구 베이커리 할인 혜택을 놓치지 마세요.',
          //           style: theme.typo.body2.copyWith(
          //             color: theme.color.text,
          //             height: 1.4,
          //           ),
          //           textAlign: TextAlign.center,
          //         ),
          //       ),
          //     ],
          //   ),
          // ),

          SizedBox(height: 16),

          // 혜택 안내
          Row(
            children: [
              Text(
                '성동구',
                style: theme.typo.headline2.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.color.primary,
                ),
              ),
              Text(
                '에 있는 사람이라면 누구나',
                style: theme.typo.headline3.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.color.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '첫구매 ',
                      style: theme.typo.headline2,
                    ),
                    Text(
                      '6900원',
                      style: theme.typo.headline2.copyWith(
                        decoration: TextDecoration.lineThrough,
                        decorationColor: theme.color.subtext.withOpacity(0.6),
                        color: theme.color.subtext,
                      ),
                    ),
                    Text(
                      ' → ',
                      style: theme.typo.headline2.copyWith(
                        color: theme.color.primary,
                      ),
                    ),
                    Text(
                      '990원',
                      style: theme.typo.headline2.copyWith(
                        color: theme.color.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  '마감시간 매일 무료빵 1개씩 얻어가세요',
                  style: theme.typo.body1.copyWith(
                    color: theme.color.text,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          SizedBox(height: 12),

          // 사전신청 버튼
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: _isApplying ? null : _togglePreregistration,
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.resolveWith((states) =>
                    _isPreregistered
                        ? theme.color.hint.withOpacity(0.2)
                        : theme.color.primary),
                foregroundColor: MaterialStateProperty.resolveWith((states) =>
                    _isPreregistered
                        ? theme.color.subtext
                        : theme.color.onPrimary),
                shape: MaterialStateProperty.all(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                elevation: MaterialStateProperty.all(0),
                overlayColor: MaterialStateProperty.all(Colors.transparent),
                shadowColor: MaterialStateProperty.all(Colors.transparent),
                splashFactory: NoSplash.splashFactory,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 12),
                  Text(
                    _isPreregistered ? '사전신청 취소하기' : '떠리 패스 사전신청하기',
                    style: theme.typo.headline3.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _isPreregistered
                          ? theme.color.text
                          : theme.color.onPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 16),
        ],
      ),
    );
  }

  /// 친구 초대하기 섹션
  Widget _buildInviteFriendsSection(AppTheme theme) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.color.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.color.hint.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.card_giftcard,
                color: theme.color.primary,
              ),
              SizedBox(width: 8),
              Text(
                '친구 초대하기',
                style: theme.typo.headline4.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            '친구를 초대하고 함께 떠리 패스권 혜택을 받아보세요!',
            style: theme.typo.body2.copyWith(
              color: theme.color.subtext,
            ),
          ),
          SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isApplying ? null : _shareAndGetPass,
              icon: SvgPicture.asset(
                'assets/icons/kakao_logo.svg',
                width: 20,
                height: 20,
              ),
              label: Text('카카오톡으로 초대하기'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFFFE812),
                foregroundColor: Colors.black87,
                padding: EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 날짜 포맷팅
  String _formatDate(DateTime date) {
    return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }
}
