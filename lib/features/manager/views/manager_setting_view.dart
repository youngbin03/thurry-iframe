import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../theme/dark_theme.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';

class ManagerSettingView extends StatefulWidget {
  const ManagerSettingView({Key? key}) : super(key: key);

  @override
  State<ManagerSettingView> createState() => _ManagerSettingViewState();
}

class _ManagerSettingViewState extends State<ManagerSettingView> {
  String _appVersion = '버전 정보를 불러오는 중...';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchAppVersion();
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

  Future<void> _logout() async {
    try {
      setState(() => _isLoading = true);

      final currentUser = FirebaseAuth.instance.currentUser;
      final email = currentUser?.email ?? '알 수 없음';

      await FirebaseAuth.instance.signOut();

      debugPrint('[$email] 계정으로부터 로그아웃 성공');
      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그아웃에 실패했습니다. 다시 시도해주세요.')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteAccount() async {
    try {
      setState(() => _isLoading = true);

      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('로그인된 사용자가 없습니다.')),
        );
        return;
      }

      final database = FirebaseDatabase.instance;
      final requestRef = database.ref("account_deletion_requests");
      await requestRef.child(currentUser.uid).set({
        'uid': currentUser.uid,
        'email': currentUser.email ?? '알 수 없음',
        'requestTime': DateTime.now().toIso8601String(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('회원 탈퇴 요청이 완료되었습니다. 관리자가 처리할 예정입니다.')),
      );

      await FirebaseAuth.instance.signOut();
      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('회원 탈퇴 요청에 실패했습니다. 다시 시도해주세요: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text('설정', style: theme.typo.headline1),
            backgroundColor: theme.color.surface,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: theme.color.primary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  _buildSectionTitle('앱 버전', theme),
                  _buildVersionInfo(theme),
                  const SizedBox(height: 30),
                  _buildSectionTitle('일반', theme),
                  _buildGeneralSettings(theme),
                  const SizedBox(height: 30),
                  _buildSectionTitle('계정 관리', theme),
                  _buildAccountSettings(theme),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
        if (_isLoading)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: const Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, AppTheme theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(title, style: theme.typo.headline3),
    );
  }

  Widget _buildVersionInfo(AppTheme theme) {
    return ListTile(
      leading: Icon(Icons.apps, color: theme.color.primary),
      title: Text('앱 버전', style: theme.typo.body1),
      trailing: Text(_appVersion, style: theme.typo.body1),
    );
  }

  Widget _buildGeneralSettings(AppTheme theme) {
    return Column(
      children: [
        SwitchListTile(
          title: Text('다크 모드', style: theme.typo.body1),
          value: theme is DarkTheme,
          onChanged: (value) {
            context.read<ThemeService>().switchTheme(isDarkMode: value);
          },
          activeColor: theme.color.primary,
        ),
      ],
    );
  }

  Widget _buildAccountSettings(AppTheme theme) {
    return Column(
      children: [
        ListTile(
          leading: Icon(Icons.logout, color: theme.color.primary),
          title: Text('로그아웃', style: theme.typo.body1),
          onTap: _logout,
        ),
        ListTile(
          leading: Icon(Icons.delete, color: theme.color.tertiary),
          title: Text('회원 탈퇴', style: theme.typo.body1),
          onTap: _showDeleteConfirmationDialog,
        ),
      ],
    );
  }

  Future<void> _showDeleteConfirmationDialog() async {
    final theme = context.read<ThemeService>().theme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('회원 탈퇴', style: theme.typo.headline2),
          content: const Text('정말로 회원 탈퇴를 요청하시겠습니까? 탈퇴 요청 후 복구할 수 없습니다.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('취소', style: theme.typo.body1.copyWith(color: theme.color.primary)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('확인', style: theme.typo.body1.copyWith(color: theme.color.tertiary)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteAccount();
    }
  }
}
