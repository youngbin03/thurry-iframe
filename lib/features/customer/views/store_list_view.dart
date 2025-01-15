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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final storeService = context.read<StoreService>();
      await storeService.loadStores();
      // 스토어 로드 후 이미지 프리캐싱
      _precacheStoreImages();
    });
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
            );
          },
        ),
      ),
    );
  }
}
