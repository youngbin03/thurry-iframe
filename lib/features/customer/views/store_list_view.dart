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

class StoreListView extends StatefulWidget {
  const StoreListView({Key? key}) : super(key: key);

  @override
  State<StoreListView> createState() => _StoreListViewState();
}

class _StoreListViewState extends State<StoreListView> {
  bool _showSearch = false;
  bool _isLoading = true;
  final _searchFocusNode = FocusNode();
  final Set<String> _loadedStores = {};

  @override
  void initState() {
    super.initState();
    _initializeAllStores();
  }

  Future<void> _initializeAllStores() async {
    try {
      //print('DEBUG: 매장 정보 로드 시작');
      final storeService = context.read<StoreService>();

      setState(() => _isLoading = true);

      // 1. 기본 매장 정보 로드
      //print('DEBUG: 기본 매장 정보 로드 중');
      await storeService.loadStores();
      //print('DEBUG: 전체 매장 수: ${storeService.stores.length}');

      // 2. 각 매장의 재고 정보만 먼저 확인
      final storesWithStock = <Store>[];
      final storesWithoutStock = <Store>[];

      for (final store in storeService.stores) {
        final stockInfo = await storeService.checkStoreHasStock(store.id);
        if (stockInfo) {
          storesWithStock.add(store);
        } else {
          storesWithoutStock.add(store);
        }
      }

      //print('DEBUG: 재고 있는 매장 수: ${storesWithStock.length}');

      // 3. 재고 있는 매장 먼저 상세 정보 로드
      await Future.wait(
          storesWithStock.map((store) => _loadStoreDetails(store)));

      // 4. 나머지 매장 백그라운드로 로드
      Future.wait(storesWithoutStock.map((store) => _loadStoreDetails(store)));

      //print('DEBUG: 매장 정보 로드 완료');
    } catch (e) {
      //print('DEBUG: 매장 정보 로드 에러: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadStoreDetails(Store store) async {
    if (!_loadedStores.contains(store.id)) {
      //print('DEBUG: 매장 상세 정보 로드 중: ${store.name}');
      final storeService = context.read<StoreService>();
      _loadedStores.add(store.id);
      await storeService.loadStoreDailyStock(store.id);
      // 이미지는 백그라운드에서 로드
      _precacheStoreImages(store).catchError((e) {
        print('이미지 프리캐싱 에러: $e');
      });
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
                      '${totalStock}개',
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

    // 매장을 재고 수량과 도보 시간에 따라 정렬
    final sortedStores = [...storeService.stores]..sort((a, b) {
        final stockA = storeService.getStoreTotalStock(a.id);
        final stockB = storeService.getStoreTotalStock(b.id);

        // 재고가 0인 매장은 맨 아래로
        if (stockA == 0 && stockB > 0) return 1;
        if (stockA > 0 && stockB == 0) return -1;
        if (stockA == 0 && stockB == 0) {
          // 둘 다 재고가 0이면 도보 시간으로 정렬
          return a.walkingTime.compareTo(b.walkingTime);
        }

        // 재고가 있는 매장들은 도보 시간으로 정렬
        return b.walkingTime.compareTo(a.walkingTime);
      });

    return Scaffold(
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _showSearch
              ? AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width:
                      _showSearch ? MediaQuery.of(context).size.width - 100 : 0,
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
            icon: SvgPicture.asset(
              'assets/icons/search.svg',
              colorFilter: ColorFilter.mode(
                theme.color.text,
                BlendMode.srcIn,
              ),
              width: 28,
              height: 28,
            ),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (_showSearch) {
                  _searchFocusNode.requestFocus();
                }
              });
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
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: ListView.separated(
          itemCount: sortedStores.length,
          separatorBuilder: (context, index) => Divider(
            color: theme.color.secondary.withOpacity(0.3),
            height: 1,
            thickness: 1,
          ),
          itemBuilder: (context, index) {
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
    );
  }
}
