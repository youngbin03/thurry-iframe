import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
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
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const StoreListView(),
    const CustomerReciptView(items: [], totalAmount: 0),
    const ProfileView(),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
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
            setState(() {
              _selectedIndex = index;
            });
          },
        ),
      ),
    );
  }
}
