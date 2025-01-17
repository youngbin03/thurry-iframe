import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/services/theme_service.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tosspayments_widget_sdk_flutter/model/payment_widget_options.dart';
import '../services/cart_service.dart';
import '../models/cart_item.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import '../services/store_service.dart';
import '../models/store.dart';
import 'payment_view.dart';
import 'package:tosspayments_widget_sdk_flutter/model/payment_info.dart';
import 'package:tosspayments_widget_sdk_flutter/payment_widget.dart';

final _paymentMethodKey = GlobalKey<_PaymentMethodSelectorState>();

class CartView extends StatelessWidget {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('장바구니'),
        centerTitle: true,
        leading: IconButton(
          icon: Transform.scale(
            scaleX: -1,
            child: SvgPicture.asset(
              'assets/icons/chevron-right.svg',
              colorFilter: ColorFilter.mode(
                theme.color.subtext,
                BlendMode.srcIn,
              ),
              width: 32,
              height: 32,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<CartService>(
        builder: (context, cartService, child) {
          if (cartService.cartItemList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 64,
                    color: theme.color.subtext,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '장바구니가 비어있습니다',
                    style: theme.typo.body1.copyWith(
                      color: theme.color.subtext,
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.color.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 2,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () {
                        final newValue = !cartService.cartItemList
                            .every((item) => item.isSelected);
                        for (var item in cartService.cartItemList) {
                          cartService.update(
                            cartService.cartItemList.indexOf(item),
                            item.copyWith(isSelected: newValue),
                          );
                        }
                      },
                      child: Row(
                        children: [
                          Checkbox(
                            value: cartService.cartItemList
                                .every((item) => item.isSelected),
                            onChanged: (value) {
                              for (var item in cartService.cartItemList) {
                                cartService.update(
                                  cartService.cartItemList.indexOf(item),
                                  item.copyWith(isSelected: value ?? false),
                                );
                              }
                            },
                            activeColor: theme.color.primary,
                            side: BorderSide(
                              color: theme.color.hintContainer,
                              width: 1.5,
                            ),
                          ),
                          Text('전체선택', style: theme.typo.body1),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.color.hintContainer.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.color.onHintContainer,
                          width: 1,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: cartService.selectedCartItemList.isEmpty
                              ? null
                              : () => cartService
                                  .delete(cartService.selectedCartItemList),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Text(
                              '선택삭제',
                              style: theme.typo.body1.copyWith(
                                color: cartService.selectedCartItemList.isEmpty
                                    ? theme.color.hint
                                    : theme.color.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount:
                      _groupItemsByStore(cartService.cartItemList).length,
                  itemBuilder: (context, storeIndex) {
                    final storeEntry =
                        _groupItemsByStore(cartService.cartItemList)
                            .entries
                            .elementAt(storeIndex);
                    final store = storeEntry.key;
                    final storeItems = storeEntry.value;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (storeIndex > 0) const SizedBox(height: 24),
                        // 매장 정보 헤더
                        InkWell(
                          onTap: () {
                            final newValue =
                                !storeItems.every((item) => item.isSelected);
                            for (var item in storeItems) {
                              final index =
                                  cartService.cartItemList.indexOf(item);
                              if (index != -1) {
                                cartService.update(
                                  index,
                                  item.copyWith(isSelected: newValue),
                                );
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.color.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: theme.color.hint.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: storeItems
                                      .every((item) => item.isSelected),
                                  onChanged: (value) {
                                    for (var item in storeItems) {
                                      final index = cartService.cartItemList
                                          .indexOf(item);
                                      if (index != -1) {
                                        cartService.update(
                                          index,
                                          item.copyWith(
                                              isSelected: value ?? false),
                                        );
                                      }
                                    }
                                  },
                                  activeColor: theme.color.primary,
                                  side: BorderSide(
                                    color: theme.color.hintContainer,
                                    width: 1.5,
                                  ),
                                ),
                                Text(store.name, style: theme.typo.headline3),
                                const Spacer(),
                                Text(
                                  '${NumberFormat('#,###').format(storeItems.where((item) => item.isSelected).fold(0, (sum, item) => sum + (item.product.discountedPrice * item.count)))}원',
                                  style: theme.typo.headline3.copyWith(
                                    color: theme.color.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // 매장의 상품 목록
                        ...storeItems.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _CartItemTile(
                                item: item,
                                onCountChanged: (count) {
                                  if (count == 0) {
                                    cartService.delete([item]);
                                  } else {
                                    cartService.update(
                                      cartService.cartItemList.indexOf(item),
                                      item.copyWith(count: count),
                                    );
                                  }
                                },
                                onSelectChanged: (selected) {
                                  cartService.update(
                                    cartService.cartItemList.indexOf(item),
                                    item.copyWith(isSelected: selected),
                                  );
                                },
                              ),
                            )),
                      ],
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.color.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, -4),
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('결제 수단', style: theme.typo.headline3),
                    const SizedBox(height: 12),
                    _PaymentMethodSelector(key: _paymentMethodKey),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('총 상품금액', style: theme.typo.body1),
                        Text(
                          '₩${NumberFormat('#,###').format(cartService.totalAmount)}',
                          style: theme.typo.headline3.copyWith(
                            color: theme.color.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.color.primary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: cartService.selectedCartItemList.isEmpty
                            ? null
                            : () async {
                                try {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => PaymentView(
                                              totalAmount: cartService
                                                  .selectedTotalAmount, // 선택된 총 금액 전달
                                            )),
                                  );
                                  // final reservationService = ReservationService(
                                  //   context.read<FirebaseAuthService>(),
                                  // );

                                  // await reservationService.createReservations(
                                  //   items: cartService.selectedCartItemList,
                                  //   paymentMethod: _paymentMethodKey
                                  //           .currentState?.selectedMethod ??
                                  //       'card',
                                  // );

                                  // // 장바구니에서 선택된 항목 제거
                                  // cartService
                                  //     .delete(cartService.selectedCartItemList);

                                  // // SnackBar를 CustomToast로 교체
                                  // showCustomToast(
                                  //   context: context,
                                  //   message: '예약이 완료되었습니다.',
                                  //   theme: context.read<ThemeService>().theme,
                                  //   isSuccess: true,
                                  // );

                                  // // 예약 완료 후 이전 화면으로 이동
                                  // Navigator.pop(context);
                                } catch (e) {
                                  // 에러 메시지도 CustomToast로 교체
                                  showCustomToast(
                                    context: context,
                                    message: '예약 중 오류가 발생했습니다: $e',
                                    theme: context.read<ThemeService>().theme,
                                    isSuccess: false,
                                  );
                                }
                              },
                        child: Text(
                          '${NumberFormat('#,###').format(cartService.selectedTotalAmount)}원 결제하기',
                          style: theme.typo.headline3.copyWith(
                            color: theme.color.onPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<void> _startPayment(
    BuildContext context, CartService cartService) async {
  try {
    final PaymentWidget paymentWidget = PaymentWidget(
      clientKey: "test_gck_docs_Ovk5rk1EwkEbP0W43n07xlzm", // 실제 키
      customerKey: "customer_key_123", // 사용자 키
    );

    // 결제 방법 렌더링
    await paymentWidget.renderPaymentMethods(
      selector: 'methods', // 랜더링 대상
      amount: Amount(
          value: cartService.totalAmount,
          currency: Currency.KRW,
          country: "KR"),
    );
    final paymentResult = await paymentWidget.requestPayment(
      paymentInfo: PaymentInfo(
        orderId: "order_${DateTime.now().millisecondsSinceEpoch}",
        orderName: "장바구니 결제",
      ),
    );

    if (paymentResult.success != null) {
      // 결제 성공 처리
      print("결제 성공!");
    } else if (paymentResult.fail != null) {
      // 결제 실패 처리
      print("결제 실패: ${paymentResult.fail?.errorMessage}");
    }
  } catch (e) {
    print("결제 오류: $e");
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({
    required this.item,
    required this.onCountChanged,
    required this.onSelectChanged,
  });

  final CartItem item;
  final ValueChanged<int> onCountChanged;
  final ValueChanged<bool> onSelectChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final cartService = context.watch<CartService>();
    final currentStock = cartService.getStock(item.product.name);

    return InkWell(
      onTap: () => onSelectChanged(!item.isSelected),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedScale(
        scale: item.isSelected ? 0.99 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        child: Stack(
          children: [
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: item.isSelected
                      ? theme.color.primary
                      : theme.color.hint.withOpacity(0.3),
                  width: item.isSelected ? 2 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(
                    left: 4, right: 8, top: 12, bottom: 8),
                child: Row(
                  children: [
                    Checkbox(
                      value: item.isSelected,
                      onChanged: (value) => onSelectChanged(value ?? false),
                      activeColor: theme.color.primary,
                      side: BorderSide(
                        color: theme.color.hintContainer,
                        width: 1.5,
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        item.product.imageUrl,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 80,
                            height: 80,
                            color: theme.color.hint.withOpacity(0.1),
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              color: theme.color.hint,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            item.product.name,
                            style: theme.typo.headline3,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.product.description,
                            style: theme.typo.body2.copyWith(
                              color: theme.color.subtext,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '₩${item.product.price}',
                                    style: theme.typo.body2.copyWith(
                                      decoration: TextDecoration.lineThrough,
                                      color: theme.color.subtext,
                                    ),
                                  ),
                                  Text(
                                    '₩${item.product.discountedPrice}',
                                    style: theme.typo.headline3.copyWith(
                                      color: theme.color.primary,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  if (item.count == 1)
                                    IconButton(
                                      icon: SvgPicture.asset(
                                        'assets/icons/delete.svg',
                                        colorFilter: ColorFilter.mode(
                                          theme.color.primary,
                                          BlendMode.srcIn,
                                        ),
                                      ),
                                      onPressed: () => onCountChanged(0),
                                    )
                                  else
                                    IconButton(
                                      icon: const Icon(Icons.remove),
                                      onPressed: () {
                                        final currentStock = cartService
                                            .getStock(item.product.name);
                                        if (item.count > 1) {
                                          onCountChanged(item.count - 1);
                                        }
                                      },
                                    ),
                                  Text(
                                    '${item.count}',
                                    style: theme.typo.headline3,
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.add,
                                      color: currentStock <= 0
                                          ? theme.color.hint
                                          : null,
                                    ),
                                    onPressed: currentStock <= 0
                                        ? null
                                        : () => onCountChanged(item.count + 1),
                                  ),
                                ],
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
            if (currentStock <= 0)
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.color.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 14,
                        color: theme.color.onSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '재고 부족',
                        style: theme.typo.body2.copyWith(
                          color: theme.color.onSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethodSelector extends StatefulWidget {
  const _PaymentMethodSelector({super.key});

  @override
  State<_PaymentMethodSelector> createState() => _PaymentMethodSelectorState();
}

class _PaymentMethodSelectorState extends State<_PaymentMethodSelector> {
  String _selectedMethod = 'card';

  String get selectedMethod => _selectedMethod;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Row(
      children: [
        Expanded(
          child: _PaymentMethodButton(
            icon: Icons.credit_card,
            label: '카드결제',
            isSelected: _selectedMethod == 'card',
            onTap: () => setState(() => _selectedMethod = 'card'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PaymentMethodButton(
            icon: Icons.account_balance_wallet,
            label: '계좌이체',
            isSelected: _selectedMethod == 'bank',
            onTap: () => setState(() => _selectedMethod = 'bank'),
          ),
        ),
      ],
    );
  }
}

class _PaymentMethodButton extends StatelessWidget {
  const _PaymentMethodButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? theme.color.primary : theme.color.hint,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? theme.color.primary.withOpacity(0.1) : null,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? theme.color.primary : theme.color.hint,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.typo.body2.copyWith(
                color: isSelected ? theme.color.primary : theme.color.hint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 헬퍼 메서드 추가
Map<Store, List<CartItem>> _groupItemsByStore(List<CartItem> items) {
  final map = <Store, List<CartItem>>{};
  for (final item in items) {
    final store = item.store;
    if (!map.containsKey(store)) {
      map[store] = [];
    }
    map[store]!.add(item);
  }
  return Map.fromEntries(
      map.entries.toList()..sort((a, b) => a.key.name.compareTo(b.key.name)));
}
