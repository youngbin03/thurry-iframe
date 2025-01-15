import 'package:Thurry/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import '../../customer/models/store.dart';
import '../../customer/models/product.dart';

class DiscountManagerView extends StatefulWidget {
  const DiscountManagerView({Key? key}) : super(key: key);

  @override
  State<DiscountManagerView> createState() => _DiscountManagerViewState();
}

class _DiscountManagerViewState extends State<DiscountManagerView> {
  String? _storeId;
  bool _isLoading = false;
  Store? _store;
  List<Product> products = [];

  @override
  void initState() {
    super.initState();
    _loadStoreData();
  }

  Future<void> _loadStoreData() async {
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // 1. users/{uid}/storeId에서 매장 ID를 직접 가져옵니다
        final userSnapshot = await FirebaseDatabase.instance
            .ref('users/${user.uid}/storeId')
            .get();

        if (userSnapshot.exists) {
          _storeId = userSnapshot.value as String;

          // 2. 매장 정보를 가져옵니다
          final storeSnapshot =
              await FirebaseDatabase.instance.ref('stores/$_storeId').get();

          if (storeSnapshot.exists) {
            final storeData = storeSnapshot.value as Map<dynamic, dynamic>;

            // 3. 매장의 메뉴 정보를 가져옵니다
            final menuSnapshot = await FirebaseDatabase.instance
                .ref('stores/$_storeId/menus')
                .get();

            List<Product> menuList = [];
            if (menuSnapshot.exists) {
              final menuData = menuSnapshot.value as Map<dynamic, dynamic>;
              // 각 메뉴 데이터를 Product 객체로 변환
              menuData.forEach((key, value) {
                menuList.add(Product.fromJson({
                  'id': key,
                  ...Map<String, dynamic>.from(value as Map),
                }));
              });
            }

            setState(() {
              _store = Store.fromJson(storeData);
              products = menuList;
            });
          }
        } else {
          showCustomToast(
            context: context,
            message: '매장 정보를 찾을 수 없습니다.',
            theme: context.read<ThemeService>().theme,
            isSuccess: false,
          );
        }
      } else {
        showCustomToast(
          context: context,
          message: '로그인이 필요합니다.',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
    } catch (e) {
      print('매장 데이터 로딩 실패: $e');
      showCustomToast(
        context: context,
        message: '메뉴 정보를 불러오는데 실패했습니다: $e',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      appBar: AppBar(
        title: Text('할인 메뉴 관리', style: theme.typo.headline2),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : products.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.restaurant_menu,
                          size: 64, color: theme.color.hint),
                      const SizedBox(height: 16),
                      Text(
                        '등록된 메뉴가 없습니다',
                        style: theme.typo.body1.copyWith(
                          color: theme.color.hint,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: products.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: theme.color.hint.withOpacity(0.3),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            // 메뉴 이미지
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                product.imageUrl,
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                  width: 80,
                                  height: 80,
                                  color: theme.color.surface,
                                  child: Icon(Icons.fastfood,
                                      color: theme.color.hint),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // 메뉴 정보
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(product.name,
                                      style: theme.typo.headline3),
                                  const SizedBox(height: 4),
                                  Text(
                                    '₩${NumberFormat('#,###').format(product.price)}',
                                    style: theme.typo.body1.copyWith(
                                      decoration: TextDecoration.lineThrough,
                                      color: theme.color.subtext,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '₩${NumberFormat('#,###').format(product.discountedPrice)}',
                                    style: theme.typo.headline3.copyWith(
                                      color: theme.color.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // 할인율
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: theme.color.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${(product.discountRate * 100).toStringAsFixed(0)}%',
                                style: theme.typo.headline3.copyWith(
                                  color: theme.color.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
