import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../services/app_version_service.dart';
import '../../../widgets/thurry_pass_experience_dialog.dart';
import '../../../services/analytics_service.dart';
import 'thurry_pass_preorder_view.dart';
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

  /// 떠리패스 체험 다이얼로그 체크 및 표시
  Future<void> _checkAndShowOnboarding() async {
    // 위젯이 완전히 빌드된 후에 실행
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final shouldShow = await AppVersionService.shouldShowOnboarding();

        if (shouldShow && mounted) {
          // Analytics: 다이얼로그 표시 기록
          await AnalyticsService.trackPassExperienceDialog(
            action: 'shown',
            additionalData: {
              'trigger': 'first_time_after_update',
            },
          );

          // 새로운 떠리패스 체험 다이얼로그 표시
          await ThurryPassExperienceDialog.show(
            context: context,
            onExperience: () async {
              // Analytics: 체험하기 클릭 기록
              await AnalyticsService.trackPassExperienceDialog(
                action: 'experience_clicked',
              );

              // 온보딩 완료 기록
              await AppVersionService.markOnboardingShown();

              // 떠리패스 사전예약 화면으로 이동
              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ThurryPassPreorderView(),
                  ),
                );
              }
            },
            onLater: () async {
              // Analytics: 다음에 보기 클릭 기록
              await AnalyticsService.trackPassExperienceDialog(
                action: 'later_clicked',
              );

              // 온보딩 완료 기록 (다음에 다시 보지 않도록)
              await AppVersionService.markOnboardingShown();
            },
            onClose: () async {
              // Analytics: 닫기 클릭 기록
              await AnalyticsService.trackPassExperienceDialog(
                action: 'closed',
              );

              // 온보딩 완료 기록
              await AppVersionService.markOnboardingShown();
            },
          );
        }
      } catch (e) {
        print('🔴 [PassExperience] 떠리패스 체험 다이얼로그 표시 실패: $e');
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
