import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/features/manager/views/manager_main_view.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../theme/dark_theme.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/features/manager/views/staff_management_view.dart';
import 'package:Thurry/features/manager/views/store_manager_view.dart';
import 'package:Thurry/widgets/custom_toast.dart';

class ManagerSettingView extends StatefulWidget {
  final String storeId;

  const ManagerSettingView({
    Key? key,
    required this.storeId,
  }) : super(key: key);

  @override
  State<ManagerSettingView> createState() => _ManagerSettingViewState();
}

class _ManagerSettingViewState extends State<ManagerSettingView> {
  String? _managerName;
  String? _managerEmail;
  bool _isLoading = true;
  String _appVersion = '버전 정보를 불러오는 중...';
  bool _notificationsEnabled = true;
  Store? _store;

  @override
  void initState() {
    super.initState();
    //print('ManagerSettingView storeId: ${widget.storeId}');
    _fetchManagerData();
    _fetchAppVersion();
    _fetchStoreData();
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
          _isLoading = false;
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
      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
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
        message: '회원 탈퇴 요청이 완료되었습니다. 관리자가 처리할 예정입니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: true,
      );

      await FirebaseAuth.instance.signOut();
      Navigator.of(context).pushReplacementNamed('/login');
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
          content: const Text('정말로 회원 탈퇴를 요청하시겠습니까? 요청이 접수되면 관리자가 계정을 삭제합니다.'),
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

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    //print('Building ManagerSettingView with storeId: ${widget.storeId}');

    return Scaffold(
      appBar: AppBar(
        title: Text('매니저 설정', style: theme.typo.headline1),
        backgroundColor: theme.color.surface,
        elevation: 0,
      ),
      backgroundColor: theme.color.surface,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // 프로필 섹션
                  Container(
                    color: theme.color.surface,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: theme.color.primary.withOpacity(0.1),
                          child: Icon(Icons.business_center,
                              size: 40, color: theme.color.primary),
                        ),
                        const SizedBox(height: 12),
                        Text(_managerName ?? '매니저 이름',
                            style: theme.typo.headline2),
                        const SizedBox(height: 4),
                        Text(_managerEmail ?? 'manager@email.com',
                            style: theme.typo.body1
                                .copyWith(color: theme.color.subtext)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 35),

                  // 설정 그룹
                  _buildSettingGroup(
                    theme,
                    [
                      _buildSettingTile(
                        theme,
                        '매장 관리',
                        icon: Icons.store_outlined,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ManagerMainView(),
                          ),
                        ),
                      ),
                      _buildDivider(theme),
                      _buildSettingTile(
                        theme,
                        '직원 관리',
                        icon: Icons.people_outline,
                        onTap: () {
                          print(
                              'Navigating to StaffManagementView with storeId: ${widget.storeId}');
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => StaffManagementView(
                                storeId: widget.storeId,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 35),

                  _buildSettingGroup(
                    theme,
                    [
                      // _buildSettingTile(
                      //   theme,
                      //   '다크 모드',
                      //   icon: Icons.dark_mode,
                      //   trailing: Switch.adaptive(
                      //     value: theme is DarkTheme,
                      //     onChanged: (value) => context
                      //         .read<ThemeService>()
                      //         .switchTheme(isDarkMode: value),
                      //     activeColor: theme.color.primary,
                      //   ),
                      // ),
                      // _buildDivider(theme),
                      _buildSettingTile(
                        theme,
                        '알림',
                        icon: Icons.notifications,
                        trailing: Switch.adaptive(
                          value: _notificationsEnabled,
                          onChanged: (value) =>
                              setState(() => _notificationsEnabled = value),
                          activeColor: theme.color.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 35),

                  _buildSettingGroup(
                    theme,
                    [
                      _buildSettingTile(
                        theme,
                        '로그아웃',
                        icon: Icons.logout,
                        textColor: theme.color.primary,
                        onTap: () => _logout(context),
                      ),
                      _buildDivider(theme),
                      _buildSettingTile(
                        theme,
                        '회원 탈퇴',
                        icon: Icons.delete_forever,
                        textColor: theme.color.primary,
                        onTap: () => _showDeleteRequestDialog(context),
                      ),
                    ],
                  ),
                ],
              ),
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
}
