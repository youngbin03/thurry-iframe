import 'dart:io';

import 'package:Thurry/features/auth/views/login_view.dart';
import 'package:Thurry/features/customer/views/terms_webview.dart';
import 'package:Thurry/features/manager/views/manager_main_view.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/theme/res/palette.dart';
import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/bottom_button.dart';
import '../../../theme/dark_theme.dart';
import '../../../widgets/custom_toast.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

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

class _ProfileViewState extends State<ProfileView> with WidgetsBindingObserver {
  String? _userName;
  String? _userEmail;
  String? _userId;
  bool _isLoading = true;
  String? _appVersion;
  bool _notificationsEnabled = false;
  bool _privacyAgreed = true;
  String? _userPhone;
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // 앱 생명주기 관찰자 등록
    _checkCurrentNotificationStatus(); // 초기 알림 상태 확인
    _loadUserData();
    _fetchAppVersion();
    _calculateSavingsAndDonations(); // 절약 및 기부 금액 계산
    _loadThurryPassInfo(); // 떠리 패스 정보 로드
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); // 관찰자 해제
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 앱이 포그라운드로 돌아올 때 알림 상태 다시 확인
    if (state == AppLifecycleState.resumed) {
      _checkCurrentNotificationStatus();
    }
  }

  Future<void> _checkCurrentNotificationStatus() async {
    final hasPermission = await _checkNotificationPermission();
    setState(() {
      _notificationsEnabled = hasPermission;
    });
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final database = FirebaseDatabase.instance;
        final userRef = database.ref('users/${user.uid}');
        final snapshot = await userRef.get();

        if (snapshot.exists) {
          final userData = snapshot.value as Map<dynamic, dynamic>;
          setState(() {
            _userName = userData['name'] ?? '사용자';
            _userEmail = user.email;
            _userId = user.uid; // 사용자 ID 저장
            _userPhone = userData['phoneNumber'] ?? '';
            _loginType = userData['loginType'] ?? '';
            _privacyAgreed = userData['marketingAgreed'] ?? false;
            _userRole = userData['role'] ?? '';
            _approvalStatus = userData['approvalStatus'] ?? '';
            _storeId = userData['storeId'] ?? '';
          });
        }
      }
    } catch (e) {
      print('사용자 데이터 로드 중 오류: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _appVersion = packageInfo.version;
    });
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

        if (snapshot.exists) {
          int totalAmount = 0;
          final reservationsData = snapshot.value as Map<dynamic, dynamic>;

          int breadCount = 0;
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

      return; // 테스트 데이터 사용으로 Firebase 호출 생략

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final database = FirebaseDatabase.instance;
        final passRef = database.ref('users/${user.uid}/thurryPass');
        final snapshot = await passRef.get();

        if (snapshot.exists) {
          final passData = snapshot.value as Map<dynamic, dynamic>;
          final endDateStr = passData['endDate'] as String?;
          final startDateStr = passData['startDate'] as String?;

          if (endDateStr != null && startDateStr != null) {
            final endDate = DateTime.parse(endDateStr);
            final startDate = DateTime.parse(startDateStr);

            // 패스가 아직 유효한지 확인
            if (endDate.isAfter(DateTime.now())) {
              setState(() {
                _hasThurryPass = true;
                _passType = passData['type'] ?? '';
                _passStartDate = startDate;
                _passEndDate = endDate;
              });
            } else {
              // 만료된 패스는 제거
              setState(() {
                _hasThurryPass = false;
                _passType = '';
                _passStartDate = null;
                _passEndDate = null;
              });
            }
          }
        } else {
          setState(() {
            _hasThurryPass = false;
            _passType = '';
            _passStartDate = null;
            _passEndDate = null;
          });
        }
      }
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

  Future<void> _requestAccountDeletion(BuildContext context) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        showCustomToast(
          context: context,
          message: '로그인된 사용자가 없습니다.',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
        return;
      }

      final database = FirebaseDatabase.instance;
      final requestRef = database.ref("account_deletion_requests");

      await requestRef.child(currentUser.uid).set({
        'uid': currentUser.uid,
        'email': currentUser.email ?? '이메일',
        'requestTime': DateTime.now().toIso8601String(),
      });

      showCustomToast(
        context: context,
        message: '회원 탈퇴 요청이 완료되었습니다. 일주일 후 계정이 완전히 삭제됩니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: true,
      );

      await FirebaseAuth.instance.signOut();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginView()),
        (route) => false,
      );
    } catch (e) {
      print("탈퇴 요청 실패: $e");
      showCustomToast(
        context: context,
        message: '탈퇴 요청에 실패했습니다. 다시 시도해주세요.',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  Future<void> _showDeleteRequestDialog(BuildContext context) async {
    final theme = context.read<ThemeService>().theme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('회원 탈퇴', style: theme.typo.headline2),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Image.asset(
                  'assets/images/donut_sorry.png',
                  width: 150,
                  height: 150,
                ),
              ),
              const SizedBox(height: 12),
              Text('정말 떠리를 떠나시겠어요?', style: theme.typo.headline3),
              const SizedBox(height: 12),
              Text(
                '• 계정 삭제는 7일 후에 완료됩니다.\n'
                '• 7일 이내 재로그인 시 탈퇴가 취소됩니다.\n'
                '• 삭제된 계정 정보는 복구할 수 없습니다.',
                style: theme.typo.body2.copyWith(
                  color: theme.color.subtext,
                  height: 1.5,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.color.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '취소하기',
                  style:
                      theme.typo.body1.copyWith(color: theme.color.onPrimary),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                '확인',
                style: theme.typo.body1.copyWith(color: theme.color.subtext),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _requestAccountDeletion(context);
    }
  }

  Future<bool> _checkNotificationPermission() async {
    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    // iOS에서는 권한 상태를 확인할 수 있습니다
    if (Platform.isIOS) {
      final settings = await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
      return settings ?? false;
    }
    // Android에서는 알림 채널 활성화 여부를 확인합니다
    else if (Platform.isAndroid) {
      final androidImpl =
          flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final channelEnabled =
          await androidImpl?.areNotificationsEnabled() ?? false;
      return channelEnabled;
    }
    return false;
  }

  Future<void> _handleNotificationToggle(bool value) async {
    if (value) {
      // 알림을 켜려고 할 때
      final hasPermission = await _checkNotificationPermission();
      if (!hasPermission) {
        // 권한이 없으면 앱 설정으로 이동
        if (!mounted) return;
        final result = await showDialog<bool>(
          context: context,
          builder: (context) {
            final theme = context.watch<ThemeService>().theme;
            return AlertDialog(
              title: Text('알림 권한 필요', style: theme.typo.headline2),
              content: const Text(
                '알림을 받으려면 앱 설정에서 알림 권한을 허용해주세요.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text('취소', style: theme.typo.body1),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    '설정으로 이동',
                    style: theme.typo.body1.copyWith(
                      color: theme.color.primary,
                    ),
                  ),
                ),
              ],
            );
          },
        );

        if (result == true) {
          await AppSettings.openAppSettings(
            type: AppSettingsType.notification,
          );
        }
        // 설정 변경 여부와 관계없이 스위치는 꺼진 상태로 유지
        setState(() => _notificationsEnabled = false);
      } else {
        setState(() => _notificationsEnabled = true);
      }
    } else {
      // 알림을 끄려고 할 때
      final result = await showDialog<bool>(
        context: context,
        builder: (context) {
          final theme = context.watch<ThemeService>().theme;
          return AlertDialog(
            title: Text('알림 끄기', style: theme.typo.headline2),
            content: const Text(
              '알림을 끄시면 중요한 알림을 받을 수 없습니다. 계속하시겠습니까?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('취소', style: theme.typo.body1),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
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

      if (result == true) {
        await AppSettings.openAppSettings(
          type: AppSettingsType.notification,
        );
      }
      // 사용자의 선택을 반영
      setState(() => _notificationsEnabled = !result!);
    }
  }

  Future<void> _updateMarketingAgreement(bool value) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final database = FirebaseDatabase.instance;
        final userRef = database.ref('users/${user.uid}');
        await userRef.update({
          'marketingAgreed': value,
          'updatedAt': ServerValue.timestamp,
        });
        setState(() => _privacyAgreed = value);
      }
    } catch (e) {
      print('마케팅 동의 업데이트 중 오류: $e');
      // 오류 발생 시 원래 값으로 되돌림
      setState(() => _privacyAgreed = !value);
      if (mounted) {
        showCustomToast(
          context: context,
          message: '설정 저장 중 오류가 발생했습니다.',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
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

  /// 카카오 채널로 이동하는 함수
  Future<void> _openKakaoChannel() async {
    const String kakaoChannelUrl = 'http://pf.kakao.com/_XFxoVn';

    try {
      final Uri uri = Uri.parse(kakaoChannelUrl);

      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication, // 외부 앱에서 열기
        );
      } else {
        // URL 실행 실패 시 사용자에게 알림
        if (mounted) {
          showCustomToast(
            context: context,
            message: '카카오톡 앱이 설치되어 있지 않습니다.',
            theme: context.watch<ThemeService>().theme,
            isSuccess: false,
          );
        }
      }
    } catch (e) {
      print('카카오 채널 열기 실패: $e');
      if (mounted) {
        showCustomToast(
          context: context,
          message: '문의하기 연결에 실패했습니다.',
          theme: context.watch<ThemeService>().theme,
          isSuccess: false,
        );
      }
    }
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
                      contentPadding: EdgeInsets.zero,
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
                          margin: const EdgeInsetsDirectional.fromSTEB(
                              16, 16, 16, 0),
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
                          tiles: [
                            CustomSettingsTile(
                              child: _buildSavingsAndDonationCard(theme),
                            ),
                          ],
                        ),

                        // 떠리 패스 카드
                        SettingsSection(
                          tiles: [
                            CustomSettingsTile(
                              child: _buildThurryPassCard(theme),
                            ),
                          ],
                        ),

                        SettingsSection(
                          margin: const EdgeInsetsDirectional.all(16),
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
                                child: Column(
                                  children: [
                                    SettingsTile(
                                      leading: Icon(Icons.phone,
                                          color: theme.color.primary),
                                      title: Text('전화번호'),
                                      trailing: Text(
                                        _formatPhoneNumber(_userPhone),
                                        style: theme.typo.body2,
                                      ),
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile(
                                      leading: Icon(Icons.public,
                                          color: theme.color.primary),
                                      title: Text('연동된 소셜계정'),
                                      trailing: Text(
                                        _loginType ?? '',
                                        style: theme.typo.body2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SettingsSection(
                          margin: const EdgeInsetsDirectional.all(16),
                          title: Text('일반', style: theme.typo.body1),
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
                                child: Column(
                                  children: [
                                    SettingsTile.switchTile(
                                      leading: Icon(
                                          Icons.notifications_outlined,
                                          color: theme.color.primary),
                                      title: const Text('알림'),
                                      initialValue: _notificationsEnabled,
                                      onToggle: _handleNotificationToggle,
                                      activeSwitchColor: theme.color.primary,
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile.switchTile(
                                      leading: Icon(Icons.security_outlined,
                                          color: theme.color.primary),
                                      title: const Text('마케팅 정보 수신 동의'),
                                      initialValue: _privacyAgreed,
                                      onToggle: (value) {
                                        _updateMarketingAgreement(value);
                                      },
                                      activeSwitchColor: theme.color.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        // 직원 모드 섹션 (role이 staff인 경우에만 표시)
                        if (_userRole == 'staff') ...[
                          SettingsSection(
                            margin: const EdgeInsetsDirectional.all(16),
                            title: Text('직원 모드', style: theme.typo.body1),
                            tiles: [
                              CustomSettingsTile(
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: theme.color.secondary
                                          .withOpacity(0.3),
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      SettingsTile.navigation(
                                        leading: Icon(Icons.work_outline,
                                            color: theme.color.primary),
                                        title: Text('매니저 화면으로 전환'),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (_approvalStatus == 'approved')
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: theme.color.primary
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  '승인됨',
                                                  style:
                                                      theme.typo.body2.copyWith(
                                                    color: theme.color.primary,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              )
                                            else if (_approvalStatus ==
                                                'pending')
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: theme.color.secondary
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  '승인 대기',
                                                  style:
                                                      theme.typo.body2.copyWith(
                                                    color:
                                                        theme.color.secondary,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              )
                                            else
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: theme.color.tertiary
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  '미승인',
                                                  style:
                                                      theme.typo.body2.copyWith(
                                                    color: theme.color.tertiary,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            const SizedBox(width: 8),
                                            Icon(
                                              Icons.chevron_right,
                                              color:
                                                  _approvalStatus == 'approved'
                                                      ? theme.color.subtext
                                                      : theme.color.subtext
                                                          .withOpacity(0.3),
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                        onPressed: _approvalStatus == 'approved'
                                            ? (_) =>
                                                _switchToManagerMode(context)
                                            : (_) =>
                                                _showApprovalRequiredDialog(
                                                    context),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        SettingsSection(
                          margin: const EdgeInsetsDirectional.all(16),
                          title: Text('앱 버전', style: theme.typo.body1),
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
                                child: Column(
                                  children: [
                                    SettingsTile(
                                      leading: Icon(Icons.info_outline,
                                          color: theme.color.primary),
                                      title: Text(
                                          _appVersion ?? '버전 정보를 불러오는 중...'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SettingsSection(
                          margin: const EdgeInsetsDirectional.all(16),
                          title: Text('기타', style: theme.typo.body1),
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
                                child: Column(
                                  children: [
                                    SettingsTile.navigation(
                                      leading: Icon(Icons.description_outlined,
                                          color: theme.color.primary),
                                      title: const Text('라이선스'),
                                      onPressed: (context) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => LicensePage(
                                              applicationName: 'Thurry',
                                              applicationVersion:
                                                  "v$_appVersion",
                                              applicationIcon: Image.asset(
                                                'assets/images/ThurryLogo2.png',
                                                height: 60,
                                                fit: BoxFit.contain,
                                              ),
                                              applicationLegalese:
                                                  '© ${DateTime.now().year} Thurry',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile.navigation(
                                      leading: Icon(Icons.chat_outlined,
                                          color: theme.color.primary),
                                      title: const Text('문의하기'),
                                      description: const Text('카카오 채널로 문의'),
                                      onPressed: (context) async {
                                        await _openKakaoChannel();
                                      },
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile.navigation(
                                      leading: Icon(Icons.policy_outlined,
                                          color: theme.color.primary),
                                      title: const Text('이용약관'),
                                      onPressed: (context) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const TermsWebView(
                                              url:
                                                  'https://warp-chokeberry-e8a.notion.site/4b1902342c684401a60222a3a3577c5c?pvs=4', // 👉 여기에 이용약관 링크 입력
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // 매니저/스태프 역할일 때 사장님뷰로 돌아가기 버튼 표시
                        if (_userRole == 'manager' || _userRole == 'staff')
                          SettingsSection(
                            margin: const EdgeInsetsDirectional.all(16),
                            title: Text('관리자', style: theme.typo.body1),
                            tiles: [
                              CustomSettingsTile(
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: theme.color.secondary
                                          .withOpacity(0.3),
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: SettingsTile.navigation(
                                    leading: Icon(
                                      Icons.admin_panel_settings,
                                      color: theme.color.primary,
                                    ),
                                    title: const Text('사장님뷰로 돌아가기'),
                                    description: const Text('관리자 화면으로 이동'),
                                    onPressed: (context) =>
                                        _navigateToManagerView(),
                                  ),
                                ),
                              ),
                            ],
                          ),

                        SettingsSection(
                          margin: const EdgeInsetsDirectional.all(16),
                          title: Text('계정', style: theme.typo.body1),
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
                                child: Column(
                                  children: [
                                    SettingsTile.navigation(
                                      leading: Icon(Icons.logout,
                                          color: theme.color.primary),
                                      title: Text('로그아웃'),
                                      onPressed: (context) => _logout(context),
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile.navigation(
                                      leading: Icon(Icons.delete_outline,
                                          color: theme.color.primary),
                                      title: Text('회원 탈퇴'),
                                      onPressed: (context) =>
                                          _showDeleteRequestDialog(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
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
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFF6B35), // 주황색
                        Color(0xFFFF8E53), // 밝은 주황색
                        Color(0xFFFF4500), // 주홍색
                        Color(0xFFFF6347), // 토마토색
                      ],
                      stops: [0.0, 0.3, 0.7, 1.0],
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
                                            Icons.airplane_ticket,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '떠리 패스',
                                            style:
                                                theme.typo.headline2.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              shadows: [
                                                Shadow(
                                                  color: Colors.black
                                                      .withOpacity(0.3),
                                                  offset: const Offset(0, 2),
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
                                          color: Colors.white.withOpacity(0.9),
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
                                      color: Colors.white.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(25),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.4),
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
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
                                            ? Colors.white.withOpacity(0.4)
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
                                      color: Colors.black.withOpacity(0.1),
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
                                          style: theme.typo.body2.copyWith(
                                            color:
                                                Colors.white.withOpacity(0.8),
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _passStartDate != null
                                              ? _formatDate(_passStartDate!)
                                              : '',
                                          style: theme.typo.body1.copyWith(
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
                                        color: Colors.white.withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '만료일',
                                          style: theme.typo.body2.copyWith(
                                            color:
                                                Colors.white.withOpacity(0.8),
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _passEndDate != null
                                              ? _formatDate(_passEndDate!)
                                              : '',
                                          style: theme.typo.body1.copyWith(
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
}
