import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import '../../../services/app_version_service.dart';
import '../../../widgets/app_update_onboarding.dart';
import 'store_list_view.dart';
import 'customer_recipt_view.dart';
import 'profile_view.dart';

class CustomerMainView extends StatefulWidget {
  final int initialIndex;

  const CustomerMainView({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<CustomerMainView> createState() => _CustomerMainViewState();
}

class _CustomerMainViewState extends State<CustomerMainView> {
  late int _selectedIndex;
  final GlobalKey<StoreListViewState> _storeListKey = GlobalKey();
  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    print('Initial Index: ${widget.initialIndex}');
    _selectedIndex = widget.initialIndex;

    // 온보딩 체크 및 표시
    _checkAndShowOnboarding();
    _screens = [
      StoreListView(key: _storeListKey),
      const CustomerReciptView(),
      const ProfileView(),
    ];
  }

  /// 앱 업데이트 온보딩 체크 및 표시
  Future<void> _checkAndShowOnboarding() async {
    // 위젯이 완전히 빌드된 후에 실행
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final shouldShow = await AppVersionService.shouldShowOnboarding();

        if (shouldShow && mounted) {
          // 온보딩 표시
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AppUpdateOnboarding(
              onComplete: () async {
                // 온보딩 완료 후 기록
                await AppVersionService.markOnboardingShown();
                print('✅ [Onboarding] 온보딩 완료 처리');
              },
            ),
          );
        }
      } catch (e) {
        print('🔴 [Onboarding] 온보딩 체크 실패: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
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
                  'assets/icons/profile.svg',
                  colorFilter: ColorFilter.mode(
                    _selectedIndex == 2
                        ? theme.color.primary
                        : theme.color.subtext,
                    BlendMode.srcIn,
                  ),
                  width: _selectedIndex == 2 ? 32 : 28,
                ),
              ),
              label: '프로필',
            ),
          ],
          onTap: (index) {
            if (_selectedIndex == index && index == 0) {
              _storeListKey.currentState?.onRefresh();
            }
            setState(() {
              _selectedIndex = index;
            });
          },
        ),
      ),
    );
  }
}
