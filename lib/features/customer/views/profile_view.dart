import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/custom_toast.dart';
import 'package:settings_ui/settings_ui.dart';
import 'profile_settings_view.dart';
import '../../manager/views/manager_main_view.dart';
import '../../auth/views/login_view.dart';
import '../../../theme/foundation/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../widgets/thurry_pass_card.dart';
import '../services/thurry_pass_service.dart';
import '../models/thurry_pass_model.dart';
import 'thurry_pass_preorder_view.dart';

// 티켓 모양 클리퍼 (양옆에 반원형 구멍)
class TicketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final radius = 15.0; // 구멍 크기
    final centerY = size.height * 0.5; // 중앙 위치

    // 좌상단에서 시작
    path.moveTo(radius, 0);

    // 상단 라인 (우상단까지)
    path.lineTo(size.width - radius, 0);

    // 우상단 모서리
    path.arcToPoint(
      Offset(size.width, radius),
      radius: Radius.circular(radius),
    );

    // 우측 상단에서 구멍 시작점까지
    path.lineTo(size.width, centerY - radius);

    // 우측 반원형 구멍 (안쪽으로 들어감)
    path.arcToPoint(
      Offset(size.width, centerY + radius),
      radius: Radius.circular(radius),
      clockwise: false,
    );

    // 우측 구멍에서 우하단 모서리까지
    path.lineTo(size.width, size.height - radius);

    // 우하단 모서리
    path.arcToPoint(
      Offset(size.width - radius, size.height),
      radius: Radius.circular(radius),
    );

    // 하단 라인 (좌하단까지)
    path.lineTo(radius, size.height);

    // 좌하단 모서리
    path.arcToPoint(
      Offset(0, size.height - radius),
      radius: Radius.circular(radius),
    );

    // 좌측 하단에서 구멍 끝점까지
    path.lineTo(0, centerY + radius);

    // 좌측 반원형 구멍 (안쪽으로 들어감)
    path.arcToPoint(
      Offset(0, centerY - radius),
      radius: Radius.circular(radius),
      clockwise: false,
    );

    // 좌측 구멍에서 좌상단 모서리까지
    path.lineTo(0, radius);

    // 좌상단 모서리
    path.arcToPoint(
      Offset(radius, 0),
      radius: Radius.circular(radius),
    );

    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  String? _userName;
  String? _userId;

  String? _loginType;
  String? _userRole;
  String? _approvalStatus;
  String? _storeId;
  int _savedAmount = 0;
  int _donatedAmount = 0;
  int _rescuedBreadCount = 0;

  // 떠리 패스 관련
  bool _hasThurryPass = false;
  String _passType = ''; // 'weekly' 또는 'monthly'
  DateTime? _passStartDate;
  DateTime? _passEndDate;
  bool _isPassPressed = false;
  ThurryPassModel? _currentPass;

  // 애니메이션 관련
  late AnimationController _gradientAnimationController;
  late Animation<double> _gradientAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // 앱 생명주기 관찰자 등록

    // 그라데이션 애니메이션 초기화
    _gradientAnimationController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );
    _gradientAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _gradientAnimationController,
      curve: Curves.easeInOut,
    ));

    // 무한 반복 애니메이션 시작
    _gradientAnimationController.repeat(reverse: true);

    // 패스권 로딩을 최우선으로 실행 (병렬 처리)
    _initializeData();
  }

  /// 데이터 초기화 - 패스권을 우선적으로 로딩
  Future<void> _initializeData() async {
    // 패스권 로딩을 가장 먼저 실행
    await _loadCurrentPass();

    // 나머지 데이터는 병렬로 로딩
    await Future.wait([
      _loadUserData(),
      _calculateSavingsAndDonations(),
      _loadThurryPassInfo(),
    ]);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); // 관찰자 해제
    _gradientAnimationController.dispose(); // 애니메이션 컨트롤러 해제
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // 앱이 포그라운드로 돌아올 때 패스권 정보 새로고침
    if (state == AppLifecycleState.resumed) {
      print('📱 앱이 포그라운드로 복귀, 패스권 정보 새로고침');
      _loadCurrentPass();
    }
  }

  Future<void> _loadUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final database = FirebaseDatabase.instance;
        final userRef = database.ref('users/${user.uid}');
        final snapshot = await userRef.get();

        if (snapshot.exists && snapshot.value != null) {
          final userData = snapshot.value as Map<dynamic, dynamic>?;
          if (userData != null) {
            setState(() {
              _userName = userData['name'] ?? '사용자';
              _userId = user.uid; // 사용자 ID 저장
              _loginType = userData['loginType'] ?? '';

              _userRole = userData['role'] ?? '';
              _approvalStatus = userData['approvalStatus'] ?? '';
              _storeId = userData['storeId'] ?? '';
            });
          }
        } else {
          // 사용자 데이터가 없는 경우에도 기본값 설정
          setState(() {
            _userName = '사용자';
            _userId = user.uid;
            _loginType = '';
            _userRole = '';
            _approvalStatus = '';
            _storeId = '';
          });
        }
      }
    } catch (e) {
      print('사용자 데이터 로드 중 오류: $e');
    }
  }

  // 프로필 이미지 선택 로직
  String _getProfileImagePath() {
    // 게스트 사용자인 경우 기본 아이콘 사용
    if (_loginType == null || _loginType == 'guest') {
      return '';
    }

    // 역할이 manager 또는 staff인 경우
    if (_userRole == 'manager' || _userRole == 'staff') {
      return 'assets/images/scon_profile.png';
    }

    // 고객인 경우 로그인 방법에 따라 분기
    switch (_loginType) {
      case 'kakao':
        return 'assets/images/bread_profile.png';
      case 'apple':
        return 'assets/images/donut_profile.png';
      default:
        return '';
    }
  }

  // 사용자 ID 복사 함수
  void _copyUserId(BuildContext context, AppTheme theme) {
    if (_userId != null) {
      Clipboard.setData(ClipboardData(text: _userId!));
      showCustomToast(
        context: context,
        message: '사용자 ID가 복사되었습니다',
        theme: theme,
        isSuccess: true,
      );
    }
  }

  // 패스권 사전예약 화면으로 이동
  void _navigateToPassPreorder() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ThurryPassPreorderView(),
      ),
    ).then((_) {
      // 화면에서 돌아왔을 때 패스권 정보 새로고침
      _loadCurrentPass();
    });
  }

  // 카카오채널 열기 함수
  Future<void> _openKakaoChannel() async {
    const kakaoChannelUrl = 'http://pf.kakao.com/_XFxoVn';

    try {
      final uri = Uri.parse(kakaoChannelUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        if (!mounted) return;
        showCustomToast(
          context: context,
          message: '카카오채널을 열 수 없습니다',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
    } catch (e) {
      print('카카오채널 열기 실패: $e');
      if (!mounted) return;
      showCustomToast(
        context: context,
        message: '카카오채널 연결에 실패했습니다',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  // 현재 패스권 로딩
  Future<void> _loadCurrentPass() async {
    try {
      // 사용자 ID가 없으면 즉시 반환
      if (_userId == null) {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) return;
        _userId = user.uid;
      }

      print('🔄 패스권 로딩 시작: $_userId');

      // 패스권 조회 및 날짜 마이그레이션 동시 실행
      final pass = await ThurryPassService.getActivePassWithMigration(_userId!);

      if (mounted) {
        setState(() {
          _currentPass = pass;
          _hasThurryPass = pass != null;
          if (pass != null) {
            _passType = pass.passType.toString().split('.').last;
            _passStartDate = pass.startDate;
            _passEndDate = pass.endDate;

            // 패스권 상태 로그 (단순 버전)
            final now = DateTime.now();
            if (pass.startDate.isAfter(now)) {
              final daysUntilStart = pass.startDate.difference(now).inDays + 1;
              print('✅ 미래 패스권 로딩 완료: ${pass.id}, ${daysUntilStart}일 후 시작');
            } else if (pass.endDate.isAfter(now)) {
              final remainingDays = pass.endDate.difference(now).inDays + 1;
              print('✅ 활성 패스권 로딩 완료: ${pass.id}, ${remainingDays}일 남음');
            } else {
              print('✅ 만료된 패스권: ${pass.id}');
            }
          } else {
            print('❌ 유효한 패스권 없음');
          }
        });
      }
    } catch (e) {
      print('❌ 패스권 로딩 실패: $e');
      if (mounted) {
        setState(() {
          _currentPass = null;
          _hasThurryPass = false;
        });
      }
    }
  }

  // 절약 및 기부 금액 계산
  Future<void> _calculateSavingsAndDonations() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final database = FirebaseDatabase.instance;
        final reservationsRef = database.ref('reservations');

        // 사용자의 완료된 예약 내역 조회
        final query = reservationsRef.orderByChild('userId').equalTo(user.uid);

        final snapshot = await query.get();

        if (snapshot.exists && snapshot.value != null) {
          int totalAmount = 0;
          final reservationsData = snapshot.value as Map<dynamic, dynamic>?;

          int breadCount = 0;
          if (reservationsData != null) {
            reservationsData.forEach((key, value) {
              if (value is Map && value['status'] == 'completed') {
                final amount = value['totalAmount'] as int? ?? 0;
                totalAmount += amount;
                breadCount++; // 완료된 주문 1건 = 구출한 빵 1개
              }
            });

            // 30% 절약 금액 계산 (70% 가격으로 구매했다고 가정)
            final savedAmount = (totalAmount * 0.3 / 0.7).round();

            setState(() {
              _savedAmount = savedAmount;
              _donatedAmount = 0; // 기부 금액은 현재 0원으로 설정
              _rescuedBreadCount = breadCount;
            });
          }
        } else {
          // 데이터가 없는 경우 기본값 설정
          setState(() {
            _savedAmount = 0;
            _donatedAmount = 0;
            _rescuedBreadCount = 0;
          });
        }
      }
    } catch (e) {
      print('절약/기부 금액 계산 중 오류: $e');
      setState(() {
        _savedAmount = 0;
        _donatedAmount = 0;
        _rescuedBreadCount = 0;
      });
    }
  }

  // 쿠폰 섹션 위젯
  Widget _buildCouponSection(AppTheme theme) {
    return Column(
      children: [
        // 쿠폰 등록하기
        _buildCouponCard(
          theme: theme,
          title: '쿠폰 등록하기',
          subtitle: '8자리 쿠폰 코드 (대소문자 구분 안함)',
          icon: Icons.confirmation_number,
          onTap: () => _showCouponRegistrationDialog(context),
        ),
        const SizedBox(height: 12),
        // 할인 쿠폰 받기 (친구 초대 이벤트)
        _buildCouponCard(
          theme: theme,
          title: '할인 쿠폰 받기',
          subtitle: '친구 초대 이벤트',
          onTap: () => _openKakaoChannel(),
        ),
        const SizedBox(height: 12),
        // 무료 패스권 받기 (오픈 이벤트)
        _buildCouponCard(
          theme: theme,
          title: '무료 패스권 받기',
          subtitle: '오픈 이벤트',
          onTap: () => _openKakaoChannel(),
        ),
      ],
    );
  }

  // 개별 쿠폰 카드 위젯
  Widget _buildCouponCard({
    required AppTheme theme,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.color.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.color.hint.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // 아이콘
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.color.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon ?? Icons.card_giftcard,
                color: theme.color.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            // 텍스트 영역
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.typo.body1.copyWith(
                      color: theme.color.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.typo.body2.copyWith(
                      color: theme.color.subtext,
                    ),
                  ),
                ],
              ),
            ),
            // 화살표 아이콘
            Icon(
              Icons.chevron_right,
              color: theme.color.hint,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // 떠리 패스 정보 로드
  Future<void> _loadThurryPassInfo() async {
    try {
      // 테스트용 일주일권 데이터
      final now = DateTime.now();
      final startDate = now.subtract(const Duration(days: 2)); // 2일 전 시작
      final endDate = now.add(const Duration(days: 5)); // 5일 후 만료

      setState(() {
        _hasThurryPass = true;
        _passType = 'weekly';
        _passStartDate = startDate;
        _passEndDate = endDate;
      });
    } catch (e) {
      print('떠리 패스 정보 로드 중 오류: $e');
      setState(() {
        _hasThurryPass = false;
        _passType = '';
        _passStartDate = null;
        _passEndDate = null;
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final email = currentUser?.email ?? ' ';

      await FirebaseAuth.instance.signOut();
      debugPrint('[$email] 계정으로부터 로그아웃 성공');

      if (!mounted) return;

      // pushReplacement 대신 pushAndRemoveUntil 사용
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginView()),
        (route) => false, // 모든 이전 라우트 제거
      );
    } catch (e) {
      if (!mounted) return;

      showCustomToast(
        context: context,
        message: '로그아웃에 실패했습니다. 다시 시도해주세요.',
        theme: context.watch<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  // 게스트 여부 확인
  bool get _isGuestMode => FirebaseAuth.instance.currentUser == null;

  // 로그인으로 이동
  void _navigateToLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginView()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('프로필', style: theme.typo.headline1),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: IconButton(
              icon: Icon(Icons.settings, color: theme.color.text),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProfileSettingsView(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      body: _isGuestMode
          ? _buildGuestView(theme)
          : Column(
              children: [
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: SettingsList(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16),
                      lightTheme: SettingsThemeData(
                        settingsListBackground: Colors.white,
                        dividerColor: Colors.white,
                        tileDescriptionTextColor: theme.color.subtext,
                        titleTextColor: theme.color.text,
                        leadingIconsColor: theme.color.primary,
                        settingsTileTextColor: theme.color.text,
                        tileHighlightColor:
                            theme.color.primary.withOpacity(0.05),
                      ),
                      sections: [
                        SettingsSection(
                          margin:
                              const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 0),
                          tiles: [
                            CustomSettingsTile(
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color:
                                        theme.color.secondary.withOpacity(0.3),
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 16,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 30,
                                      backgroundColor:
                                          theme.color.primary.withOpacity(0.1),
                                      child: _getProfileImagePath().isNotEmpty
                                          ? ClipOval(
                                              child: Image.asset(
                                                _getProfileImagePath(),
                                                width: 50,
                                                height: 50,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error,
                                                    stackTrace) {
                                                  return Icon(
                                                    Icons.person,
                                                    color: theme.color.primary,
                                                    size: 36,
                                                  );
                                                },
                                              ),
                                            )
                                          : Icon(
                                              Icons.person,
                                              color: theme.color.primary,
                                              size: 36,
                                            ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _userName ?? '사용자',
                                            style: theme.typo.headline2,
                                          ),
                                          if (_userId != null) ...[
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                GestureDetector(
                                                  onTap: () => _copyUserId(
                                                      context, theme),
                                                  child: Icon(
                                                    Icons.copy,
                                                    size: 14,
                                                    color: theme.color.hint,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: GestureDetector(
                                                    onTap: () => _copyUserId(
                                                        context, theme),
                                                    child: Text(
                                                      'ID: ${_userId!.length > 8 ? _userId!.substring(0, 8) : _userId!}',
                                                      style: theme.typo.body2
                                                          .copyWith(
                                                        color: theme.color.hint,
                                                        fontFamily: 'monospace',
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.edit,
                                          color: theme.color.primary),
                                      onPressed: () =>
                                          _showEditNameDialog(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // 절약/기부 금액 카드
                        SettingsSection(
                          margin:
                              const EdgeInsetsDirectional.fromSTEB(0, 0, 0, 0),
                          tiles: [
                            CustomSettingsTile(
                              child: _buildSavingsAndDonationCard(theme),
                            ),
                          ],
                        ),

                        // 떠리 패스 카드
                        SettingsSection(
                          margin:
                              const EdgeInsetsDirectional.fromSTEB(0, 0, 0, 0),
                          tiles: [
                            CustomSettingsTile(
                              child: ThurryPassSummaryCard(
                                pass: _currentPass,
                                onTap: () => _navigateToPassPreorder(),
                                theme: theme,
                              ),
                            ),
                          ],
                        ),

                        // 쿠폰 섹션
                        SettingsSection(
                          title: Text(
                            '쿠폰',
                            style: theme.typo.headline3.copyWith(
                              color: theme.color.text,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          tiles: [
                            CustomSettingsTile(
                              child: _buildCouponSection(theme),
                            ),
                          ],
                          margin:
                              const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 8),
                        ),

                        // 사장님뷰로 돌아가기 버튼 (manager, staff 역할인 경우에만 표시)
                        if (_userRole == 'manager' || _userRole == 'staff') ...[
                          SettingsSection(
                            margin: const EdgeInsetsDirectional.fromSTEB(
                                0, 16, 0, 16),
                            tiles: [
                              SettingsTile.navigation(
                                leading: Icon(Icons.business,
                                    color: theme.color.primary),
                                title: Text(
                                  '사장님뷰로 돌아가기',
                                  style: theme.typo.body1.copyWith(
                                    color: theme.color.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: (context) =>
                                    _navigateToManagerView(),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // 사장님뷰로 이동
  void _navigateToManagerView() {
    try {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const ManagerMainView(),
        ),
        (route) => false, // 모든 이전 화면 제거
      );
    } catch (e) {
      print('사장님뷰 이동 실패: $e');
      if (mounted) {
        showCustomToast(
          context: context,
          message: '사장님뷰로 이동하는데 실패했습니다.',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
    }
  }

  Future<void> _showEditNameDialog(BuildContext context) async {
    final theme = context.read<ThemeService>().theme;
    final TextEditingController controller =
        TextEditingController(text: _userName);
    final formKey = GlobalKey<FormState>();

    final newName = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          title: Row(
            children: [
              Icon(
                Icons.edit_outlined,
                color: theme.color.primary,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                '닉네임 변경하기',
                style: theme.typo.headline3,
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              decoration: InputDecoration(
                hintText: '새로운 닉네임을 입력하세요',
                hintStyle:
                    theme.typo.body2.copyWith(color: theme.color.subtext),
                filled: true,
                fillColor: theme.color.inactiveContainer,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                errorStyle: TextStyle(color: theme.color.tertiary),
              ),
              style: theme.typo.body1,
              textAlign: TextAlign.center,
              autofocus: true,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return '닉네임을 입력해주세요';
                }
                if (value.length > 20) {
                  return '닉네임은 20자 이내로 입력해주세요';
                }
                return null;
              },
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.color.subtext,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text('취소', style: theme.typo.body1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        if (formKey.currentState?.validate() ?? false) {
                          Navigator.pop(context, controller.text.trim());
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: theme.color.onPrimary,
                        backgroundColor: theme.color.primary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text('저장',
                          style: theme.typo.body1
                              .copyWith(color: theme.color.onPrimary)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );

    if (newName != null && newName.isNotEmpty) {
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          final database = FirebaseDatabase.instance;
          await database.ref("users/${currentUser.uid}").update({
            'name': newName,
            'updatedAt': DateTime.now().toIso8601String(),
          });
          setState(() => _userName = newName);

          // 성공 토스트 메시지
          if (mounted) {
            showCustomToast(
              context: context,
              message: '닉네임이 성공적으로 변경되었습니다.',
              theme: theme,
              isSuccess: true,
            );
          }
        }
      } catch (e) {
        print('닉네임 업데이트 실패: $e');
        // 실패 토스트 메시지
        if (mounted) {
          showCustomToast(
            context: context,
            message: '닉네임 변경에 실패했습니다. 다시 시도해주세요.',
            theme: theme,
            isSuccess: false,
          );
        }
      }
    }
  }

  String _formatPhoneNumber(String? phone) {
    if (phone == null || phone.isEmpty) return '';
    if (phone.length != 11) return phone;

    return '${phone.substring(0, 3)}-${phone.substring(3, 7)}-${phone.substring(7)}';
  }

  // 날짜 포맷팅 함수
  String _formatDate(DateTime date) {
    return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }

  // 패스 타입 한국어 변환
  String _getPassTypeText(String type) {
    switch (type) {
      case 'weekly':
        return '일주일권';
      case 'monthly':
        return '한달권';
      default:
        return '떠리 패스';
    }
  }

  // 금액 포맷팅 함수
  String _formatAmount(int amount) {
    if (amount >= 10000) {
      final man = amount ~/ 10000;
      final remainder = amount % 10000;
      if (remainder == 0) {
        return '${man}만원';
      } else {
        return '${man}만 ${remainder.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')}원';
      }
    } else {
      return '${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')}원';
    }
  }

  // 절약/기부 금액 카드 위젯
  Widget _buildSavingsAndDonationCard(AppTheme theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.color.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
        child: Row(
          children: [
            // 절약 섹션
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                decoration: BoxDecoration(
                  color: theme.color.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/icons/money-box.png',
                      width: 52,
                      height: 52,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.savings,
                          size: 24,
                          color: theme.color.primary,
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatAmount(_savedAmount),
                      style: theme.typo.headline3.copyWith(
                        color: theme.color.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '절약했어요!',
                      style: theme.typo.body1.copyWith(
                        color: theme.color.subtext,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 구출한 빵 섹션
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: theme.color.primary.withOpacity(0.1),
                ),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/icons/bread.png',
                      width: 52,
                      height: 50,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.bakery_dining,
                          size: 24,
                          color: Colors.orange,
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${_rescuedBreadCount}개',
                      style: theme.typo.headline3.copyWith(
                        color: Colors.orange[700],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '구했어요!',
                      style: theme.typo.body1.copyWith(
                        color: theme.color.subtext,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 기부 섹션
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                decoration: BoxDecoration(
                  color: theme.color.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/icons/donation.png',
                      width: 52,
                      height: 52,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.favorite,
                          size: 24,
                          color: Colors.pink,
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatAmount(_donatedAmount),
                      style: theme.typo.headline3.copyWith(
                        color: Colors.yellow[900],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '나눔했어요!',
                      style: theme.typo.body1.copyWith(
                        color: theme.color.subtext,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 떠리 패스 카드 위젯
  Widget _buildThurryPassCard(AppTheme theme) {
    if (!_hasThurryPass) {
      // 패스가 없는 경우 - 구매 유도 카드
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.grey[100]!,
              Colors.grey[50]!,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.color.primary.withOpacity(0.3),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.card_membership,
              size: 48,
              color: theme.color.primary.withOpacity(0.7),
            ),
            const SizedBox(height: 12),
            Text(
              '떠리 패스로 더 많은 혜택을!',
              style: theme.typo.headline3.copyWith(
                color: theme.color.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '프리미엄 기능과 특별 할인을 만나보세요',
              style: theme.typo.body2.copyWith(
                color: theme.color.subtext,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.color.primary,
                    theme.color.primary.withOpacity(0.8),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed: () => _navigateToPassPurchase(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  '떠리 패스 구매하기',
                  style: theme.typo.headline4.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      // 패스가 있는 경우 - 프리미엄 패스 카드 (비행기 티켓 스타일)
      return GestureDetector(
        onTapDown: (_) => setState(() => _isPassPressed = true),
        onTapUp: (_) => setState(() => _isPassPressed = false),
        onTapCancel: () => setState(() => _isPassPressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          transform: Matrix4.identity()..scale(_isPassPressed ? 0.95 : 1.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Material(
              elevation: 8,
              shadowColor: Color(0xFFFF6B35).withOpacity(0.3),
              child: ClipPath(
                clipper: TicketClipper(),
                child: InkWell(
                  onTap: () {
                    // 패스 상세 정보나 사용 내역 페이지로 이동 (추후 구현)
                    print('떠리 패스 카드 클릭됨');
                  },
                  child: AnimatedBuilder(
                    animation: _gradientAnimation,
                    builder: (context, child) {
                      // 애니메이션 값에 따라 색상을 변화시킴
                      final animValue = _gradientAnimation.value;
                      return Ink(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color.lerp(Color(0xFFFF6B35), Color(0xFFFF8E53),
                                  animValue)!, // 주황색 → 밝은 주황색
                              Color.lerp(Color(0xFFFF8E53), Color(0xFFFF4500),
                                  animValue)!, // 밝은 주황색 → 주홍색
                              Color.lerp(Color(0xFFFF4500), Color(0xFFFF6347),
                                  animValue)!, // 주홍색 → 토마토색
                              Color.lerp(Color(0xFFFF6347), Color(0xFFFF6B35),
                                  animValue)!, // 토마토색 → 주황색
                            ],
                            stops: [
                              0.0 + (animValue * 0.1),
                              0.3 + (animValue * 0.1),
                              0.7 - (animValue * 0.1),
                              1.0 - (animValue * 0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Container(
                          child: Stack(
                            children: [
                              // 배경 패턴 (비행기 티켓 느낌) - 패딩에 영향받지 않도록 절대 위치
                              Positioned(
                                right: -30,
                                top: -30,
                                child: Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.08),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 20,
                                bottom: -20,
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Positioned(
                                left: -40,
                                top: 30,
                                child: Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.03),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              // 메인 콘텐츠
                              Padding(
                                padding: const EdgeInsets.all(20), // 패딩을 여기로 이동
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.bakery_dining,
                                                  color: Colors.white,
                                                  size: 24,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  '떠리 패스',
                                                  style: theme.typo.headline2
                                                      .copyWith(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    shadows: [
                                                      Shadow(
                                                        color: Colors.black
                                                            .withOpacity(0.3),
                                                        offset:
                                                            const Offset(0, 2),
                                                        blurRadius: 4,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              _getPassTypeText(_passType),
                                              style: theme.typo.body1.copyWith(
                                                color: Colors.white
                                                    .withOpacity(0.9),
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 8),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.white.withOpacity(0.25),
                                            borderRadius:
                                                BorderRadius.circular(25),
                                            border: Border.all(
                                              color:
                                                  Colors.white.withOpacity(0.4),
                                              width: 1.5,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withOpacity(0.1),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            'PREMIUM',
                                            style: theme.typo.body2.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 18),

                                    // 점선 구분선 (비행기 티켓 스타일)
                                    Container(
                                      height: 1,
                                      child: Row(
                                        children: List.generate(
                                          50,
                                          (index) => Expanded(
                                            child: Container(
                                              height: 1,
                                              color: index % 2 == 0
                                                  ? Colors.white
                                                      .withOpacity(0.4)
                                                  : Colors.transparent,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    // 날짜 정보 섹션
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.3),
                                          width: 1,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                Colors.black.withOpacity(0.1),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '시작일',
                                                style:
                                                    theme.typo.body2.copyWith(
                                                  color: Colors.white
                                                      .withOpacity(0.8),
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _passStartDate != null
                                                    ? _formatDate(
                                                        _passStartDate!)
                                                    : '',
                                                style:
                                                    theme.typo.body1.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Container(
                                            width: 2,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              color:
                                                  Colors.white.withOpacity(0.3),
                                              borderRadius:
                                                  BorderRadius.circular(1),
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '만료일',
                                                style:
                                                    theme.typo.body2.copyWith(
                                                  color: Colors.white
                                                      .withOpacity(0.8),
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _passEndDate != null
                                                    ? _formatDate(_passEndDate!)
                                                    : '',
                                                style:
                                                    theme.typo.body1.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
  }

  // 패스 구매 페이지로 이동 (임시 구현)
  void _navigateToPassPurchase() {
    showDialog(
      context: context,
      builder: (context) {
        final theme = context.watch<ThemeService>().theme;
        return AlertDialog(
          title: Text('떠리 패스 구매', style: theme.typo.headline2),
          content: Text(
            '떠리 패스 구매 페이지가 곧 출시됩니다!\n프리미엄 기능을 기대해주세요.',
            style: theme.typo.body1,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                '확인',
                style: theme.typo.body1.copyWith(
                  color: theme.color.primary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // 쿠폰 등록 다이얼로그
  Future<void> _showCouponRegistrationDialog(BuildContext context) async {
    final theme = context.read<ThemeService>().theme;
    final TextEditingController couponController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    await showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              title: Row(
                children: [
                  Icon(
                    Icons.confirmation_number,
                    color: theme.color.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '쿠폰 등록하기',
                    style: theme.typo.headline3,
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '8자리 쿠폰 코드를 입력해주세요\n대소문자 구분은 없어요',
                      style: theme.typo.body2.copyWith(
                        color: theme.color.subtext,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: couponController,
                      decoration: InputDecoration(
                        hintText: '예: TQOEAY1X',
                        hintStyle: theme.typo.body2.copyWith(
                          color: theme.color.subtext,
                        ),
                        filled: false,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.color.hint.withOpacity(0.3),
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.color.primary,
                            width: 2.0,
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.color.tertiary,
                            width: 1.5,
                          ),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.color.tertiary,
                            width: 2.0,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        errorStyle: TextStyle(color: theme.color.tertiary),
                        prefixIcon: Container(
                          margin: const EdgeInsets.only(left: 12, right: 8),
                          child: Icon(
                            Icons.confirmation_number,
                            color: theme.color.primary,
                            size: 22,
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                      ),
                      style: theme.typo.body1.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2.0, // 글자 간격 넓히기
                      ),
                      textAlign: TextAlign.center,
                      autofocus: true,
                      maxLength: 8,
                      textCapitalization: TextCapitalization.none,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return '쿠폰 코드를 입력해주세요';
                        }
                        if (value.length != 8) {
                          return '8자리 쿠폰 코드를 입력해주세요';
                        }
                        // 영문과 숫자만 허용
                        if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(value)) {
                          return '영문과 숫자만 입력 가능합니다';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: isLoading
                              ? null
                              : () => Navigator.pop(dialogContext),
                          style: TextButton.styleFrom(
                            foregroundColor: theme.color.subtext,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text('취소', style: theme.typo.body1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextButton(
                          onPressed: isLoading
                              ? null
                              : () async {
                                  if (formKey.currentState?.validate() ??
                                      false) {
                                    setDialogState(() => isLoading = true);

                                    final success = await _registerCoupon(
                                      couponController.text.trim(),
                                    );

                                    setDialogState(() => isLoading = false);
                                    Navigator.pop(dialogContext);

                                    if (success) {
                                      // 패스권 정보 새로고침
                                      _loadCurrentPass();
                                    }
                                  }
                                },
                          style: TextButton.styleFrom(
                            foregroundColor: theme.color.onPrimary,
                            backgroundColor: isLoading
                                ? theme.color.hint
                                : theme.color.primary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: isLoading
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      theme.color.onPrimary,
                                    ),
                                  ),
                                )
                              : Text(
                                  '등록하기',
                                  style: theme.typo.body1.copyWith(
                                    color: theme.color.onPrimary,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 쿠폰 등록 로직
  Future<bool> _registerCoupon(String couponCode) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _showErrorToast('로그인이 필요합니다.');
        return false;
      }

      final firestore = FirebaseFirestore.instance;

      // Firestore에서 쿠폰 조회 (마지막 8자리로 검색)
      String? actualCouponKey;
      Map<String, dynamic>? couponData;

      try {
        // thurry-pass 컬렉션의 모든 문서 조회
        final querySnapshot = await firestore.collection('thurry-pass').get();

        print('🔍 Firestore 문서 개수: ${querySnapshot.docs.length}');

        for (final doc in querySnapshot.docs) {
          final docId = doc.id;
          final docData = doc.data();

          print('🔍 문서 ID: $docId');
          print('🔍 문서 데이터 키들: ${docData.keys.toList()}');

          // 문서 ID의 마지막 8자리로 비교
          final last8Digits =
              docId.length >= 8 ? docId.substring(docId.length - 8) : docId;

          if (last8Digits.toUpperCase() == couponCode.toUpperCase()) {
            actualCouponKey = docId;
            // 문서 데이터에서 쿠폰 정보 추출
            if (docData.containsKey('chatType')) {
              // 이 문서는 채팅 관련 문서인 것 같으니 쿠폰 데이터로 변환
              couponData = {
                'discount coupon': false, // 기본값으로 패스권으로 설정
                'used': false,
                'createdAt': docData['createdAt'],
                'startDate': docData['startDate'],
                'endDate': docData['endDate'],
                'isActive': docData['isActive'] ?? true,
                'passType': 'weekly', // 기본값
              };
            } else {
              couponData = Map<String, dynamic>.from(docData);
            }
            print('✅ 쿠폰 매칭 성공: 입력값($couponCode) -> 문서ID($docId)');
            break;
          }

          // 문서 내의 필드들도 확인 (쿠폰 코드가 필드명일 수 있음)
          for (final key in docData.keys) {
            final fieldKey = key.toString();
            final fieldLast8 = fieldKey.length >= 8
                ? fieldKey.substring(fieldKey.length - 8)
                : fieldKey;

            if (fieldLast8.toUpperCase() == couponCode.toUpperCase()) {
              actualCouponKey = fieldKey;
              final fieldData = docData[key];
              if (fieldData is Map) {
                couponData = Map<String, dynamic>.from(fieldData);
                print('✅ 쿠폰 매칭 성공 (필드): 입력값($couponCode) -> 필드키($fieldKey)');
                break;
              }
            }
          }

          if (actualCouponKey != null) break;
        }

        if (actualCouponKey == null || couponData == null) {
          _showErrorToast('존재하지 않는 쿠폰 코드입니다.');
          return false;
        }
      } catch (e) {
        print('❌ Firestore 조회 오류: $e');
        _showErrorToast('쿠폰 조회에 실패했습니다.');
        return false;
      }

      // 이미 사용된 쿠폰인지 확인
      if (couponData['used'] == true) {
        _showErrorToast('이미 사용된 쿠폰입니다.');
        return false;
      }

      // 현재 사용자가 이미 등록한 쿠폰인지 확인
      if (couponData['registeredUsers'] != null) {
        final registeredUsers =
            couponData['registeredUsers'] as Map<String, dynamic>;
        if (registeredUsers.containsKey(user.uid)) {
          _showErrorToast('이미 등록된 쿠폰입니다.');
          return false;
        }
      }

      // 날짜 겹침 검사 (할인쿠폰과 패스권 모두)
      final duplicateCheckResult =
          await _checkDuplicateCouponByDate(user.uid, couponData);
      if (duplicateCheckResult != null) {
        _showErrorToast(duplicateCheckResult);
        return false;
      }

      // discount coupon 여부 확인
      final bool isDiscountCoupon = couponData['discount coupon'] == true;

      if (isDiscountCoupon) {
        // 50% 할인원 등록
        await _registerDiscountCoupon(user.uid, actualCouponKey, couponData);
        _showSuccessToast('50% 할인쿠폰이 등록되었습니다!\n베이커리 상품 50% 할인!');
      } else {
        // 떠리 패스권 등록
        await _registerThurryPass(user.uid, actualCouponKey, couponData);
        _showSuccessToast('떠리 패스권이 등록되었습니다!');
      }

      // Firestore에 쿠폰 등록 정보 업데이트
      try {
        await firestore.collection('thurry-pass').doc(actualCouponKey).update({
          'registeredUsers.${user.uid}': {
            'registeredAt': FieldValue.serverTimestamp(),
            'type': isDiscountCoupon ? 'discount' : 'pass',
            'userName': _userName ?? '사용자',
          },
          'used': true,
          'usedBy': user.uid,
          'usedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Firestore 쿠폰 등록 정보 업데이트 완료');
      } catch (e) {
        print('❌ Firestore 업데이트 실패: $e');
        // 실패해도 사용자에게는 성공으로 표시 (이미 로컬에 등록됨)
      }

      return true;
    } catch (e) {
      print('쿠폰 등록 중 오류: $e');
      _showErrorToast('쿠폰 등록에 실패했습니다. 다시 시도해주세요.');
      return false;
    }
  }

  // 할인 쿠폰 등록
  Future<void> _registerDiscountCoupon(
      String userId, String couponCode, Map<String, dynamic> couponData) async {
    final database = FirebaseDatabase.instance;
    final userCouponsRef = database.ref('users/$userId/coupons');

    final now = DateTime.now();
    final discountCouponId = now.millisecondsSinceEpoch.toString();
    await userCouponsRef.child(discountCouponId).set({
      'type': 'discount',
      'title': '베이커리 상품 50% 할인',
      'discountPercent': 50,
      'couponCode': couponCode,
      'createdAt': now.toIso8601String(),
      'expiresAt':
          now.add(const Duration(days: 30)).toIso8601String(), // 30일 유효
      'used': false,
      'registeredFrom': 'coupon_registration', // 등록 경로 추가
      'originalCouponData': {
        'couponId': couponCode,
        'registeredAt': now.toIso8601String(),
      },
    });
  }

  // 떠리 패스권 등록
  Future<void> _registerThurryPass(
      String userId, String couponCode, Map<String, dynamic> couponData) async {
    // ThurryPassService를 사용하여 패스권 등록
    // 기본적으로 일주일권으로 등록 (couponData에서 타입을 지정할 수도 있음)
    final passType = couponData['passType'] ?? 'weekly';
    final startDate = DateTime.now();
    final endDate = passType == 'monthly'
        ? startDate.add(const Duration(days: 30))
        : startDate.add(const Duration(days: 7));

    final database = FirebaseDatabase.instance;
    final userPassRef = database.ref('users/$userId/thurryPass');

    await userPassRef.set({
      'type': passType,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'couponCode': couponCode,
      'createdAt': startDate.toIso8601String(),
      'active': true,
      'registeredFrom': 'coupon_registration', // 등록 경로 추가
      'originalCouponData': {
        'couponId': couponCode,
        'registeredAt': startDate.toIso8601String(),
      },
    });
  }

  // 성공 토스트 메시지
  void _showSuccessToast(String message) {
    if (mounted) {
      showCustomToast(
        context: context,
        message: message,
        theme: context.read<ThemeService>().theme,
        isSuccess: true,
      );
    }
  }

  // 에러 토스트 메시지
  void _showErrorToast(String message) {
    if (mounted) {
      showCustomToast(
        context: context,
        message: message,
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  // 날짜 겹침 검사 함수
  Future<String?> _checkDuplicateCouponByDate(
      String userId, Map<String, dynamic> couponData) async {
    try {
      final database = FirebaseDatabase.instance;
      final bool isDiscountCoupon = couponData['discount coupon'] == true;

      if (isDiscountCoupon) {
        // 할인쿠폰의 경우 - 사용자의 기존 할인쿠폰과 겹치는지 확인
        final userCouponsSnapshot =
            await database.ref('users/$userId/coupons').get();

        if (userCouponsSnapshot.exists) {
          final userCoupons =
              userCouponsSnapshot.value as Map<dynamic, dynamic>;
          final now = DateTime.now();

          for (final coupon in userCoupons.values) {
            if (coupon is Map &&
                coupon['type'] == 'discount' &&
                coupon['used'] != true) {
              final expiryDateStr = coupon['expiresAt'] as String?;
              if (expiryDateStr != null) {
                final expiryDate = DateTime.parse(expiryDateStr);
                // 기존 쿠폰이 아직 유효하면 중복 등록 불가
                if (expiryDate.isAfter(now)) {
                  return '이미 사용 가능한 할인쿠폰이 있습니다.\n만료일: ${_formatDate(expiryDate)}';
                }
              }
            }
          }
        }
      } else {
        // 패스권의 경우 - 사용자의 기존 패스권과 겹치는지 확인
        final userPassSnapshot =
            await database.ref('users/$userId/thurryPass').get();

        if (userPassSnapshot.exists) {
          final userPass = userPassSnapshot.value as Map<dynamic, dynamic>;
          if (userPass['active'] == true) {
            final endDateStr = userPass['endDate'] as String?;
            if (endDateStr != null) {
              final endDate = DateTime.parse(endDateStr);
              final now = DateTime.now();
              // 기존 패스권이 아직 유효하면 중복 등록 불가
              if (endDate.isAfter(now)) {
                return '이미 사용 중인 떠리 패스권이 있습니다.\n만료일: ${_formatDate(endDate)}';
              }
            }
          }
        }
      }

      return null; // 중복 없음
    } catch (e) {
      print('날짜 겹침 검사 중 오류: $e');
      return '쿠폰 중복 검사에 실패했습니다.';
    }
  }

  // 게스트 모드 화면
  Widget _buildGuestView(AppTheme theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 떠리 로고
            Container(
              width: 100,
              height: 100,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: theme.color.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(25),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: Image.asset(
                  'assets/images/ThurryLogo2.png',
                  width: 100,
                  height: 100,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.account_circle_outlined,
                      size: 50,
                      color: theme.color.primary,
                    );
                  },
                ),
              ),
            ),

            Text(
              '로그인이 필요해요',
              style: theme.typo.headline1.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '프로필을 확인하려면\n로그인이 필요합니다',
              style: theme.typo.body1.copyWith(
                color: theme.color.subtext,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Container(
              width: 200,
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
                onPressed: _navigateToLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.login_rounded,
                      size: 24,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '로그인하기',
                      style: theme.typo.headline4.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 매니저 모드로 전환
  Future<void> _switchToManagerMode(BuildContext context) async {
    try {
      if (_storeId == null || _storeId!.isEmpty) {
        showCustomToast(
          context: context,
          message: '매장 정보를 찾을 수 없습니다.',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
        return;
      }

      // 매니저 화면으로 이동
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const ManagerMainView(),
        ),
        (route) => false, // 모든 이전 라우트 제거
      );
    } catch (e) {
      print('매니저 모드 전환 중 오류: $e');
      showCustomToast(
        context: context,
        message: '매니저 모드 전환에 실패했습니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  // 승인 필요 안내 다이얼로그
  Future<void> _showApprovalRequiredDialog(BuildContext context) async {
    final theme = context.read<ThemeService>().theme;

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: theme.color.secondary,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                '승인 필요',
                style: theme.typo.headline2,
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '매니저 화면에 접근하려면 매장 관리자의 승인이 필요합니다.',
                style: theme.typo.body1,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.color.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '현재 상태:',
                      style: theme.typo.body2.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _approvalStatus == 'pending'
                                ? theme.color.secondary.withOpacity(0.1)
                                : theme.color.tertiary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _approvalStatus == 'pending' ? '승인 대기' : '미승인',
                            style: theme.typo.body2.copyWith(
                              color: _approvalStatus == 'pending'
                                  ? theme.color.secondary
                                  : theme.color.tertiary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '매장 관리자에게 직원 승인을 요청해주세요.',
                style: theme.typo.body2.copyWith(
                  color: theme.color.subtext,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                foregroundColor: theme.color.primary,
              ),
              child: Text(
                '확인',
                style: theme.typo.body1.copyWith(
                  color: theme.color.primary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
