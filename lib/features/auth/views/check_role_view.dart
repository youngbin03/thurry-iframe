import 'package:Thurry/features/auth/views/customer_register_view.dart';
import 'package:Thurry/features/auth/views/manager_register_view.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:Thurry/features/manager/views/manager_main_view.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:Thurry/services/theme_service.dart';
import 'login_view.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CheckRoleView extends StatefulWidget {
  final String loginType; // 'kakao' 또는 'apple'

  const CheckRoleView({
    super.key,
    required this.loginType,
  });

  @override
  State<CheckRoleView> createState() => _CheckRoleViewState();
}

class _CheckRoleViewState extends State<CheckRoleView> {
  String? selectedRole;

  void _handleRoleSelection(String role) {
    setState(() {
      selectedRole = (selectedRole == role) ? null : role;
    });
  }

  Future<void> _updateUserRole(String role) async {
    // Firebase에서 현재 사용자 정보를 가져옵니다.
    User? user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      print('🟢 역할 업데이트 시작: $role (UID: ${user.uid})');

      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${user.uid}");

      try {
        // 현재 사용자 정보를 먼저 확인
        final snapshot = await userRef.get();
        Map<String, dynamic> currentData = {};

        if (snapshot.exists) {
          currentData = Map<String, dynamic>.from(snapshot.value as Map);
          print('🟢 기존 사용자 데이터: $currentData');
        }

        // 역할 정보 업데이트
        currentData['role'] = role;
        currentData['updatedAt'] = ServerValue.timestamp;

        // 전체 데이터를 다시 저장하여 확실히 업데이트
        await userRef.set(currentData);
        print('🟢 역할 업데이트 완료: $currentData');

        // 업데이트 확인
        final verifySnapshot = await userRef.get();
        if (verifySnapshot.exists) {
          final verifyData = verifySnapshot.value as Map<dynamic, dynamic>;
          print('🟢 업데이트 검증: ${verifyData['role']}');
        }
      } catch (e) {
        print('🔴 역할 업데이트 실패: $e');
        rethrow;
      }
    } else {
      print("🔴 로그인된 사용자가 없습니다.");
    }
  }

  Future<void> _handleRoleSubmit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // 사용자가 로그인되어 있지 않은 경우 처리
      print("🔴 로그인된 사용자가 없습니다.");
      return;
    }

    print('🟢 역할 제출 시작: $selectedRole');

    try {
      await _updateUserRole(selectedRole!);

      // 역할 업데이트 후 잠시 대기
      await Future.delayed(const Duration(milliseconds: 300));

      if (selectedRole == 'manager') {
        print('🟢 매니저 등록 화면으로 이동');
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ManagerRegisterView(
              loginType: widget.loginType,
              user: user,
            ),
          ),
        );
      } else {
        print('🟢 고객 등록 화면으로 이동');
        if (widget.loginType == 'kakao') {
          // 카카오 로그인 사용자는 바로 메인 화면으로
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const CustomerMainView(),
            ),
          );
        } else {
          // 애플 로그인 사용자는 등록 화면으로
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => CustomerRegisterView(
                loginType: widget.loginType,
                user: user,
              ),
            ),
          );
        }
      }
    } catch (e) {
      print('🔴 역할 제출 중 오류: $e');
      // 오류 발생 시 사용자에게 알림
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('역할 설정 중 오류가 발생했습니다. 다시 시도해주세요.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final typo = context.typo;
    final color = context.color;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Transform.scale(
            scaleX: -1,
            child: SvgPicture.asset(
              'assets/icons/chevron-right.svg',
              colorFilter: ColorFilter.mode(
                Colors.black,
                BlendMode.srcIn,
              ),
              width: 32,
              height: 32,
            ),
          ),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LoginView()),
            );
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),
              Text(
                '어떤 목적으로\n떠리를 가입하시나요?',
                style: typo.headline1,
                textAlign: TextAlign.start,
              ),
              const SizedBox(height: 16),
              Text(
                '사용목적에 맞게 선택해주세요!',
                style: typo.headline3.copyWith(color: color.onHintContainer),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 1),
              Row(
                children: [
                  Expanded(
                    child: _RoleSelectionButton(
                      onTap: () => _handleRoleSelection('manager'),
                      imagePath: 'assets/images/store.png',
                      label: '사장님',
                      typo: typo,
                      color: color,
                      isSelected: selectedRole == 'manager',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _RoleSelectionButton(
                      onTap: () => _handleRoleSelection('customer'),
                      imagePath: 'assets/images/customer.png',
                      label: '고객',
                      typo: typo,
                      color: color,
                      isSelected: selectedRole == 'customer',
                    ),
                  ),
                ],
              ),
              const Spacer(flex: 2),
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: selectedRole != null ? _handleRoleSubmit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          selectedRole != null ? color.primary : Colors.white,
                      foregroundColor:
                          selectedRole != null ? Colors.white : color.text,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      '선택하기',
                      style: typo.headline3.copyWith(
                        color:
                            selectedRole != null ? Colors.white : color.subtext,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleSelectionButton extends StatefulWidget {
  final VoidCallback onTap;
  final String imagePath;
  final String label;
  final AppTypo typo;
  final AppColor color;
  final bool isSelected;

  const _RoleSelectionButton({
    required this.onTap,
    required this.imagePath,
    required this.label,
    required this.typo,
    required this.color,
    required this.isSelected,
  });

  @override
  State<_RoleSelectionButton> createState() => _RoleSelectionButtonState();
}

class _RoleSelectionButtonState extends State<_RoleSelectionButton> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    widget.onTap();
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final buttonHeight = screenHeight * 0.25;
    final imageSize = screenHeight * 0.15;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: Transform.scale(
        scale: _isPressed ? 0.95 : 1.0,
        alignment: Alignment.center,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          height: buttonHeight,
          padding: EdgeInsets.all(screenHeight * 0.02),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: widget.isSelected ? widget.color.secondary : Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(_isPressed ? 0.05 : 0.1),
                blurRadius: _isPressed ? 5 : 10,
                offset: Offset(0, _isPressed ? 2 : 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                widget.imagePath,
                height: imageSize,
                width: imageSize,
                fit: BoxFit.contain,
              ),
              SizedBox(height: screenHeight * 0.015),
              Text(
                widget.label,
                style: widget.typo.subtitle1.copyWith(
                  color: widget.isSelected ? Colors.white : widget.color.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
