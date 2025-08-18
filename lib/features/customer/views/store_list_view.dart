import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/features/customer/views/store_home_view.dart';
import 'package:Thurry/theme/component/counter_badge.dart';
import 'package:Thurry/theme/component/input_field.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/widgets/store_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/cart_service.dart';
import '../services/store_service.dart';
import 'package:geolocator/geolocator.dart';

class StoreListView extends StatefulWidget {
  const StoreListView({super.key});

  @override
  StoreListViewState createState() => StoreListViewState();
}

class StoreListViewState extends State<StoreListView> {
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _showSearch = false;
  final Set<String> _loadedStores = <String>{};
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _initializeStores(isInitialLoad: true);
  }

  Future<void> _initializeStores({bool isInitialLoad = false}) async {
    print(
        '🔍 [StoreListView] _initializeStores 시작 (isInitialLoad: $isInitialLoad)');

    if (isInitialLoad) {
      setState(() => _isLoading = true);
    }

    try {
      final storeService = context.read<StoreService>();
      print('🔍 [StoreListView] StoreService 가져옴');

      // 1. 기본 매장 정보 로드
      print('🔍 [StoreListView] 기본 매장 정보 로드 시작');
      await storeService.loadStores();
      print(
          '🔍 [StoreListView] 기본 매장 정보 로드 완료. 매장 수: ${storeService.stores.length}');

      if (storeService.stores.isEmpty) {
        print('🔴 [StoreListView] 로드된 매장이 없습니다!');
        return;
      }

      // 2. 재고 있는 매장 우선 로드
      print('🔍 [StoreListView] 재고 확인 시작');
      final storesWithStock = <Store>[];
      final storesWithoutStock = <Store>[];

      for (final store in storeService.stores) {
        print('🔍 [StoreListView] 매장 재고 확인: ${store.name} (ID: ${store.id})');
        if (!_loadedStores.contains(store.id)) {
          final hasStock = await storeService.checkStoreHasStock(store.id);
          print('🔍 [StoreListView] ${store.name} 재고 상태: $hasStock');
          if (hasStock) {
            storesWithStock.add(store);
          } else {
            storesWithoutStock.add(store);
          }
        }
      }

      print(
          '🔍 [StoreListView] 재고 있는 매장: ${storesWithStock.length}개, 재고 없는 매장: ${storesWithoutStock.length}개');

      // 3. 재고 있는 매장 먼저 상세 정보 로드
      print('🔍 [StoreListView] 재고 있는 매장 상세 정보 로드 시작');
      await Future.wait(
        storesWithStock.map((store) => _loadStoreDetails(store)),
      );
      print('🔍 [StoreListView] 재고 있는 매장 상세 정보 로드 완료');

      // 4. 나머지 매장은 백그라운드로 로드
      if (!_isRefreshing) {
        print('🔍 [StoreListView] 나머지 매장 백그라운드 로드 시작');
        // 새로고침 중이 아닐 때만 백그라운드 로드
        _loadRemainingStores(storesWithoutStock);
      }

      print('🟢 [StoreListView] _initializeStores 완료');
    } catch (e) {
      print('🔴 [StoreListView] 매장 정보 로드 에러: $e');
      print('🔴 [StoreListView] 에러 스택 트레이스: ${StackTrace.current}');
    } finally {
      if (mounted) {
        print('🔍 [StoreListView] 로딩 상태 해제');
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadStoreDetails(Store store) async {
    print('🔍 [StoreListView] _loadStoreDetails 시작: ${store.name}');
    if (!mounted) return;

    final storeService = context.read<StoreService>();
    if (!_loadedStores.contains(store.id)) {
      print('🔍 [StoreListView] ${store.name} 상세 정보 로드 중...');
      _loadedStores.add(store.id);
      await storeService.loadStoreDailyStock(store.id);
      print('🟢 [StoreListView] ${store.name} 일일 재고 로드 완료');

      // 이미지 프리캐싱은 별도 스트림으로 처리
      _precacheStoreImages(store).catchError((e) {
        print('🔴 [StoreListView] ${store.name} 이미지 프리캐싱 에러: $e');
      });
    } else {
      print('🔍 [StoreListView] ${store.name}은 이미 로드됨');
    }
  }

  Future<void> _loadRemainingStores(List<Store> stores) async {
    for (final store in stores) {
      if (!mounted) return;
      if (!_loadedStores.contains(store.id)) {
        await _loadStoreDetails(store);
      }
    }
  }

  Future<void> _precacheStoreImages(Store store) async {
    if (!mounted) return;

    final storeService = context.read<StoreService>();
    if (storeService.isStoreImageLoaded(store.id)) return;

    // 매장 이미지 프리로딩
    for (var imageUrl in store.imageUrls) {
      if (!mounted) return;
      try {
        await precacheImage(NetworkImage(imageUrl), context);
      } catch (e) {
        print('매장 이미지 프리로딩 실패: $imageUrl');
      }
    }

    // 메뉴 이미지 프리로딩
    for (var product in store.products) {
      if (!mounted) return;
      try {
        await precacheImage(NetworkImage(product.imageUrl), context);
      } catch (e) {
        print('메뉴 이미지 프리로딩 실패: ${product.imageUrl}');
      }
    }

    storeService.markStoreImageAsLoaded(store.id);
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleLocationPermissionRequest() async {
    try {
      // 1. 위치 서비스 확인
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await _showLocationServiceDialog();
        return;
      }

      // 2. 위치 권한 확인
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        // 권한이 거부된 상태 - 권한 요청 시도
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        // 권한 허용됨 - 매장 목록 새로고침
        await _initializeStores();
        _showSuccessSnackBar();
      } else if (permission == LocationPermission.deniedForever) {
        // 영구 거부된 경우 설정으로 이동
        await _showSettingsDialog();
      } else {
        // 여전히 거부된 경우
        _showPermissionDeniedSnackBar();
      }
    } catch (e) {
      print('위치 권한 요청 실패: $e');
      _showPermissionDeniedSnackBar();
    }
  }

  Future<void> _showLocationServiceDialog() async {
    final theme = context.read<ThemeService>().theme;

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '위치 서비스 필요',
          style: theme.typo.headline3,
        ),
        content: Text(
          '근처 매장을 찾기 위해서는 위치 서비스를 켜야 합니다.\n설정에서 위치 서비스를 활성화해주세요.',
          style: theme.typo.body1,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('취소', style: theme.typo.body2),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await Geolocator.openLocationSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.color.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            child: Text(
              '설정으로 이동',
              style: theme.typo.body1.copyWith(
                color: theme.color.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSettingsDialog() async {
    final theme = context.read<ThemeService>().theme;

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '위치 권한 설정',
          style: theme.typo.headline3,
        ),
        content: Text(
          '위치 권한이 영구적으로 거부되었습니다.\n설정에서 위치 권한을 허용해주세요.',
          style: theme.typo.body1,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('취소', style: theme.typo.body1),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await Geolocator.openAppSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.color.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            child: Text(
              '설정으로 이동',
              style: theme.typo.body1.copyWith(
                color: theme.color.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPermissionDeniedSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('위치 권한이 필요합니다'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showSuccessSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('위치 권한이 허용되었습니다'),
        duration: Duration(seconds: 2),
        backgroundColor: Colors.green,
      ),
    );
  }

  Widget _buildLocationPermissionBanner(
      AppTheme theme, StoreService storeService) {
    // 위치권한이 있으면 배너 표시하지 않음
    if (storeService.hasLocationPermission) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.color.primary.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await _handleLocationPermissionRequest();
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.color.primary.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.location_on_outlined,
                    color: theme.color.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '위치 권한을 허용해주세요',
                        style: theme.typo.subtitle2.copyWith(
                          color: theme.color.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '근처 매장을 확인하기위해 필요해요.',
                        style: theme.typo.body2.copyWith(
                          color: theme.color.subtext,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: theme.color.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '허용하기',
                    style: theme.typo.body2.copyWith(
                      color: theme.color.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoreCard(Store store, AppTheme theme) {
    final storeService = context.read<StoreService>();

    // 총 재고 수량 계산 수정
    final totalStock = storeService.getStoreTotalStock(store.id);

    // 평균 할인율 계산 수정
    final averageDiscount = storeService.getStoreMinimumDiscount(store.id);

    return Card(
      // ... existing card properties ...
      child: Column(
        children: [
          // ... existing store image and info ...
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.color.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text('남은 수량',
                        style: theme.typo.body2
                            .copyWith(color: theme.color.primary)),
                    const SizedBox(height: 4),
                    Text(
                      '$totalStock개',
                      style: theme.typo.headline2.copyWith(
                        color: theme.color.primary,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Text('최소 할인율',
                        style: theme.typo.body2
                            .copyWith(color: theme.color.primary)),
                    const SizedBox(height: 4),
                    Text(
                      '${(averageDiscount * 100).toStringAsFixed(0)}%',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final cartService = context.watch<CartService>();
    final storeService = context.watch<StoreService>();

    if (_isLoading) {
      return Scaffold(
        backgroundColor: theme.color.surface,
        body: Center(
          child: CircularProgressIndicator(
            color: theme.color.primary,
          ),
        ),
      );
    }

    // 매장을 재고 수량과 도보 시간에 따라 정렬
    print(
        '🔍 [StoreListView] build - storeService.stores 개수: ${storeService.stores.length}');
    print(
        '🔍 [StoreListView] build - storeService.stores 목록: ${storeService.stores.map((s) => s.name).toList()}');

    final sortedStores = [...storeService.stores]..sort((a, b) {
        final distanceA = a.distanceFromUser ?? double.infinity;
        final distanceB = b.distanceFromUser ?? double.infinity;

        // 1. 사용자 위치 기준 (거리 오름차순)
        final distanceComparison = distanceA.compareTo(distanceB);
        if (distanceComparison != 0) {
          return distanceComparison;
        }

        // 2. 거리가 동일한 경우, 재고 수량 많은 순 (내림차순)
        final stockA = storeService.getStoreTotalStock(a.id);
        final stockB = storeService.getStoreTotalStock(b.id);
        return stockB.compareTo(stockA);
      });

    print('🔍 [StoreListView] build - sortedStores 개수: ${sortedStores.length}');
    print(
        '🔍 [StoreListView] build - sortedStores 목록: ${sortedStores.map((s) => s.name).toList()}');

    // 검색 활성화 상태에서 검색 결과가 없으면 no result UI 표시
    if (_showSearch && sortedStores.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _showSearch
                ? AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: MediaQuery.of(context).size.width - 100,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputField(
                        focusNode: _searchFocusNode,
                        autofocus: true,
                        hint: '매장 검색',
                        onChanged: (value) {
                          storeService.searchStores(value);
                        },
                        onSubmitted: (value) {
                          storeService.searchStores(value);
                        },
                        onClear: () {
                          setState(() {
                            _showSearch = false;
                            storeService.searchStores('');
                          });
                          _searchFocusNode.unfocus();
                        },
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text('매장 목록', style: theme.typo.headline1),
                  ),
          ),
          backgroundColor: theme.color.surface,
          actions: [
            IconButton(
              icon: _showSearch
                  ? Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.color.primary.withOpacity(0.7),
                            theme.color.primary,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close,
                        size: 24,
                        color: Colors.white,
                      ),
                    )
                  : SvgPicture.asset(
                      'assets/icons/search.svg',
                      colorFilter: ColorFilter.mode(
                        theme.color.text,
                        BlendMode.srcIn,
                      ),
                      width: 28,
                      height: 28,
                    ),
              onPressed: () {
                if (_showSearch) {
                  setState(() {
                    _showSearch = false;
                    storeService.searchStores('');
                  });
                  _searchFocusNode.unfocus();
                } else {
                  setState(() {
                    _showSearch = true;
                  });
                  _searchFocusNode.requestFocus();
                }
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
                        theme.color.text,
                        BlendMode.srcIn,
                      ),
                      width: 28,
                      height: 28,
                    ),
                    onPressed: () {
                      Navigator.pushNamed(context, '/cart_view');
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: onRefresh,
          color: theme.color.primary,
          backgroundColor: theme.color.surface,
          strokeWidth: 2.5,
          displacement: 60.0,
          child: Column(
            children: [
              // 위치권한 배너
              _buildLocationPermissionBanner(theme, storeService),

              // 검색 결과 없음 메시지
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Container(
                    height: MediaQuery.of(context).size.height - 200,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/images/scon_no.png',
                            width: 150,
                            height: 150,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '검색 결과가 없습니다.',
                            style: theme.typo.subtitle1.copyWith(
                              color: theme.color.subtext,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.color.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            onPressed: () {
                              setState(() {
                                _showSearch = false;
                              });
                              storeService.searchStores('');
                              _searchFocusNode.unfocus();
                            },
                            child: Text(
                              '처음으로 돌아가기',
                              style: theme.typo.body1.copyWith(
                                color: theme.color.onPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 기존 매장 리스트 UI
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _showSearch
              ? AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: MediaQuery.of(context).size.width - 100,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputField(
                      focusNode: _searchFocusNode,
                      autofocus: true,
                      hint: '매장 검색',
                      onChanged: (value) {
                        storeService.searchStores(value);
                      },
                      onSubmitted: (value) {
                        storeService.searchStores(value);
                      },
                      onClear: () {
                        setState(() {
                          _showSearch = false;
                          storeService.searchStores('');
                        });
                        _searchFocusNode.unfocus();
                      },
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text('매장 목록', style: theme.typo.headline1),
                ),
        ),
        backgroundColor: theme.color.surface,
        actions: [
          IconButton(
            icon: _showSearch
                ? Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.color.primary.withOpacity(0.7),
                          theme.color.primary,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.color.primary,
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      Icons.close,
                      size: 24,
                      color: Colors.white,
                    ),
                  )
                : SvgPicture.asset(
                    'assets/icons/search.svg',
                    colorFilter: ColorFilter.mode(
                      theme.color.text,
                      BlendMode.srcIn,
                    ),
                    width: 28,
                    height: 28,
                  ),
            onPressed: () {
              if (_showSearch) {
                setState(() {
                  _showSearch = false;
                  storeService.searchStores('');
                });
                _searchFocusNode.unfocus();
              } else {
                setState(() {
                  _showSearch = true;
                });
                _searchFocusNode.requestFocus();
              }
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
                      theme.color.text,
                      BlendMode.srcIn,
                    ),
                    width: 28,
                    height: 28,
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, '/cart_view');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        color: theme.color.primary,
        backgroundColor: theme.color.surface,
        strokeWidth: 2.5,
        displacement: 60.0,
        child: Column(
          children: [
            // 위치권한 배너
            _buildLocationPermissionBanner(theme, storeService),

            // 매장 목록
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: sortedStores.length,
                  separatorBuilder: (context, index) => Divider(
                    color: theme.color.secondary.withOpacity(0.3),
                    height: 1,
                    thickness: 1,
                  ),
                  itemBuilder: (context, index) {
                    print(
                        '🔍 [StoreListView] ListView.itemBuilder 호출됨 - index: $index/${sortedStores.length}');
                    final store = sortedStores[index];

                    // 아직 로드되지 않은 매장의 데이터만 로드
                    if (!_loadedStores.contains(store.id)) {
                      _loadedStores.add(store.id); // 먼저 추가하여 중복 호출 방지
                      storeService.loadStoreDailyStock(store.id);
                      _precacheStoreImages(store);
                    }

                    final remainingItems = store.products.fold(
                      0,
                      (sum, product) => sum + product.stock,
                    );

                    return StoreCard(
                      theme: theme,
                      store: store,
                      remainingItems: remainingItems,
                      onTap: () async {
                        final storeService = context.read<StoreService>();
                        await storeService.loadStoreDailyStock(store.id);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StoreHomeView(
                              storeName: store.name,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> onRefresh() async {
    if (_isRefreshing) return;

    setState(() => _isRefreshing = true);
    _loadedStores.clear(); // 로드된 매장 목록 초기화

    try {
      final storeService = context.read<StoreService>();

      // 1. 기본 매장 정보 새로고침
      await storeService.loadStores();

      // 2. 재고 있는 매장 우선 로드
      final storesWithStock = <Store>[];
      final storesWithoutStock = <Store>[];

      for (final store in storeService.stores) {
        if (!mounted) break;
        final hasStock = await storeService.checkStoreHasStock(store.id);
        if (hasStock) {
          storesWithStock.add(store);
        } else {
          storesWithoutStock.add(store);
        }
      }

      // 3. 재고 있는 매장 먼저 상세 정보 로드
      await Future.wait(
        storesWithStock.map((store) => _loadStoreDetails(store)),
      );

      // 4. 나머지 매장은 백그라운드로 로드
      _loadRemainingStores(storesWithoutStock);

      // 최소 800ms의 로딩 시간 보장 (UX 향상)
      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        setState(() {}); // UI 갱신
      }
    } catch (e) {
      print('새로고침 실패: $e');
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }
}
