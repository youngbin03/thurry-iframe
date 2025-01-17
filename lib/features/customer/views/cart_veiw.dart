import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:Thurry/features/customer/views/customer_recipt_view.dart';
import 'package:Thurry/features/customer/views/kakaopay_webview.dart';
import 'package:Thurry/services/theme_service.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:cloud_functions/cloud_functions.dart';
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
                                  final HttpsCallable callable =
                                      FirebaseFunctions.instance
                                          .httpsCallable('kakaoPayReady');

                                  final response = await callable.call({
                                    'totalAmount':
                                        cartService.selectedTotalAmount,
                                    'orderId':
                                        'order_${DateTime.now().millisecondsSinceEpoch}',
                                    'userId': 'user123', // 실제 사용자 ID로 교체 필요
                                    'itemName': 'Thurry',
                                  });

                                  final data =
                                      response.data as Map<String, dynamic>;
                                  print('Firebase Functions Response: $data');

                                  if (data['success'] == true) {
                                    final nextRedirectUrl =
                                        data['next_redirect_url'];
                                    print('Redirect URL: $nextRedirectUrl');

                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => KakaoPayWebView(
                                            paymentUrl: nextRedirectUrl),
                                      ),
                                    );

                                    if (result == '결제 성공') {
                                      // 1. 예약 생성
                                      final reservationService =
                                          ReservationService(
                                        context.read<FirebaseAuthService>(),
                                      );

                                      await reservationService
                                          .createReservations(
                                        items: cartService.selectedCartItemList,
                                        paymentMethod: 'kakaopay',
                                      );

                                      // 2. 장바구니에서 선택된 항목 제거
                                      cartService.delete(
                                          cartService.selectedCartItemList);

                                      // 3. CustomerMainView로 이동하면서 예약 내역 탭(인덱스 1) 선택
                                      Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const CustomerMainView(
                                            initialIndex: 1,
                                          ),
                                        ),
                                        (route) => false,
                                      );

                                      // 4. 성공 토스트 메시지 표시
                                      showCustomToast(
                                        context: context,
                                        message: '결제가 완료되었습니다.',
                                        theme:
                                            context.read<ThemeService>().theme,
                                        isSuccess: true,
                                      );
                                    } else {
                                      // 결제 실패 또는 취소 시
                                      String errorMessage = '결제에 실패했습니다.';
                                      if (result == '결제 취소') {
                                        errorMessage = '결제가 취소되었습니다.';
                                      }

                                      // 웹뷰와 현재 CartView를 스택에서 제거하고 새로운 CartView로 교체
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const CartView(),
                                        ),
                                      );

                                      // 실패 토스트 메시지 표시
                                      showCustomToast(
                                        context: context,
                                        message: errorMessage,
                                        theme:
                                            context.read<ThemeService>().theme,
                                        isSuccess: false,
                                      );
                                    }
                                  } else {
                                    showCustomToast(
                                      context: context,
                                      message: '결제 준비 실패: ${data['message']}',
                                      theme: context.read<ThemeService>().theme,
                                      isSuccess: false,
                                    );
                                  }
                                } catch (e) {
                                  showCustomToast(
                                    context: context,
                                    message: '결제 중 오류가 발생했습니다: $e',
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
  String _selectedMethod = 'kakaopay';

  String get selectedMethod => _selectedMethod;

  void _handlePayment(BuildContext context, int totalAmount) async {
    try {
      final HttpsCallable callable =
          FirebaseFunctions.instance.httpsCallable('kakaoPayReady');

      final response = await callable.call({
        'totalAmount': totalAmount,
        'orderId': 'order_${DateTime.now().millisecondsSinceEpoch}',
        'userId': 'user123', // 실제 사용자 ID로 교체 필요
        'itemName': 'Thurry',
      });

      final data = response.data as Map<String, dynamic>;
      print('Firebase Functions Response: $data');

      if (data['success'] == true) {
        final nextRedirectUrl = data['next_redirect_url'];
        print('Redirect URL: $nextRedirectUrl');

        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => KakaoPayWebView(paymentUrl: nextRedirectUrl),
          ),
        );

        if (result == '결제 성공') {
          print('결제가 성공적으로 완료되었습니다.');
          // 결제 성공 후 처리 로직 추가
        } else if (result == '결제 취소') {
          print('결제가 취소되었습니다.');
        } else if (result == '결제 실패') {
          print('결제가 실패하였습니다.');
        }
      } else {
        print('결제 준비 실패: ${data['message']}');
      }
    } catch (e) {
      print('결제 준비 오류: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final cartService = context.watch<CartService>();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _PaymentMethodButton(
                imagePath: 'assets/images/kakaopay.png',
                label: '카카오페이',
                isSelected: _selectedMethod == 'kakaopay',
                onTap: () {
                  setState(() => _selectedMethod = 'kakaopay');
                  _handlePayment(context, cartService.selectedTotalAmount);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PaymentMethodButton(
                imagePath: 'assets/images/tosspay.png',
                label: '토스페이',
                isSelected: _selectedMethod == 'tosspay',
                onTap: () {
                  setState(() => _selectedMethod = 'tosspay');
                  // 토스페이 구현 예정
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PaymentMethodButton(
                imagePath: 'assets/images/naverpay.png',
                label: '네이버페이',
                isSelected: _selectedMethod == 'naverpay',
                onTap: () {
                  setState(() => _selectedMethod = 'naverpay');
                  // 네이버페이 구현 예정
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PaymentMethodButton extends StatelessWidget {
  const _PaymentMethodButton({
    this.icon,
    this.imagePath,
    required this.label,
    required this.isSelected,
    required this.onTap,
  }) : assert(icon != null || imagePath != null);

  final IconData? icon;
  final String? imagePath;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 50),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? theme.color.subtext : theme.color.hint,
            width: isSelected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                color: isSelected ? theme.color.primary : theme.color.hint,
                size: 28,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: theme.typo.body2.copyWith(
                  color: isSelected ? theme.color.primary : theme.color.hint,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ] else if (imagePath != null)
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
                child: Image.asset(
                  imagePath!,
                  height: 32,
                  fit: BoxFit.contain,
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
