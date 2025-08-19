import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:app_settings/app_settings.dart';
import 'dart:io';

import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/custom_toast.dart';
import '../../auth/views/login_view.dart';
import 'terms_webview.dart';

class ProfileSettingsView extends StatefulWidget {
  const ProfileSettingsView({super.key});

  @override
  State<ProfileSettingsView> createState() => _ProfileSettingsViewState();
}

class _ProfileSettingsViewState extends State<ProfileSettingsView>
    with WidgetsBindingObserver {
  String? _phoneNumber;
  String? _userId;
  String? _userRole;
  String? _loginType;
  String? _appVersion;
  bool _notificationsEnabled = false;
  bool _privacyAgreed = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserData();
    _fetchAppVersion();
    _checkCurrentNotificationStatus();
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
              _phoneNumber = userData['phoneNumber'] as String?;
              _userId = user.uid;
              _userRole = userData['role'] as String?;
              _loginType = userData['loginType'] as String?;
              _privacyAgreed = userData['marketingAgreed'] as bool? ?? true;
              _isLoading = false;
            });
          } else {
            setState(() {
              _userId = user.uid;
              _isLoading = false;
            });
          }
        } else {
          // 사용자 데이터가 없는 경우에도 userId는 설정
          setState(() {
            _userId = user.uid;
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('사용자 데이터 로드 중 오류: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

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

  Future<void> _fetchAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = packageInfo.version;
      });
    } catch (e) {
      print('앱 버전 정보 로드 중 오류: $e');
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
            final theme = context.read<ThemeService>().theme;
            return AlertDialog(
              title: Text('알림 권한 필요', style: theme.typo.headline4),
              content: const Text(
                '알림을 받으려면 앱 설정에서 알림 권한을 허용해주세요.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text('취소',
                      style:
                          theme.typo.body1.copyWith(color: theme.color.hint)),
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
          final theme = context.read<ThemeService>().theme;
          return AlertDialog(
            title: Text('알림 끄기', style: theme.typo.headline4),
            content: const Text(
              '알림을 끄시면 중요한 알림을 받을 수 없습니다. 계속하시겠습니까?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('취소',
                    style: theme.typo.body1.copyWith(color: theme.color.hint)),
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
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        });
        setState(() => _privacyAgreed = value);
      }
    } catch (e) {
      print('마케팅 동의 업데이트 중 오류: $e');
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

  String _formatPhoneNumber(String? phoneNumber) {
    if (phoneNumber == null || phoneNumber.isEmpty) return '등록된 번호가 없습니다';
    if (phoneNumber.length == 11 && phoneNumber.startsWith('010')) {
      return '${phoneNumber.substring(0, 3)}-${phoneNumber.substring(3, 7)}-${phoneNumber.substring(7)}';
    }
    return phoneNumber;
  }

  Future<void> _kakaoInquiry() async {
    const url = 'http://pf.kakao.com/_XFxoVn';
    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      print('카카오 채널 열기 실패: $e');
      if (mounted) {
        showCustomToast(
          context: context,
          message: '카카오 채널을 열 수 없습니다',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginView()),
          (route) => false,
        );
      }
    } catch (e) {
      print('로그아웃 실패: $e');
      if (mounted) {
        showCustomToast(
          context: context,
          message: '로그아웃에 실패했습니다',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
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
              Text('정말 떠리를 떠나시겠어요?', style: theme.typo.headline4),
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

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeService>().theme;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            '설정',
            style: theme.typo.headline2.copyWith(
              color: theme.color.text,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: theme.color.surface,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.color.text),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        backgroundColor: theme.color.surface,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '설정',
          style: theme.typo.headline2.copyWith(
            color: theme.color.text,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: theme.color.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.color.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      backgroundColor: theme.color.surface,
      body: SettingsList(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        sections: [
          // 계정 정보
          SettingsSection(
            margin: const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 8),
            title: Text(
              '계정 정보',
              style: theme.typo.headline4.copyWith(
                color: theme.color.subtext,
                fontWeight: FontWeight.bold,
              ),
            ),
            tiles: [
              if (_phoneNumber != null)
                SettingsTile.navigation(
                  leading: Icon(Icons.phone, color: theme.color.primary),
                  title: Text('전화번호',
                      style:
                          theme.typo.body1.copyWith(color: theme.color.text)),
                  value: Text(_formatPhoneNumber(_phoneNumber),
                      style: theme.typo.body2
                          .copyWith(color: theme.color.subtext)),
                ),
              if (_userId != null)
                SettingsTile.navigation(
                  leading: Icon(Icons.copy, color: theme.color.primary),
                  title: Text('사용자 ID',
                      style:
                          theme.typo.body1.copyWith(color: theme.color.text)),
                  value: Text(
                    'ID: ${_userId!.length > 8 ? _userId!.substring(0, 8) : _userId!}...',
                    style:
                        theme.typo.body2.copyWith(color: theme.color.subtext),
                  ),
                  onPressed: (context) => _copyUserId(context, theme),
                ),
              if (_loginType != null)
                SettingsTile.navigation(
                  leading: Icon(Icons.public, color: theme.color.primary),
                  title: Text('연동된 소셜계정',
                      style:
                          theme.typo.body1.copyWith(color: theme.color.text)),
                  value: Text(_loginType!,
                      style: theme.typo.body2
                          .copyWith(color: theme.color.subtext)),
                ),
            ],
          ),

          // 일반 설정
          SettingsSection(
            margin: const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 8),
            title: Text(
              '일반',
              style: theme.typo.headline4.copyWith(
                color: theme.color.subtext,
                fontWeight: FontWeight.bold,
              ),
            ),
            tiles: [
              SettingsTile.switchTile(
                leading: Icon(Icons.notifications_outlined,
                    color: theme.color.primary),
                title: Text('알림',
                    style: theme.typo.body1.copyWith(color: theme.color.text)),
                initialValue: _notificationsEnabled,
                onToggle: _handleNotificationToggle,
                activeSwitchColor: theme.color.primary,
              ),
              SettingsTile.switchTile(
                leading:
                    Icon(Icons.security_outlined, color: theme.color.primary),
                title: Text('마케팅 정보 수신 동의',
                    style: theme.typo.body1.copyWith(color: theme.color.text)),
                initialValue: _privacyAgreed,
                onToggle: _updateMarketingAgreement,
                activeSwitchColor: theme.color.primary,
              ),
            ],
          ),

          // 앱 정보
          SettingsSection(
            margin: const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 8),
            title: Text(
              '앱 정보',
              style: theme.typo.headline4.copyWith(
                color: theme.color.subtext,
                fontWeight: FontWeight.bold,
              ),
            ),
            tiles: [
              SettingsTile.navigation(
                leading: Icon(Icons.info_outline, color: theme.color.primary),
                title: Text('앱 버전',
                    style: theme.typo.body1.copyWith(color: theme.color.text)),
                value: Text(_appVersion ?? '버전 정보를 불러오는 중...',
                    style:
                        theme.typo.body2.copyWith(color: theme.color.subtext)),
              ),
            ],
          ),

          // 기타
          SettingsSection(
            margin: const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 8),
            title: Text(
              '기타',
              style: theme.typo.headline4.copyWith(
                color: theme.color.subtext,
                fontWeight: FontWeight.bold,
              ),
            ),
            tiles: [
              SettingsTile.navigation(
                leading: Icon(Icons.description_outlined,
                    color: theme.color.primary),
                title: Text('라이선스',
                    style: theme.typo.body1.copyWith(color: theme.color.text)),
                onPressed: (context) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LicensePage(
                        applicationName: 'Thurry',
                        applicationVersion: "v$_appVersion",
                        applicationIcon: Image.asset(
                          'assets/images/ThurryLogo2.png',
                          height: 60,
                          fit: BoxFit.contain,
                        ),
                        applicationLegalese: '© ${DateTime.now().year} Thurry',
                      ),
                    ),
                  );
                },
              ),
              SettingsTile.navigation(
                leading:
                    Icon(Icons.policy_outlined, color: theme.color.primary),
                title: Text('이용약관',
                    style: theme.typo.body1.copyWith(color: theme.color.text)),
                onPressed: (context) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TermsWebView(
                        url:
                            'https://warp-chokeberry-e8a.notion.site/4b1902342c684401a60222a3a3577c5c?pvs=4',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          // 고객 지원
          SettingsSection(
            margin: const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 8),
            title: Text(
              '고객 지원',
              style: theme.typo.headline4.copyWith(
                color: theme.color.subtext,
                fontWeight: FontWeight.bold,
              ),
            ),
            tiles: [
              SettingsTile.navigation(
                leading: Icon(Icons.chat, color: theme.color.primary),
                title: Text('문의하기',
                    style: theme.typo.body1.copyWith(color: theme.color.text)),
                onPressed: (context) => _kakaoInquiry(),
              ),
            ],
          ),

          // 계정 관리
          SettingsSection(
            margin: const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 8),
            title: Text(
              '계정 관리',
              style: theme.typo.headline4.copyWith(
                color: theme.color.subtext,
                fontWeight: FontWeight.bold,
              ),
            ),
            tiles: [
              SettingsTile.navigation(
                leading: Icon(Icons.logout, color: theme.color.primary),
                title: Text('로그아웃',
                    style: theme.typo.body1.copyWith(color: theme.color.text)),
                onPressed: (context) => _logout(),
              ),
              SettingsTile.navigation(
                leading: Icon(Icons.delete_forever, color: theme.color.primary),
                title: Text('회원탈퇴',
                    style: theme.typo.body1.copyWith(color: theme.color.text)),
                onPressed: (context) => _showDeleteRequestDialog(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
