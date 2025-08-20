import 'dart:async';

import 'package:Thurry/features/customer/models/cart_item.dart';
import 'package:Thurry/features/customer/models/product.dart';
import 'package:Thurry/features/customer/models/store.dart';

import 'package:Thurry/theme/component/counter_badge.dart';
import 'package:Thurry/widgets/counter_button.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/cart_service.dart';
import '../services/store_service.dart';
import 'package:intl/intl.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../auth/views/login_view.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class StoreHomeView extends StatefulWidget {
  final String storeName;

  const StoreHomeView({
    super.key,
    required this.storeName,
  });

  @override
  State<StoreHomeView> createState() => _StoreHomeViewState();
}

class _StoreHomeViewState extends State<StoreHomeView> {
  bool _isCollapsed = false;
  final Map<String, GlobalKey<_ShakeTextState>> _shakeKeys = {};
  int _currentImageIndex = 0;
  final PageController _pageController = PageController();
  Timer? _timer;
  StreamSubscription? _stockSubscription;
  StreamSubscription? _menuSubscription;
  final RefreshController _refreshController = RefreshController();
  StreamSubscription? _dailyStockSubscription;

  @override
  void initState() {
    super.initState();
    _initializeStoreData();
    _setupStockListener();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startImageTimer();
      _precacheStoreImages();
    });
  }

  Future<void> _initializeStoreData() async {
    final storeService = context.read<StoreService>();
    final store = storeService.getStoreByName(widget.storeName);
    if (store != null) {
      await storeService.loadStoreDailyStock(store.id);
    }
  }

  void _setupStockListener() {
    final storeService = context.read<StoreService>();
    final store = storeService.getStoreByName(widget.storeName);
    if (store == null) return;

    // 1. dailyDiscounts 리스너 (재고, 할인율)
    final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');
    final dailyDiscountsRef = FirebaseDatabase.instance
        .ref()
        .child('dailyDiscounts')
        .child(store.id)
        .child(today);

    // 2. menus 리스너 (메뉴 추가/삭제)
    final menusRef = FirebaseDatabase.instance
        .ref()
        .child('stores')
        .child(store.id)
        .child('menus');

    _stockSubscription = dailyDiscountsRef.onValue.listen((event) {
      if (!mounted) return;
      storeService.loadStoreDailyStock(store.id).then((_) {
        if (mounted) setState(() {});
      });
    });

    _menuSubscription = menusRef.onValue.listen((event) {
      if (!mounted) return;
      storeService.loadStoreMenus(store.id).then((_) {
        if (mounted) setState(() {});
      });
    });
  }

  @override
  void dispose() {
    _refreshController.dispose();
    _timer?.cancel();
    _stockSubscription?.cancel();
    _menuSubscription?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startImageTimer() {
    _timer?.cancel();
    final store = context.read<StoreService>().getStoreByName(widget.storeName);
    if (store == null || store.imageUrls.isEmpty) return;

    if (!_pageController.hasClients) return;

    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || !_pageController.hasClients) {
        timer.cancel();
        return;
      }

      if (_currentImageIndex < store.imageUrls.length - 1) {
        setState(() {
          _currentImageIndex++;
        });
        _pageController.animateToPage(
          _currentImageIndex,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      } else {
        setState(() {
          _currentImageIndex = 0;
        });
        _pageController.animateToPage(
          0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  // 이미지 프리로딩 메서드 추가
  void _precacheStoreImages() {
    final store = context.read<StoreService>().getStoreByName(widget.storeName);
    if (store != null) {
      for (var imageUrl in store.imageUrls) {
        precacheImage(NetworkImage(imageUrl), context);
      }
    }
  }

  Future<void> onRefresh() async {
    try {
      final storeService = context.read<StoreService>();
      final store = storeService.getStoreByName(widget.storeName);

      if (store != null) {
        // 매장 재고 정보 새로고침
        await storeService.loadStoreDailyStock(store.id);

        // 이미지 프리캐싱 다시 실행
        if (mounted) {
          _precacheStoreImages();
        }
      }

      if (mounted) {
        setState(() {});
        _refreshController.refreshCompleted();
      }
    } catch (e) {
      print('새로고침 실패: $e');
      _refreshController.refreshFailed();
    }
  }

  // 로그인 확인 및 다이얼로그 표시
  bool _checkLoginAndShowDialog() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // 비로그인 사용자인 경우 로그인 다이얼로그 표시
      _showLoginDialog();
      return false;
    }

    return true;
  }

  /// 주소 복사 기능
  Future<void> _copyAddress(String address) async {
    await Clipboard.setData(ClipboardData(text: address));
    final theme = context.read<ThemeService>().theme;

    showCustomToast(
      context: context,
      message: '주소가 복사되었습니다',
      theme: theme,
      isSuccess: true,
    );
  }

  /// 네이버 지도 앱 열기
  Future<void> _openNaverMap(String address) async {
    try {
      // 네이버 지도 앱 URL 스키마
      final naverMapUrl = 'nmap://search?query=${Uri.encodeComponent(address)}';
      final naverMapUri = Uri.parse(naverMapUrl);

      // 네이버 지도 앱이 설치되어 있는지 확인하고 열기
      if (await canLaunchUrl(naverMapUri)) {
        await launchUrl(naverMapUri, mode: LaunchMode.externalApplication);
      } else {
        // 네이버 지도 앱이 없으면 웹 버전으로 열기
        final webUrl =
            'https://map.naver.com/v5/search/${Uri.encodeComponent(address)}';
        final webUri = Uri.parse(webUrl);

        if (await canLaunchUrl(webUri)) {
          await launchUrl(webUri, mode: LaunchMode.externalApplication);
        } else {
          final theme = context.read<ThemeService>().theme;
          showCustomToast(
            context: context,
            message: '지도를 열 수 없습니다',
            theme: theme,
            isSuccess: false,
          );
        }
      }
    } catch (e) {
      print('네이버 지도 열기 실패: $e');
      final theme = context.read<ThemeService>().theme;
      showCustomToast(
        context: context,
        message: '지도를 열 수 없습니다',
        theme: theme,
        isSuccess: false,
      );
    }
  }

  // 로그인 다이얼로그 표시
  void _showLoginDialog() {
    final theme = context.read<ThemeService>().theme;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 떠리 로고
              Container(
                width: 80,
                height: 80,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: theme.color.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/ThurryLogo2.png',
                    width: 80,
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.shopping_bag_outlined,
                        size: 40,
                        color: theme.color.primary,
                      );
                    },
                  ),
                ),
              ),

              // 제목
              Text(
                '로그인이 필요해요',
                style: theme.typo.headline2.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.color.text,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              // 설명 텍스트
              Text(
                '장바구니에 상품을 담으려면\n로그인이 필요합니다',
                style: theme.typo.body1.copyWith(
                  color: theme.color.subtext,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              // 버튼들
              Row(
                children: [
                  // 취소 버튼
                  Expanded(
                    flex: 1,
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: theme.color.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.color.hint.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.color.subtext,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          '취소',
                          style: theme.typo.body1.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // 로그인 버튼
                  Expanded(
                    flex: 2,
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.color.primary,
                            theme.color.primary.withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // 다이얼로그 닫기
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const LoginView()),
                            (route) => false,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.login_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '로그인하기',
                              style: theme.typo.body2.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final cartService = context.watch<CartService>();
    final storeService = context.watch<StoreService>();
    final store = storeService.getStoreByName(widget.storeName);

    if (store == null) {
      return const Scaffold(
        body: Center(
          child: Text('매장 정보를 찾을 수 없습니다.'),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          SmartRefresher(
            enablePullDown: true,
            controller: _refreshController,
            onRefresh: onRefresh,
            header: CustomHeader(
              builder: (context, mode) {
                return Container(
                  height: 0, // 헤더 높이를 0으로 설정
                  color: Colors.transparent,
                );
              },
              height: 0, // 전체 헤더 높이도 0으로
              refreshStyle: RefreshStyle.Behind, // 컨텐츠 뒤에서 새로고침 효과
            ),
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(), // iOS 스타일 스크롤 효과
              slivers: [
                SliverAppBar(
                  expandedHeight: 200,
                  pinned: true,
                  stretch: true,
                  stretchTriggerOffset: 150.0, // 스트레치 트리거 거리
                  onStretchTrigger: () async {
                    // 스트레치시 새로고침 트리거
                    await onRefresh();
                  },
                  backgroundColor: theme.color.surface,
                  title: _isCollapsed
                      ? Row(
                          children: [
                            Expanded(
                              child: Text(
                                store.name,
                                style: theme.typo.headline4.copyWith(
                                  color: theme.color.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.color.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.access_time,
                                    size: 14,
                                    color: theme.color.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    store.closingTime,
                                    style: theme.typo.body2.copyWith(
                                      color: theme.color.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : null,
                  flexibleSpace: LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                      if (constraints.biggest.height <=
                          kToolbarHeight +
                              MediaQuery.of(context).padding.top +
                              32) {
                        if (!_isCollapsed) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            setState(() => _isCollapsed = true);
                          });
                        }
                      } else {
                        if (_isCollapsed) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            setState(() => _isCollapsed = false);
                          });
                        }
                      }
                      return FlexibleSpaceBar(
                        stretchModes: const [
                          StretchMode.zoomBackground, // 배경 확대
                        ],
                        background: Stack(
                          fit: StackFit.expand,
                          children: [
                            PageView.builder(
                              controller: _pageController,
                              onPageChanged: (index) {
                                setState(() {
                                  _currentImageIndex = index;
                                });
                                _startImageTimer();
                              },
                              itemCount: store.imageUrls.length,
                              itemBuilder: (context, index) {
                                return Image.network(
                                  store.imageUrls[index],
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    print('이미지 로딩 에러: $error');
                                    return Container(
                                      color: theme.color.hintContainer,
                                      child: Center(
                                        child: Icon(
                                          Icons.image_not_supported,
                                          color: theme.color.subtext,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withOpacity(0.3),
                                      Colors.transparent,
                                      Colors.black.withOpacity(0.3),
                                    ],
                                    stops: const [0.0, 0.5, 1.0],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 16,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: store.imageUrls
                                    .asMap()
                                    .entries
                                    .map((entry) {
                                  return Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _currentImageIndex == entry.key
                                          ? Colors.white
                                          : Colors.white.withOpacity(0.5),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  leading: IconButton(
                    icon: Transform.scale(
                      scaleX: -1,
                      child: SvgPicture.asset(
                        'assets/icons/chevron-right.svg',
                        colorFilter: ColorFilter.mode(
                          _isCollapsed
                              ? theme.color.primary
                              : theme.color.onPrimary,
                          BlendMode.srcIn,
                        ),
                        width: 32,
                        height: 32,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  actions: [
                    // 알림 버튼 추가
                    Consumer<StoreService>(
                      builder: (context, storeService, child) {
                        final isEnabled =
                            storeService.isStoreNotificationEnabled(store.id);
                        return IconButton(
                          icon: Icon(
                            isEnabled
                                ? Icons.notifications
                                : Icons.notifications_outlined,
                            size: 28,
                            color: isEnabled
                                ? theme.color.primary
                                : theme.color.onPrimary,
                          ),
                          onPressed: () async {
                            await storeService
                                .toggleStoreNotification(store.id);
                            showCustomToast(
                              context: context,
                              message: isEnabled
                                  ? '${store.name} 매장 오픈 알림이 해제되었습니다'
                                  : '${store.name} 매장 오픈 알림이 설정되었습니다',
                              theme: theme,
                            );
                          },
                        );
                      },
                    ),
                    Stack(
                      children: [
                        CounterBadge(
                          isShow: cartService.totalQuantity > 0,
                          label: cartService.totalQuantity.toString(),
                          child: IconButton(
                            icon: SvgPicture.asset(
                              'assets/icons/basket.svg',
                              colorFilter: ColorFilter.mode(
                                _isCollapsed
                                    ? theme.color.primary
                                    : theme.color.onPrimary,
                                BlendMode.srcIn,
                              ),
                              width: 28,
                              height: 28,
                            ),
                            onPressed: () {
                              // 로그인 상태 확인
                              if (!_checkLoginAndShowDialog()) {
                                return;
                              }
                              Navigator.pushNamed(context, '/cart_view');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                  ],
                ),

                // 가게 정보
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                store.name,
                                style: theme.typo.headline1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: theme.color.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.access_time,
                                    size: 16,
                                    color: theme.color.onPrimary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '마감 ${store.closingTime}',
                                    style: theme.typo.body1.copyWith(
                                      color: theme.color.onPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 16, color: theme.color.subtext),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                store.address,
                                style: theme.typo.body1.copyWith(
                                  color: theme.color.subtext,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.color.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Consumer<StoreService>(
                                builder: (context, storeService, child) {
                                  final totalStock =
                                      storeService.getStoreTotalStock(store.id);
                                  return Column(
                                    children: [
                                      Text(
                                        '남은 수량',
                                        style: theme.typo.body2.copyWith(
                                          color: theme.color.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${totalStock}개',
                                        style: theme.typo.headline2.copyWith(
                                          color: theme.color.primary,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              Column(
                                children: [
                                  Text(
                                    '최소 할인율',
                                    style: theme.typo.body2.copyWith(
                                      color: theme.color.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${(storeService.getStoreMinimumDiscount(store.id) * 100).toStringAsFixed(0)}%',
                                    style: theme.typo.headline2.copyWith(
                                      color: theme.color.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 메뉴 목록
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    cartService.totalQuantity > 0
                        ? MediaQuery.of(context).padding.bottom + 120
                        : 56,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 매장 위치 지도
                        _buildStoreLocationMap(store, theme),
                        const SizedBox(height: 12),
                        Text('할인 메뉴', style: theme.typo.headline2),
                        const SizedBox(height: 12),
                        _buildMenuGrid(context, store, theme),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 장바구니 버튼 추가
          if (cartService.totalQuantity > 0)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.color.surface,
                  boxShadow: [
                    BoxShadow(
                      color: theme.color.text.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  bottom: MediaQuery.of(context).padding.bottom + 16,
                  top: 16,
                ),
                child: InkWell(
                  onTap: () {
                    // 로그인 상태 확인
                    if (!_checkLoginAndShowDialog()) {
                      return;
                    }
                    Navigator.pushNamed(context, '/cart_view');
                  },
                  child: Container(
                    height: 60,
                    decoration: BoxDecoration(
                      color: theme.color.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isNarrow = constraints.maxWidth < 320; // 좁은 화면 기준

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: isNarrow
                                  ? Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '${NumberFormat('#,###').format(cartService.totalOriginalAmount)}원',
                                          style: theme.typo.body2.copyWith(
                                            color: theme.color.onPrimary
                                                .withOpacity(0.8),
                                            decoration:
                                                TextDecoration.lineThrough,
                                            decorationColor:
                                                theme.color.onPrimary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${NumberFormat('#,###').format(cartService.totalAmount)}원',
                                          style: theme.typo.headline5.copyWith(
                                            color: theme.color.onPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${NumberFormat('#,###').format(cartService.totalOriginalAmount)}원',
                                          style: theme.typo.body1.copyWith(
                                            color: theme.color.onPrimary
                                                .withOpacity(0.8),
                                            decoration:
                                                TextDecoration.lineThrough,
                                            decorationColor:
                                                theme.color.onPrimary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${NumberFormat('#,###').format(cartService.totalAmount)}원',
                                          style: theme.typo.headline5.copyWith(
                                            color: theme.color.onPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                '•',
                                style: theme.typo.subtitle1.copyWith(
                                  color: theme.color.onPrimary.withOpacity(0.5),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isNarrow ? '장바구니' : '장바구니 보기',
                                  style: (isNarrow
                                          ? theme.typo.headline3
                                          : theme.typo.headline3)
                                      .copyWith(
                                    color: theme.color.onPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: theme.color.onPrimary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      cartService.totalQuantity.toString(),
                                      style: theme.typo.body2.copyWith(
                                        color: theme.color.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMenuGrid(BuildContext context, Store store, AppTheme theme) {
    final today = DateTime.now().toString().split(' ')[0].replaceAll('-', '');

    return StreamBuilder<DatabaseEvent>(
      stream: FirebaseDatabase.instance
          .ref()
          .child('dailyDiscounts')
          .child(store.id)
          .child(today)
          .onValue,
      builder: (context, dailySnapshot) {
        // StreamBuilder에서 직접 데이터 처리
        final storeService = context.read<StoreService>();

        // 현재 Firebase 데이터로부터 실제 재고 맵 생성
        final Map<String, int> currentStockMap = {};

        // 1단계: 모든 메뉴를 먼저 0으로 초기화
        for (final product in store.products) {
          currentStockMap[product.name] = 0;
        }

        // 2단계: Firebase 데이터가 있으면 실제 값으로 덮어쓰기
        if (dailySnapshot.hasData &&
            dailySnapshot.data!.snapshot.value != null) {
          final data =
              dailySnapshot.data!.snapshot.value as Map<dynamic, dynamic>;

          data.forEach((menuId, menuData) {
            if (menuData is Map) {
              final menuName = menuData['menuName']?.toString() ?? '';
              final quantity = menuData['quantity'] ?? 0;

              currentStockMap[menuName] = quantity;
            }
          });
        }

        // 3단계: 모든 재고를 한 번에 업데이트하고 notifyListeners 호출
        bool hasChanges = false;
        for (final entry in currentStockMap.entries) {
          final currentValue = storeService.getDailyStock(entry.key);
          if (currentValue != entry.value) {
            hasChanges = true;
            storeService.updateDailyStockDirectly(entry.key, entry.value);

            // 디버깅: 변경 사항 로그
            if (entry.value == 0 && currentValue > 0) {
              print('DEBUG: ${entry.key} 수량 변경: $currentValue → 0');
            }
          }
        }

        // 변경사항이 있으면 Consumer들에게 알림
        if (hasChanges) {
          print('DEBUG: 재고 변경 감지됨, 전체 개수 업데이트 필요');
          // 다음 프레임에서 notifyListeners 호출 (StreamBuilder rebuild 충돌 방지)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final totalStock = storeService.getStoreTotalStock(store.id);
            print('DEBUG: 전체 개수 업데이트 후: $totalStock');
            storeService.forceNotifyListeners();
          });
        }

        // 모든 메뉴를 표시하되 수량순으로 정렬
        List<Product> availableProducts = List<Product>.from(store.products);

        // StoreService를 통해 각 메뉴의 수량 확인하고 정렬
        availableProducts.sort((a, b) {
          final stockA = storeService.getDailyStock(a.name);
          final stockB = storeService.getDailyStock(b.name);
          return stockB.compareTo(stockA); // 내림차순 정렬
        });

        // 매장에 등록된 메뉴가 없을 때만 EmptyView 표시
        if (store.products.isEmpty) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.color.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.color.primary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.color.primary.withOpacity(0.05),
                  ),
                  child: Image.asset(
                    'assets/images/ThurryLogo2.png',
                    height: 60,
                    color: theme.color.primary.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '등록된 메뉴가 없습니다',
                  style: theme.typo.headline4.copyWith(
                    color: theme.color.subtext,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.only(top: 8),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio:
                MediaQuery.of(context).size.width > 600 ? 0.8 : 0.7,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: availableProducts.length,
          itemBuilder: (context, index) {
            return _buildMenuItem(
              theme,
              availableProducts[index],
            );
          },
        );
      },
    );
  }

  Widget _buildMenuItem(AppTheme theme, Product product) {
    final menuId = '${product.name}_${DateTime.now().millisecondsSinceEpoch}';
    _shakeKeys[menuId] ??= GlobalKey<_ShakeTextState>();

    return Consumer2<CartService, StoreService>(
      builder: (context, cartService, storeService, child) {
        final currentStock = storeService.getDailyStock(product.name);
        final existingItem = cartService.getCartItem(product.name);
        final store = storeService.getStoreByName(widget.storeName);

        // 실제 할인된 가격 가져오기
        final discountedPrice = store != null
            ? storeService.getDiscountedPrice(store.id, product)
            : product.getDiscountedPrice(
                storeService.getDiscountRate(store!.id, product));

        // 카드 추가 액션 함수
        void addToCart() {
          if (currentStock <= 0) {
            _shakeKeys[menuId]?.currentState?.shake();
            showCustomToast(
              context: context,
              message: '현재 품절된 상품입니다',
              theme: theme,
              isSuccess: false,
            );
            return;
          }

          try {
            cartService.addOrUpdateProduct(product.name, 1, store);
          } catch (e) {
            if (e.toString().contains('로그인이 필요합니다')) {
              _showLoginDialog();
            }
          }
        }

        final cardContent = Container(
          decoration: BoxDecoration(
            color: theme.color.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: theme.color.text.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.network(
                        product.imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            height: 120,
                            color: theme.color.hintContainer,
                            child: Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes !=
                                        null
                                    ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                    : null,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          //print('메뉴 이미지 로딩 에러: $error');
                          return Container(
                            color: theme.color.background,
                            child: Center(
                              child: SizedBox(
                                width: MediaQuery.of(context).size.width * 0.2,
                                height: MediaQuery.of(context).size.width * 0.2,
                                child: Image.asset(
                                  'assets/images/ThurryLogo2.png',
                                  fit: BoxFit.contain,
                                  color: theme.color.primary.withOpacity(0.7),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: ShakeText(
                      key: _shakeKeys[menuId],
                      text: '남은수량: $currentStock개',
                      style: theme.typo.body2.copyWith(
                        color: theme.color.primary,
                        fontWeight: FontWeight.bold,
                      ),
                      backgroundColor: theme.color.surface.withOpacity(0.9),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: existingItem.count == 0
                        ? _buildAddButton(theme, addToCart)
                        : CounterButton(
                            count: existingItem.count,
                            onCountChange: (newCount) {
                              try {
                                if (newCount == null) {
                                  cartService.delete([existingItem]);
                                } else {
                                  cartService.addOrUpdateProduct(
                                      product.name, newCount, store);
                                }
                              } catch (e) {
                                if (e.toString().contains('로그인이 필요합니다')) {
                                  _showLoginDialog();
                                }
                              }
                            },
                            color: theme.color.primary,
                            isAddButtonDisabled: currentStock <= 0,
                            onAddDisabled: () {
                              _shakeKeys[menuId]?.currentState?.shake();
                            },
                          ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: theme.typo.headline3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '₩${NumberFormat('#,###').format(product.price)}',
                      style: theme.typo.body2.copyWith(
                        decoration: TextDecoration.lineThrough,
                        color: theme.color.subtext,
                      ),
                    ),
                    Text(
                      '₩${NumberFormat('#,###').format(discountedPrice)}',
                      style: theme.typo.headline3.copyWith(
                        color: theme.color.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        // 0개일 때는 전체 카드를 터치 가능하게, 1개 이상일 때는 카드만 표시
        return existingItem.count == 0
            ? InkWell(
                onTap: addToCart,
                borderRadius: BorderRadius.circular(12),
                child: cardContent,
              )
            : cardContent;
      },
    );
  }

  Widget _buildAddButton(AppTheme theme, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(25),
        child: Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: theme.color.surface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: theme.color.text.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(Icons.add, color: theme.color.primary),
        ),
      ),
    );
  }

  /// 매장 위치 지도 위젯 생성
  Widget _buildStoreLocationMap(Store store, AppTheme theme) {
    // 매장의 위도, 경도가 있는지 확인
    if (store.latitude == null || store.longitude == null) {
      return Container(
        height: 160,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.color.hint.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: theme.color.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/icons/map-primary.png',
                        width: 48,
                        height: 48,
                        color: theme.color.primary.withOpacity(0.7),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '위치 정보가 없습니다',
                        style: theme.typo.body1.copyWith(
                          color: theme.color.subtext,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _buildMapButtons(store, theme),
          ],
        ),
      );
    }

    return Container(
      height: 160,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.color.hint.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // 네이버 지도 위젯 또는 플레이스홀더
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: _buildMapWidget(store, theme),
            ),
          ),

          // 하단 버튼들
          _buildMapButtons(store, theme),
        ],
      ),
    );
  }

  /// 안전한 지도 위젯 생성
  Widget _buildMapWidget(Store store, AppTheme theme) {
    try {
      return NaverMap(
        options: NaverMapViewOptions(
          initialCameraPosition: NCameraPosition(
            target: NLatLng(store.latitude!, store.longitude!),
            zoom: 16.0,
          ),
          mapType: NMapType.basic,
          activeLayerGroups: const [NLayerGroup.building],
          rotationGesturesEnable: false,
          scrollGesturesEnable: false,
          tiltGesturesEnable: false,
          zoomGesturesEnable: false,
          locationButtonEnable: false,
          consumeSymbolTapEvents: false,
        ),
        onMapReady: (NaverMapController controller) {
          try {
            // 매장 위치에 커스텀 마커 이미지 추가
            final marker = NMarker(
              id: 'store_marker',
              position: NLatLng(store.latitude!, store.longitude!),
              caption: NOverlayCaption(
                text: store.name,
                color: const Color(0xFFFF8C00), // 진한 주황색 배경 (Dark Orange)
                textSize: 11.0,
                haloColor: Colors.white, // 흰색 텍스트 효과
              ),
              size: const NSize(40, 40), // 커스텀 마커에 맞게 크기 조정
              anchor: const NPoint(0.5, 0.9), // iOS에서 더 안전한 앵커 설정
            );

            // 안전한 마커 이미지 설정 - 여러 방법 시도
            bool iconSet = false;

            // 방법 1: 커스텀 이미지 시도 (iOS 스케일링 문제 회피)
            try {
              // iOS에서 스케일링 이슈가 있을 수 있으므로 더 작은 크기로 시도
              final overlayImage =
                  NOverlayImage.fromAssetImage('assets/images/maker.png');
              marker.setIcon(overlayImage);
              iconSet = true;
              print('🟢 [StoreHomeView] 커스텀 마커 이미지 로딩 성공');
            } catch (e) {
              print('🔴 [StoreHomeView] 커스텀 마커 이미지 로딩 실패: $e');
              // iOS 스케일링 에러의 경우 더 작은 크기로 새 마커 생성하여 재시도
              try {
                // 더 작은 크기의 새 마커를 생성하여 스케일링 문제 회피
                final smallMarker = NMarker(
                  id: 'store_marker_small',
                  position: NLatLng(store.latitude!, store.longitude!),
                  caption: NOverlayCaption(
                    text: store.name,
                    color: const Color(0xFFFF8C00),
                    textSize: 11.0,
                    haloColor: Colors.white,
                  ),
                  size: const NSize(40, 40), // 더 작은 크기
                  anchor: const NPoint(0.5, 0.9),
                );
                final overlayImage =
                    NOverlayImage.fromAssetImage('assets/images/maker.png');
                smallMarker.setIcon(overlayImage);
                controller.addOverlay(smallMarker);
                iconSet = true;
                print('🟡 [StoreHomeView] 작은 크기로 커스텀 마커 이미지 로딩 성공');
                return; // 성공했으므로 원래 마커는 추가하지 않음
              } catch (e2) {
                print('🔴 [StoreHomeView] 작은 크기로도 커스텀 마커 이미지 로딩 실패: $e2');
              }
            }

            // 방법 2: 커스텀 이미지 실패 시 기본 마커에 색상 적용
            if (!iconSet) {
              try {
                // 기본 검은색 마커에 주황색 틴트 적용 (iOS 안전)
                marker.setIconTintColor(const Color(0xFFFF8C00));
                print('🟡 [StoreHomeView] 기본 마커에 주황색 틴트 적용');
              } catch (e) {
                print('🔴 [StoreHomeView] 마커 틴트 적용 실패: $e');
                // 모든 방법 실패 시 기본 마커 그대로 사용
              }
            }
            controller.addOverlay(marker);
          } catch (e) {
            print('지도 마커 추가 실패: $e');
          }
        },
      );
    } catch (e) {
      print('네이버 지도 위젯 생성 실패: $e');
      // 지도 로딩 실패 시 플레이스홀더 표시
      return Container(
        color: theme.color.surface,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.map_outlined,
                size: 48,
                color: theme.color.subtext,
              ),
              const SizedBox(height: 8),
              Text(
                '지도를 불러올 수 없습니다',
                style: theme.typo.body1.copyWith(
                  color: theme.color.subtext,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  /// 지도 하단 버튼들 생성
  Widget _buildMapButtons(Store store, AppTheme theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.color.surface,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          // 주소 복사 버튼
          Expanded(
            child: InkWell(
              onTap: () => _copyAddress(store.address),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(
                      color: theme.color.hint.withOpacity(0.3),
                      width: 0.5,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.content_copy,
                      size: 18,
                      color: theme.color.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '주소복사',
                      style: theme.typo.body1.copyWith(
                        color: theme.color.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 지도 보기 버튼
          Expanded(
            child: InkWell(
              onTap: () => _openNaverMap(store.address),
              borderRadius: const BorderRadius.only(
                bottomRight: Radius.circular(16),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.map,
                      size: 18,
                      color: theme.color.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '지도보기',
                      style: theme.typo.body1.copyWith(
                        color: theme.color.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShakeText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final Color backgroundColor;

  const ShakeText({
    super.key,
    required this.text,
    required this.style,
    required this.backgroundColor,
  });

  @override
  State<ShakeText> createState() => _ShakeTextState();
}

class _ShakeTextState extends State<ShakeText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _animation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.2)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween:
            Tween(begin: 1.2, end: 1.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 25,
      ),
    ]).animate(_controller);
  }

  void shake() {
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _animation,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          widget.text,
          style: widget.style,
        ),
      ),
    );
  }
}
