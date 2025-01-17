import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/bottom_button.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({Key? key}) : super(key: key);

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  String? _userName;
  String? _userEmail;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception("로그인된 사용자가 없습니다.");
      }

      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${currentUser.uid}");

      // 사용자 정보 가져오기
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

  Future<void> _logout(BuildContext context) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final email = currentUser?.email ?? '알 수 없음';

      await FirebaseAuth.instance.signOut();

      // 로그 출력
      debugPrint('[$email] 계정으로부터 로그아웃 성공');

      // 로그아웃 후 이동
      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      // 에러 처리
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('로그아웃에 실패했습니다. 다시 시도해주세요.')),
      );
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
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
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
                  ],
                ),
              ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: BottomButton(
          text: '로그아웃',
          onPressed: () => _logout(context),
          isEnabled: true, // 로그아웃 버튼은 항상 활성화
        ),
      ),
    );
  }
}
