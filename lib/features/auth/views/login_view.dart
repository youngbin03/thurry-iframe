import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'package:firebase_database/firebase_database.dart';
import 'check_role_view.dart';
import 'package:Thurry/features/manager/views/manager_main_view.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:Thurry/features/auth/views/customer_register_view.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:Thurry/services/theme_service.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  bool _isLoading = false;

  Future<void> _handleLogin(String loginType) async {
    final authService =
        Provider.of<FirebaseAuthService>(context, listen: false);
    setState(() => _isLoading = true);

    try {
      print('🟡 로그인 시작: $loginType');
      bool success = false;
      if (loginType == 'kakao') {
        success = await authService.signInWithKakaoAndFirebase();
      } else if (loginType == 'apple') {
        success = await authService.signInWithApple() != null;
      } else if (loginType == 'guest') {
        // 게스트 로그인의 경우 바로 CustomerMainView로 이동
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const CustomerMainView()),
            (route) => false,
          );
        }
        return; // 게스트 로그인은 여기서 처리 종료
      }

      print('🟡 로그인 결과: $success');

      if (success && mounted) {
        final currentUser = authService.getCurrentUser();

        if (currentUser == null) {
          throw Exception("로그인에 실패했습니다. 사용자 정보를 가져올 수 없습니다.");
        }

        print('🟡 현재 사용자 UID: ${currentUser.uid}');

        try {
          final token = await FirebaseMessaging.instance.getToken();
          if (token != null) {
            final database = FirebaseDatabase.instance;
            final userRef = database.ref("users/${currentUser.uid}/fcmTokens");
            await userRef.child(token).set(true);
            print('🟡 FCM 토큰 저장 완료');
          }
        } catch (e) {
          print("🔴 FCM 토큰 저장 오류: $e");
        }

        // 잠시 대기 후 사용자 데이터 확인 (Firebase 동기화 시간 고려)
        await Future.delayed(const Duration(milliseconds: 500));

        final database = FirebaseDatabase.instance;
        final userRef = database.ref("users/${currentUser.uid}");
        final snapshot = await userRef.get();

        print('🟡 사용자 데이터 존재 여부: ${snapshot.exists}');

        if (!snapshot.exists) {
          print('🔴 사용자 데이터가 존재하지 않음 - CheckRole로 이동');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => CheckRoleView(loginType: loginType),
            ),
          );
          return;
        }

        final userData = snapshot.value as Map<dynamic, dynamic>? ?? {};
        final role = userData['role'] as String?;
        final isRegistrationComplete =
            userData['isRegistrationComplete'] ?? false;

        print('🟡 사용자 데이터: $userData');
        print('🟡 사용자 역할: $role');
        print('🟡 등록 완료 여부: $isRegistrationComplete');

        final List<String> requiredFields = [
          'name',
          'phoneNumber',
          'loginType',
          'createdAt',
          'isRegistrationComplete'
        ];

        bool isComplete = true;
        List<String> missingFields = [];

        for (final field in requiredFields) {
          if (!userData.containsKey(field) || userData[field] == null) {
            isComplete = false;
            missingFields.add(field);
          }
          if (field == 'isRegistrationComplete' && userData[field] != true) {
            isComplete = false;
            if (!missingFields.contains(field)) {
              missingFields.add('$field (false)');
            }
          }
        }

        print('🟡 필수 필드 완성 여부: $isComplete');
        if (!isComplete) {
          print('🟡 누락된 필드들: $missingFields');
        }

        if (role == 'manager') {
          print('🟡 매니저로 메인 화면 이동');
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const ManagerMainView()),
            (route) => false,
          );
        } else if (role == 'customer') {
          if (isComplete) {
            print('🟡 고객으로 메인 화면 이동');
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const CustomerMainView()),
              (route) => false,
            );
          } else {
            print('🟡 고객 등록 미완료 - 등록 화면으로 이동');
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => CustomerRegisterView(
                  loginType: userData['loginType'] ?? 'kakao',
                  user: currentUser,
                  userData: Map<String, dynamic>.from(userData),
                ),
              ),
            );
          }
        } else if (role == 'staff') {
          print(
              "🔍 LoginView: staff 역할 처리 - 승인상태: ${userData['approvalStatus']}");
          print("🔍 LoginView: staff 역할 처리 - storeId: ${userData['storeId']}");

          // staff 역할인 경우 승인 상태와 storeId 확인
          String approvalStatus = userData['approvalStatus'] ?? '';
          String? storeId = userData['storeId'];

          if (approvalStatus == 'approved' &&
              storeId != null &&
              storeId.isNotEmpty) {
            print("🔍 LoginView: 승인된 staff → ManagerMainView로 이동");
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const ManagerMainView()),
              (route) => false,
            );
          } else {
            print("🔍 LoginView: 미승인 staff → CustomerMainView로 이동");
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const CustomerMainView()),
              (route) => false,
            );
          }
        } else {
          print("🔍 LoginView: 알 수 없는 역할 ($role) → CheckRoleView로 이동");
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => CheckRoleView(loginType: loginType),
            ),
          );
        }
      } else if (mounted) {
        print('🔴 로그인 실패');
        showCustomToast(
          context: context,
          message: '로그인에 실패했습니다. 다시 시도해주세요.',
          theme: Theme.of(context).extension<AppTheme>()!,
          isSuccess: false,
        );
      }
    } catch (e) {
      print("🔴 로그인 처리 중 오류 발생: $e");
      String errorMessage = '로그인에 실패했습니다.';

      if (e.toString().contains('canceled')) {
        errorMessage = '로그인이 취소되었습니다.';
      } else if (e.toString().contains('network')) {
        errorMessage = '네트워크 연결을 확인해주세요.';
      } else {
        errorMessage = '로그인 중 오류가 발생했습니다. 다시 시도해주세요.';
      }

      // 안전한 테마 가져오기
      final appTheme = Theme.of(context).extension<AppTheme>();
      if (appTheme != null) {
        showCustomToast(
          context: context,
          message: errorMessage,
          theme: appTheme,
          isSuccess: false,
        );
      } else {
        // AppTheme이 없는 경우 기본 스낵바 사용
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            bottom: true,
            child: Container(
              width: screenWidth,
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  // 로고
                  Container(
                    width: screenWidth * 0.6,
                    height: screenWidth * 0.6,
                    decoration: const BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage('assets/images/ThurryLogo1.png'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.15),

                  // 카카오 로그인 버튼
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFEE500),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () => _handleLogin('kakao'),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              'assets/icons/kakao_logo.svg',
                              width: 24,
                              height: 24,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '카카오로 3초만에 로그인',
                              style: TextStyle(
                                fontFamily: 'Pretendard',
                                color: Color(0xFF191919),
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 로그인 없이 계속하기 버튼
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _handleLogin('guest'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(
                              color: Color(0xFFDDDDDD), width: 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '로그인 없이 계속하기',
                          style: TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 16,
                            fontFamily: 'Pretendard',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Padding(
                  //   padding: const EdgeInsets.symmetric(horizontal: 16),
                  //   child: SizedBox(
                  //     width: double.infinity,
                  //     height: 54,
                  //     child: ElevatedButton(
                  //       style: ElevatedButton.styleFrom(
                  //         backgroundColor: Colors.black,
                  //         shape: RoundedRectangleBorder(
                  //           borderRadius: BorderRadius.circular(14),
                  //         ),
                  //         elevation: 0,
                  //       ),
                  //       onPressed: () => _handleLogin('apple'),
                  //       child: Row(
                  //         mainAxisAlignment: MainAxisAlignment.center,
                  //         children: [
                  //           SvgPicture.asset(
                  //             'assets/icons/apple_logo.svg',
                  //             width: 24,
                  //             height: 24,
                  //             color: Colors.white,
                  //           ),
                  //           const SizedBox(width: 8),
                  //           const Text(
                  //             'Apple로 로그인',
                  //             style: TextStyle(
                  //               fontFamily: 'Pretendard',
                  //               color: Colors.white,
                  //               fontSize: 17,
                  //               fontWeight: FontWeight.w600,
                  //             ),
                  //           ),
                  //         ],
                  //       ),
                  //     ),
                  //   ),
                  // ),
                  // SizedBox(height: screenHeight * 0.05),

                  // 개인정보 처리방침 버튼
                  TextButton(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => const PrivacyPolicyBottomSheet(),
                      );
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: Color(0xFF666666),
                        ),
                        SizedBox(width: 4),
                        Text(
                          '개인정보처리방침',
                          style: TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 14,
                            fontFamily: 'Pretendard',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          // 로딩 오버레이
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}

class PrivacyPolicyBottomSheet extends StatelessWidget {
  const PrivacyPolicyBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setUserAgent(
          "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/537.36 (KHTML, like Gecko) Version/15.0 Mobile/15E148 Safari/537.36")
      ..loadRequest(Uri.parse(
          'https://warp-chokeberry-e8a.notion.site/1a57ed29c92f802686eaf4550684f385'));

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: theme.color.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.color.hint,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Text(
                  '개인정보처리방침',
                  style: theme.typo.headline3.copyWith(
                    color: theme.color.text,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.close, color: theme.color.text),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFFE0E0E0)),
          Expanded(
            child: WebViewWidget(
              controller: controller,
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<VerticalDragGestureRecognizer>(
                    () => VerticalDragGestureRecognizer()),
              },
            ),
          ),
        ],
      ),
    );
  }
}
