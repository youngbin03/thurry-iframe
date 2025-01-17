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
  final FocusNode _searchFocusNode = FocusNode();
  final Set<String> _loadedStores = {};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final storeService = context.read<StoreService>();
    await storeService.loadStores();

    // 각 매장의 재고 정보 로드
    for (var store in storeService.stores) {
      print('매장 재고 로드 시작: ${store.name}');
      await storeService.loadStoreDailyStock(store.id);
    }
  }

  // 이미지 프리캐싱 메서드 추가
  void _precacheStoreImages() {
    final stores = context.read<StoreService>().stores;
    for (var store in stores) {
      for (var imageUrl in store.imageUrls) {
        precacheImage(NetworkImage(imageUrl), context);
      }
    }
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  Widget _buildStoreCard(Store store, AppTheme theme) {
    final storeService = context.read<StoreService>();
    final availableProducts = storeService.getAvailableProducts(store);

    // 총 재고 수량 계산
    final totalStock = availableProducts.fold(0, (sum, product) {
      final dailyStock = storeService.getDailyStock(product.name);
      return sum + dailyStock;
    });

    // 평균 할인율 계산 (재고가 있는 상품만)
    double averageDiscount = 0;
    if (availableProducts.isNotEmpty) {
      averageDiscount = availableProducts.fold(0.0, (sum, product) {
            final dailyStock = storeService.getDailyStock(product.name);
            if (dailyStock > 0) {
              return sum + product.discountRate;
            }
            return sum;
          }) /
          availableProducts.length;
    }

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
                    Text('평균 할인율',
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
        child: ListView.builder(
          itemCount: storeService.stores.length,
          itemBuilder: (context, index) {
            final store = storeService.stores[index];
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
