import 'dart:io';

import 'package:Thurry/features/auth/views/login_view.dart';
import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/features/customer/views/terms_webview.dart';
import 'package:Thurry/features/manager/views/manager_main_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../services/theme_service.dart';
import '../../../theme/dark_theme.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/features/manager/views/staff_management_view.dart';
import 'package:Thurry/features/manager/views/store_manager_view.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:app_settings/app_settings.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';

class ManagerSettingView extends StatefulWidget {
  final String storeId;

  const ManagerSettingView({
    super.key,
    required this.storeId,
  });

  @override
  State<ManagerSettingView> createState() => _ManagerSettingViewState();
}

class _ManagerSettingViewState extends State<ManagerSettingView>
    with WidgetsBindingObserver {
  String? _managerName;
  String? _managerEmail;
  String? _managerId;
  String? _businessNumber;
  String? _bankName;
  String? _accountNumber;
  String? _phoneNumber;
  String? _loginType;
  String? _userRole;
  bool _isLoading = true;
  bool _notificationsEnabled = false;
  bool _privacyAgreed = true;
  String _appVersion = '버전 정보를 불러오는 중...';
  Store? _store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkCurrentNotificationStatus();
    _fetchManagerData();
    _fetchAppVersion();
    _fetchStoreData();
    _loadUserData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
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

  Future<bool> _checkNotificationPermission() async {
    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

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
    } else if (Platform.isAndroid) {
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
              '알림을 끄시면 주문 알림을 받을 수 없습니다. 계속하시겠습니까?',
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
      setState(() => _notificationsEnabled = !result!);
    }
  }

  Future<void> _fetchManagerData() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception("로그인된 매니저가 없습니다.");
      }

      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${currentUser.uid}");

      final snapshot = await userRef.get();
      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        setState(() {
          _managerName = data['name'] ?? '사장님';
          _managerEmail = data['email'] ?? '이메일';
          _managerId = currentUser.uid; // 매니저 ID 저장
          _isLoading = false;
          _businessNumber = data['businessNumber'] ?? '사업자 등록번호';
          _bankName = data['bankName'] ?? '은행명';
          _accountNumber = data['accountNumber'] ?? '계좌번호';
          _phoneNumber = data['phoneNumber'] ?? '전화번호';
          _loginType = data['loginType'] ?? '로그인 타입';
          _userRole = data['role'] ?? 'manager';
        });
      }
    } catch (e) {
      print("매니저 정보 가져오기 실패: $e");
      setState(() {
        _managerName = '오류 발생';
        _managerEmail = '오류 발생';
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = packageInfo.version;
      });
    } catch (e) {
      setState(() {
        _appVersion = '버전 정보를 불러오지 못했습니다.';
      });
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

  // 매니저 ID 복사 함수
  void _copyManagerId(BuildContext context, AppTheme theme) {
    if (_managerId != null) {
      Clipboard.setData(ClipboardData(text: _managerId!));
      showCustomToast(
        context: context,
        message: '사용자 ID가 복사되었습니다',
        theme: theme,
        isSuccess: true,
      );
    }
  }

  Future<void> _fetchStoreData() async {
    final database = FirebaseDatabase.instance;
    final snapshot = await database.ref('stores/${widget.storeId}').get();
    if (snapshot.exists) {
      setState(() {
        _store = Store.fromJson(snapshot.value as Map<dynamic, dynamic>);
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    try {
      setState(() => _isLoading = true);

      final currentUser = FirebaseAuth.instance.currentUser;
      final email = currentUser?.email ?? '이메일';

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
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _requestAccountDeletion(BuildContext context) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        showCustomToast(
          context: context,
          message: '로그인된 매니저가 없습니다.',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
        return;
      }

      final database = FirebaseDatabase.instance;
      final requestRef = database.ref("manager_deletion_requests");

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
              Text(
                '정말 떠리를 떠나시겠어요?',
                style: theme.typo.headline3,
              ),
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
              child: Text('취소',
                  style: theme.typo.body1.copyWith(color: theme.color.primary)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('확인',
                  style: theme.typo.body1.copyWith(color: theme.color.subtext)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _requestAccountDeletion(context);
    }
  }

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
        title: Text('매니저 설정', style: theme.typo.headline1),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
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
                        // 프로필 섹션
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
                                padding: const EdgeInsets.all(24.0),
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
                                                    Icons.business_center,
                                                    size: 36,
                                                    color: theme.color.primary,
                                                  );
                                                },
                                              ),
                                            )
                                          : Icon(
                                              Icons.business_center,
                                              size: 36,
                                              color: theme.color.primary,
                                            ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(_managerName ?? '사장님',
                                              style: theme.typo.headline2),
                                          if (_managerId != null) ...[
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                GestureDetector(
                                                  onTap: () => _copyManagerId(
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
                                                    onTap: () => _copyManagerId(
                                                        context, theme),
                                                    child: Text(
                                                      'ID: ${_managerId!.length > 8 ? _managerId!.substring(0, 8) : _managerId!}',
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

                        // 사업자 정보 섹션 (직원일 때는 숨김)
                        if (_userRole != 'staff') ...[
                          SettingsSection(
                            margin: const EdgeInsetsDirectional.all(16),
                            title: Row(
                              children: [
                                Text('사업자 정보', style: theme.typo.body1),
                                SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () =>
                                      _showEditAllBusinessInfoDialog(context),
                                  child: Icon(
                                    Icons.edit_outlined,
                                    color: theme.color.primary,
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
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
                                      SettingsTile(
                                        leading: Icon(Icons.business,
                                            color: theme.color.primary),
                                        title: Text('사업자 등록번호'),
                                        trailing: Text(_businessNumber ?? '',
                                            style: theme.typo.body2),
                                      ),
                                      Divider(
                                          height: 1,
                                          color: theme.color.background),
                                      SettingsTile(
                                        leading: Icon(Icons.account_balance,
                                            color: theme.color.primary),
                                        title: Text('은행명'),
                                        trailing: Text(_bankName ?? '',
                                            style: theme.typo.body2),
                                      ),
                                      Divider(
                                          height: 1,
                                          color: theme.color.background),
                                      SettingsTile(
                                        leading: Icon(Icons.credit_card,
                                            color: theme.color.primary),
                                        title: Text('계좌번호'),
                                        trailing: Text(_accountNumber ?? '',
                                            style: theme.typo.body2),
                                      ),
                                      Divider(
                                          height: 1,
                                          color: theme.color.background),
                                      SettingsTile.navigation(
                                        leading: Icon(Icons.people_outline,
                                            color: theme.color.primary),
                                        title: Text('직원 관리'),
                                        trailing: FutureBuilder<int>(
                                          future: _getStaffCount(),
                                          builder: (context, snapshot) {
                                            return Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  snapshot.connectionState ==
                                                          ConnectionState
                                                              .waiting
                                                      ? '로딩 중...'
                                                      : snapshot.hasError
                                                          ? '오류'
                                                          : '${snapshot.data ?? 0}명',
                                                  style: theme.typo.body2,
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(Icons.chevron_right,
                                                    color: theme.color.subtext,
                                                    size: 20),
                                              ],
                                            );
                                          },
                                        ),
                                        onPressed: (_) {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  StaffManagementView(
                                                storeId: widget.storeId,
                                              ),
                                            ),
                                          ).then((_) {
                                            // 직원 관리 페이지에서 돌아오면 직원 수 갱신
                                            setState(() {});
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // 연락처 정보 섹션
                        SettingsSection(
                          margin: const EdgeInsetsDirectional.all(16),
                          title: Text('연락처 정보', style: theme.typo.body1),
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
                                          _formatPhoneNumber(_phoneNumber),
                                          style: theme.typo.body2),
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile(
                                      leading: Icon(Icons.public,
                                          color: theme.color.primary),
                                      title: Text('연동된 소셜계정'),
                                      trailing: Text(_loginType ?? '',
                                          style: theme.typo.body2),
                                    ),
                                    // Divider(
                                    //     height: 1,
                                    //     color: theme.color.background),
                                    // SettingsTile.navigation(
                                    //   leading: Icon(Icons.people_outline,
                                    //       color: theme.color.primary),
                                    //   title: Text('직원 관리'),
                                    //   onPressed: (_) {
                                    //     Navigator.push(
                                    //       context,
                                    //       MaterialPageRoute(
                                    //         builder: (context) =>
                                    //             StaffManagementView(
                                    //           storeId: widget.storeId,
                                    //         ),
                                    //       ),
                                    //     );
                                    //   },
                                    // ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // 일반 설정 섹션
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
                                      title: Text('알림'),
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
                                      title: Text('마케팅 정보 수신 동의'),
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

                        // 정보 섹션
                        SettingsSection(
                          margin: const EdgeInsetsDirectional.all(16),
                          title: Text('정보', style: theme.typo.body1),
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
                                      title: Text('앱 버전'),
                                      trailing: Text(_appVersion,
                                          style: theme.typo.body2),
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile.navigation(
                                      leading: Icon(Icons.description_outlined,
                                          color: theme.color.primary),
                                      title: Text('라이선스'),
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
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // 기타 섹션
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
                                      leading: Icon(Icons.mail_outline,
                                          color: theme.color.primary),
                                      title: Text('문의하기'),
                                      onPressed: (_) => _openKakaoChannel(),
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

                        // 계정 섹션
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
                                      onPressed: (_) => _logout(context),
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile.navigation(
                                      leading: Icon(Icons.person_outline,
                                          color: theme.color.primary),
                                      title: Text('고객 모드로 전환'),
                                      onPressed: (_) =>
                                          _switchToCustomerMode(context),
                                    ),
                                    Divider(
                                        height: 1,
                                        color: theme.color.background),
                                    SettingsTile.navigation(
                                      leading: Icon(Icons.delete_forever,
                                          color: theme.color.primary),
                                      title: Text('회원 탈퇴'),
                                      onPressed: (_) =>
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

  Widget _buildSettingGroup(AppTheme theme, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: theme.color.background.withOpacity(0.3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider(AppTheme theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 54),
      child: Divider(
        height: 1,
        thickness: 0.5,
        color: theme.color.subtext.withOpacity(0.2),
      ),
    );
  }

  Widget _buildSettingTile(
    AppTheme theme,
    String title, {
    IconData? icon,
    Widget? trailing,
    VoidCallback? onTap,
    Color? textColor,
    bool enabled = true,
    bool showChevron = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: icon != null
            ? Icon(
                icon,
                color: enabled
                    ? (textColor ?? theme.color.primary)
                    : theme.color.subtext,
              )
            : null,
        title: Text(
          title,
          style: theme.typo.body1.copyWith(
            color:
                textColor ?? (enabled ? theme.color.text : theme.color.subtext),
          ),
        ),
        trailing: trailing ??
            (showChevron
                ? Icon(Icons.chevron_right,
                    color: theme.color.subtext.withOpacity(0.3))
                : null),
        onTap: enabled ? onTap : null,
      ),
    );
  }

  String _formatPhoneNumber(String? phone) {
    if (phone == null || phone.isEmpty) return '';
    if (phone.length != 11) return phone;
    return '${phone.substring(0, 3)}-${phone.substring(3, 7)}-${phone.substring(7)}';
  }

  Future<void> _showEditAllBusinessInfoDialog(BuildContext context) async {
    final theme = context.read<ThemeService>().theme;

    final businessController = TextEditingController(text: _businessNumber);
    final bankController = TextEditingController(text: _bankName);
    final accountController = TextEditingController(text: _accountNumber);

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.edit_outlined,
                color: theme.color.primary,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                '사업자 정보 수정',
                style: theme.typo.headline2,
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              TextField(
                controller: businessController,
                decoration: InputDecoration(
                  labelText: '사업자 등록번호',
                  labelStyle:
                      theme.typo.subtitle2.copyWith(color: theme.color.primary),
                  hintText: '사업자 등록번호를 입력하세요',
                  hintStyle: theme.typo.body2.copyWith(color: theme.color.hint),
                  filled: true,
                  fillColor: theme.color.inactiveContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                style: theme.typo.body1,
              ),
              const SizedBox(height: 32),
              TextField(
                controller: bankController,
                decoration: InputDecoration(
                  labelText: '은행명',
                  labelStyle:
                      theme.typo.subtitle2.copyWith(color: theme.color.primary),
                  hintText: '은행명을 입력하세요',
                  hintStyle: theme.typo.body2.copyWith(color: theme.color.hint),
                  filled: true,
                  fillColor: theme.color.inactiveContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                style: theme.typo.body1,
              ),
              const SizedBox(height: 32),
              TextField(
                controller: accountController,
                decoration: InputDecoration(
                  labelText: '계좌번호',
                  labelStyle:
                      theme.typo.subtitle2.copyWith(color: theme.color.primary),
                  hintText: '계좌번호를 입력하세요',
                  hintStyle: theme.typo.body2.copyWith(color: theme.color.hint),
                  filled: true,
                  fillColor: theme.color.inactiveContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                style: theme.typo.body1,
              ),
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.color.subtext,
                    ),
                    child: Text('취소', style: theme.typo.body1),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, {
                      'businessNumber': businessController.text.trim(),
                      'bankName': bankController.text.trim(),
                      'accountNumber': accountController.text.trim(),
                    }),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.color.primary,
                      backgroundColor: theme.color.primary,
                    ),
                    child: Text('저장',
                        style: theme.typo.body1
                            .copyWith(color: theme.color.onPrimary)),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (result != null) {
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          final database = FirebaseDatabase.instance;
          await database.ref("users/${currentUser.uid}").update({
            'businessNumber': result['businessNumber'],
            'bankName': result['bankName'],
            'accountNumber': result['accountNumber'],
            'updatedAt': DateTime.now().toIso8601String(),
          });

          setState(() {
            _businessNumber = result['businessNumber'];
            _bankName = result['bankName'];
            _accountNumber = result['accountNumber'];
          });

          if (mounted) {
            showCustomToast(
              context: context,
              message: '사업자 정보가 성공적으로 변경되었습니다.',
              theme: theme,
              isSuccess: true,
            );
          }
        }
      } catch (e) {
        print('사업자 정보 업데이트 실패: $e');
        if (mounted) {
          showCustomToast(
            context: context,
            message: '사업자 정보 변경에 실패했습니다. 다시 시도해주세요.',
            theme: theme,
            isSuccess: false,
          );
        }
      }
    }
  }

  Future<void> _sendEmail() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'thurry.official@gmail.com',
      queryParameters: {
        'subject': '[Thurry] 문의사항',
      },
    );
    if (await canLaunchUrl(emailLaunchUri)) {
      await launchUrl(emailLaunchUri);
    }
  }

  Future<void> _showLicensePage(BuildContext context) async {
    final theme = context.read<ThemeService>().theme;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text('라이선스', style: theme.typo.headline1),
            backgroundColor: theme.color.background,
            elevation: 0,
          ),
          body: Column(
            children: [
              const SizedBox(height: 24),
              Image.asset(
                'assets/images/ThurryLogo2.png',
                height: 60,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 16),
              Text(
                'Thurry',
                style: theme.typo.headline1,
                textAlign: TextAlign.center,
              ),
              Text(
                'v$_appVersion',
                style: theme.typo.body2.copyWith(color: theme.color.subtext),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              const Expanded(
                child: LicensePage(
                  applicationName: '',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPolicyPage(BuildContext context) {
    // 약관 및 정책 페이지 구현
  }

  Future<void> _showEditNameDialog(BuildContext context) async {
    final theme = context.read<ThemeService>().theme;
    final TextEditingController controller =
        TextEditingController(text: _managerName);

    final newName = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.edit_outlined,
                color: theme.color.primary,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                '닉네임 변경',
                style: theme.typo.headline2,
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: '새로운 닉네임을 입력하세요',
              hintStyle: theme.typo.body2.copyWith(color: theme.color.hint),
              filled: true,
              fillColor: theme.color.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            style: theme.typo.body1,
            textAlign: TextAlign.center,
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.color.subtext,
                    ),
                    child: Text('취소', style: theme.typo.body1),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, controller.text),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.color.onPrimary,
                      backgroundColor: theme.color.primary,
                    ),
                    child: Text('저장',
                        style: theme.typo.body1
                            .copyWith(color: theme.color.onPrimary)),
                  ),
                ),
              ],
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
          setState(() => _managerName = newName);
        }
      } catch (e) {
        print('닉네임 업데이트 실패: $e');
      }
    }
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
            _managerName = userData['name'] ?? '사장님';
            _managerEmail = user.email;
            _privacyAgreed = userData['marketingAgreed'] ?? false;
          });
        }
      }
    } catch (e) {
      print('사용자 데이터 로드 중 오류: $e');
    } finally {
      setState(() => _isLoading = false);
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

  Future<int> _getStaffCount() async {
    try {
      final database = FirebaseDatabase.instance;
      int approvedCount = 0;
      int pendingCount = 0;

      // 승인된 직원 수 조회
      final approvedStaffSnapshot =
          await database.ref('stores/${widget.storeId}/staffs').get();

      // 승인 대기 중인 직원 수 조회
      final pendingStaffSnapshot =
          await database.ref('stores/${widget.storeId}/pending_staffs').get();

      // 승인된 직원 수 계산 - 배열과 맵 형태 모두 처리
      if (approvedStaffSnapshot.exists) {
        final dynamic staffsData = approvedStaffSnapshot.value;

        // 배열 형태로 저장된 경우
        if (staffsData is List) {
          // null이 아닌 항목만 카운트
          for (int i = 0; i < staffsData.length; i++) {
            if (staffsData[i] != null) {
              approvedCount++;
            }
          }
          print('승인된 직원 수(배열): $approvedCount');
        }
        // 맵 형태로 저장된 경우
        else if (staffsData is Map) {
          approvedCount = staffsData.length;
          print('승인된 직원 수(맵): $approvedCount');
        }
      }

      // 승인 대기 중인 직원 수 계산
      if (pendingStaffSnapshot.exists) {
        final pendingStaffs = pendingStaffSnapshot.value;
        if (pendingStaffs is Map) {
          pendingCount = pendingStaffs.length;
        }
        print('대기 중인 직원 수: $pendingCount');
      }

      final totalCount = approvedCount;
      print('총 직원 수: $totalCount');

      return totalCount;
    } catch (e) {
      print('직원 수 조회 중 오류 발생: $e');
      return 0;
    }
  }

  Future<void> _switchToCustomerMode(BuildContext context) async {
    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (context) {
          final theme = context.watch<ThemeService>().theme;
          return AlertDialog(
            title: Text('고객 모드로 전환', style: theme.typo.headline2),
            content: Text(
              '고객 모드로 전환하시겠습니까?\n언제든지 다시 매니저 모드로 돌아올 수 있습니다.',
              style: theme.typo.body1,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('취소', style: theme.typo.body1),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  '전환',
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
        // 고객 메인 화면으로 이동
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const CustomerMainView(),
          ),
          (route) => false, // 모든 이전 라우트 제거
        );
      }
    } catch (e) {
      print('고객 모드 전환 중 오류: $e');
      showCustomToast(
        context: context,
        message: '고객 모드 전환에 실패했습니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }
}
