import 'package:Thurry/features/customer/services/payment_service.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/features/customer/services/store_service.dart';
import 'package:Thurry/services/theme_service.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../services/cart_service.dart';
import '../models/cart_item.dart';
import '../models/store.dart';
import 'toss_payments_screen.dart';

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
                                horizontal: 12, vertical: 6),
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
                                  '${NumberFormat('#,###').format(cartService.selectedTotalAmount)}원',
                                  style: theme.typo.headline3.copyWith(
                                    color: theme.color.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...storeItems.map(
                          (item) => Padding(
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
                          ),
                        ),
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
                                final orderId = const Uuid().v4();
                                final reservationService =
                                    Provider.of<ReservationService>(context,
                                        listen: false);

<<<<<<< HEAD
                                final paymentResult = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TossPaymentsScreen(
                                      amount: cartService.selectedTotalAmount,
                                      orderId: orderId,
                                      orderName: "장바구니 결제",
                                    ),
                                  ),
                                );

                                if (paymentResult == true) {
=======
                                // ✅ async 함수에서 await 사용 가능
                                // final paymentResult = await Navigator.push(
                                //   context,
                                //   MaterialPageRoute(
                                //     builder: (context) => TossPaymentsScreen(
                                //       amount: cartService.selectedTotalAmount,
                                //       orderId: orderId,
                                //       orderName: "장바구니 결제",
                                //     ),
                                //   ),
                                // );

                                if (true) {
                                  // ✅ 결제 성공 후 예약 생성
>>>>>>> develop-simple
                                  try {
                                    await reservationService.createReservations(
                                      items: cartService.selectedCartItemList,
                                      paymentMethod: "토스페이먼츠",
                                    );

                                    cartService.clear();

                                    showCustomToast(
                                      context: context,
                                      message: "예약이 완료되었습니다!",
                                      theme: theme,
                                      isSuccess: true,
                                    );
<<<<<<< HEAD

                                    Navigator.popUntil(
                                        context, (route) => route.isFirst);
=======
                                    // ✅ 예약 화면으로 이동
                                    Navigator.pop(context);
                                    Navigator.pop(context);

>>>>>>> develop-simple
                                    Navigator.pushNamed(
                                        context, '/reservation');
                                  } catch (e) {
                                    showCustomToast(
                                      context: context,
                                      message: "예약 생성에 실패했습니다. 다시 시도해주세요.",
                                      theme: theme,
                                      isSuccess: false,
                                    );
                                  }
                                } else {
                                  showCustomToast(
                                    context: context,
                                    message: "결제가 취소되었습니다.",
                                    theme: theme,
                                    isSuccess: false,
                                  );
                                }
                              },
                        child: Text(
                          '예약하기',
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

Map<Store, List<CartItem>> _groupItemsByStore(List<CartItem> items) {
  final map = <Store, List<CartItem>>{};
  for (final item in items) {
    final store = item.store;
    if (!map.containsKey(store)) {
      map[store] = [];
    }
    map[store]!.add(item);
  }
  return map;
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
                                    '₩${item.product.getDiscountedPrice(context.read<StoreService>().getDiscountRate(item.store.id, item.product))}',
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
