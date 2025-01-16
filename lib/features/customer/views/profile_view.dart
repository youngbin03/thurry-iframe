import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/bottom_button.dart';
import '../../../theme/dark_theme.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({Key? key}) : super(key: key);

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  String? _userName;
  String? _userEmail;
  bool _isLoading = true;
  String _appVersion = '버전 정보를 불러오는 중...';

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _fetchAppVersion();
  }

  Future<void> _fetchUserData() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception("로그인된 사용자가 없습니다.");
      }

      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${currentUser.uid}");

      final snapshot = await userRef.get();
      if (snapshot.exists) {
        final data = snapshot.value as Map;
        setState(() {
          _userName = data['name'] ?? '알 수 없음';
          _userEmail = data['email'] ?? '알 수 없음';
          _isLoading = false;
        });
      } else {
        setState(() {
          _userName = '알 수 없음';
          _userEmail = '알 수 없음';
          _isLoading = false;
        });
      }
    } catch (e) {
      print("사용자 정보 가져오기 실패: $e");
      setState(() {
        _userName = '오류 발생';
        _userEmail = '오류 발생';
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = '버전: ${packageInfo.version} ';
      });
    } catch (e) {
      print("앱 버전 가져오기 실패: $e");
      setState(() {
        _appVersion = '버전 정보를 불러오지 못했습니다.';
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final email = currentUser?.email ?? '알 수 없음';

      await FirebaseAuth.instance.signOut();
      debugPrint('[$email] 계정으로부터 로그아웃 성공');
      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('로그아웃에 실패했습니다. 다시 시도해주세요.')),
      );
    }
  }

  Future<void> _requestAccountDeletion(BuildContext context) async {
    try {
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
      print("탈퇴 요청 실패: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('탈퇴 요청에 실패했습니다. 다시 시도해주세요.')),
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
          content: const Text('정말로 회원 탈퇴를 요청하시겠습니까? 요청이 접수되면 관리자가 계정을 삭제합니다. 완전히 탈퇴가 완료되기까지 최대 30일이 소요될 수 있습니다.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                '취소',
                style: theme.typo.body1.copyWith(color: theme.color.primary),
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
    final theme = context.watch<ThemeService>().theme;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text('프로필', style: theme.typo.headline1),
          backgroundColor: theme.color.surface,
          elevation: 0,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8.0), // 약간 왼쪽으로 이동
              child: Switch(
                value: theme is DarkTheme,
                onChanged: (value) {
                  context.read<ThemeService>().switchTheme(isDarkMode: value);
                },
                activeColor: theme.color.primary,
              ),
            ),
          ],
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: theme.color.primary,
                            child: Icon(
                              Icons.person,
                              size: 50,
                              color: theme.color.surface,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _userName ?? '사용자 이름',
                            style: theme.typo.headline2,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _userEmail ?? 'user@email.com',
                            style: theme.typo.body1.copyWith(
                              color: theme.color.subtext,
                            ),
                          ),
                          const SizedBox(height: 30),
                          GestureDetector(
                            onTap: () => _showDeleteRequestDialog(context),
                            child: Text(
                              '회원 탈퇴',
                              style: theme.typo.body1.copyWith(
                                color: theme.color.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Text(
                      _appVersion,
                      style: theme.typo.body2.copyWith(
                        color: theme.color.subtext,
                      ),
                    ),
                  ),
                ],
              ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: BottomButton(
          text: '로그아웃',
          onPressed: () => _logout(context),
          isEnabled: true,
        ),
      ),
    );
  }
}
