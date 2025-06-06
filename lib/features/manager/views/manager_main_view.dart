import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'package:Thurry/features/auth/views/check_role_view.dart';
import 'package:Thurry/features/auth/views/login_view.dart';
import 'package:Thurry/features/manager/views/discount_manager_view.dart';
import 'package:Thurry/features/manager/views/manager_receipt_view.dart';
import 'package:Thurry/features/manager/views/store_manager_view.dart';
import 'package:Thurry/features/manager/views/store_register_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ManagerMainView extends StatefulWidget {
  const ManagerMainView({Key? key}) : super(key: key);

  @override
  State<ManagerMainView> createState() => _ManagerMainViewState();
}

class _ManagerMainViewState extends State<ManagerMainView> {
  int _selectedIndex = 0;
  String storeId = '';
  String storeName = '';
  bool _isLoading = true;

  final GlobalKey<DiscountManagerViewState> _discountManagerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _initializeStoreId();
  }

  Future<void> _initializeStoreId() async {
    final authService = context.read<FirebaseAuthService>();
    final userId = authService.getCurrentUserUid();

    if (userId != null) {
      try {
        final database = FirebaseDatabase.instance;
        final userRef = database.ref("users/$userId");
        final snapshot = await userRef.get();

        if (snapshot.exists) {
          final userData = snapshot.value as Map<dynamic, dynamic>;

          // 직원의 경우 승인 상태를 우선 확인
          final role = userData['role'] as String?;
          if (role == 'staff') {
            final approvalStatus = userData['approvalStatus'] as String?;
            if (approvalStatus == 'approved') {
              // 승인된 직원은 storeId만 확인
              final String? id = userData['storeId'] as String?;
              if (id != null) {
                setState(() {
                  storeId = id;
                  storeName = userData['storeName'] ?? '';
                  _isLoading = false;
                });
                return; // 직원은 여기서 처리 완료
              }
            }
            // 미승인 직원이거나 storeId가 없는 경우 체크롤뷰로 이동
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => CheckRoleView(
                    loginType: userData['loginType'] ?? 'kakao',
                  ),
                ),
              );
            }
            return;
          }

          // 매니저의 경우 기존 로직 유지
          // 사용자 등록이 완료되지 않은 경우 처리
          if (userData['isRegistrationComplete'] != true) {
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => CheckRoleView(
                    loginType: userData['loginType'] ?? 'kakao',
                  ),
                ),
              );
            }
            return;
          }

          final String? id = userData['storeId'] as String?;
          if (id != null) {
            setState(() {
              storeId = id;
              storeName = userData['storeName'] ?? '';
              _isLoading = false;
            });
          } else {
            // 등록이 완료되었지만 storeId가 없는 경우 - 데이터 불일치 상황
            print('등록 완료된 사용자이지만 storeId가 없습니다. 매장 등록 화면으로 이동합니다.');
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => StoreRegisterView(
                    user: FirebaseAuth.instance.currentUser!,
                    storeName: userData['storeName'] ?? '',
                    storeAddress: userData['storeAddress'] ?? '',
                  ),
                ),
              );
            }
          }
        } else {
          // 사용자 정보가 없는 경우
          if (mounted) {
            Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (context) => const LoginView()));
          }
        }
      } catch (e) {
        // 오류 로그 한 번만 기록
        print('스토어 정보 조회 중 오류 발생: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        color: Colors.black.withOpacity(0.3),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final List<Widget> screens = [
      StoreManagerView(storeName: storeName),
      ManagerReceiptView(storeId: storeId),
      DiscountManagerView(key: _discountManagerKey),
    ];

    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          boxShadow: theme.deco.shadow,
        ),
        child: BottomNavigationBar(
          backgroundColor: theme.color.surface,
          selectedItemColor: theme.color.primary,
          unselectedItemColor: theme.color.subtext,
          selectedLabelStyle: theme.typo.body2,
          unselectedLabelStyle: theme.typo.body2,
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          iconSize: 24,
          selectedIconTheme: const IconThemeData(size: 28),
          unselectedIconTheme: const IconThemeData(size: 28),
          items: [
            BottomNavigationBarItem(
              icon: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: SvgPicture.asset(
                  'assets/icons/shop.svg',
                  colorFilter: ColorFilter.mode(
                    _selectedIndex == 0
                        ? theme.color.primary
                        : theme.color.subtext,
                    BlendMode.srcIn,
                  ),
                  width: _selectedIndex == 0 ? 32 : 28,
                ),
              ),
              label: '매장',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: SvgPicture.asset(
                  'assets/icons/receipt.svg',
                  colorFilter: ColorFilter.mode(
                    _selectedIndex == 1
                        ? theme.color.primary
                        : theme.color.subtext,
                    BlendMode.srcIn,
                  ),
                  width: _selectedIndex == 1 ? 32 : 28,
                ),
              ),
              label: '예약',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: SvgPicture.asset(
                  'assets/icons/percentage-square.svg',
                  colorFilter: ColorFilter.mode(
                    _selectedIndex == 2
                        ? theme.color.primary
                        : theme.color.subtext,
                    BlendMode.srcIn,
                  ),
                  width: _selectedIndex == 2 ? 32 : 28,
                ),
              ),
              label: '마감할인',
            ),
          ],
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });

            if (index == 2) {
              _discountManagerKey.currentState?.refreshData();
            }
          },
        ),
      ),
    );
  }
}
