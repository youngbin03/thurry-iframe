import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/features/customer/services/store_service.dart';
import 'package:Thurry/services/theme_service.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:Thurry/widgets/payment_progress_dialog.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'customer_main_view.dart';
import '../services/cart_service.dart';
import '../models/cart_item.dart';
import '../models/store.dart';
import 'toss_payments_screen.dart';
import '../../../core/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../auth/views/login_view.dart';

class CartView extends StatefulWidget {
  const CartView({super.key});

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkLoginAndInitialize();
  }

  // 로그인 상태 확인 후 초기화
  Future<void> _checkLoginAndInitialize() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // 비로그인 사용자인 경우 로그인 다이얼로그 표시
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showLoginDialog();
      });
      return;
    }

    // 로그인된 사용자인 경우 기존 로직 실행
    _checkStockOnEntry();
  }

  // 로그인 다이얼로그 표시
  void _showLoginDialog() {
    final theme = context.read<ThemeService>().theme;

    showDialog(
      context: context,
      barrierDismissible: false,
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
                '장바구니를 이용하려면\n로그인이 필요합니다',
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
                        onPressed: () {
                          Navigator.pop(context); // 다이얼로그 닫기
                          Navigator.pop(context); // 장바구니 화면 닫기
                        },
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
                              style: theme.typo.body1.copyWith(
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

  Future<void> _checkStockOnEntry() async {
    final cartService = context.read<CartService>();
    final storeService = context.read<StoreService>();

    // 로딩 표시를 위한 상태 업데이트 추가
    setState(() => _isLoading = true);

    try {
      // 재고 정보 새로고침
      await cartService.refreshStockInfo();

      // 장바구니 아이템 재고 확인 및 자동 조정
      final adjustedItems = cartService.adjustCartItemsToStock();

      if (adjustedItems.isNotEmpty && mounted) {
        _StockChangeDialog.show(
          context: context,
          adjustedItems: adjustedItems,
          storeService: storeService,
        );
      }
    } catch (e) {
      // 오류 처리
      print('재고 확인 오류: $e');
      if (mounted) {
        showCustomToast(
          context: context,
          message: '재고 정보를 불러오는 중 오류가 발생했습니다.',
          theme: Theme.of(context).extension<AppTheme>()!,
          isSuccess: false,
        );
      }
    } finally {
      // 로딩 상태 종료
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showInsufficientStockDialog(
      BuildContext context, Map<String, int> insufficientItems) {
    final theme = context.read<ThemeService>().theme;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('재고 부족 알림'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('다음 상품의 재고가 부족합니다:'),
            const SizedBox(height: 8),
            ...insufficientItems.entries.map(
              (entry) => Text('• ${entry.key}: ${entry.value}개 부족'),
            ),
            const SizedBox(height: 16),
            Text('장바구니를 수정해주세요.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('확인'),
          ),
        ],
      ),
    );
  }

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
                  Image.asset(
                    'assets/images/bread_cart.png',
                    width: 150,
                    height: 150,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '장바구니가 비어있습니다',
                    style: theme.typo.body1.copyWith(
                      color: theme.color.subtext,
                    ),
                  ),
                  const SizedBox(height: 16),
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
                                // 예약 전 재고 정보 새로고침
                                await cartService.refreshStockInfo();

                                // 장바구니 아이템 재고 확인 및 자동 조정
                                final adjustedItems =
                                    cartService.adjustCartItemsToStock();

                                if (adjustedItems.isNotEmpty) {
                                  _StockChangeDialog.show(
                                    context: context,
                                    adjustedItems: adjustedItems,
                                    storeService: context.read<StoreService>(),
                                    additionalMessage:
                                        '수정된 수량으로 다시 예약을 시도해주세요.',
                                  );
                                  return;
                                }

                                try {
                                  // ✅ Toss Payments 결제 화면으로 이동
                                  final orderId = const Uuid().v4();
                                  final paymentResult = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => TossPaymentsScreen(
                                        amount: cartService.selectedTotalAmount,
                                        orderId: orderId,
                                        orderName:
                                            "장바구니 결제", // 모카번 외 2개 이런식으로 수정 필요함.
                                        storeId: cartService
                                            .selectedCartItemList
                                            .first
                                            .store
                                            .id, // 현재 장바구니가 있는 매장의 storeId 입력 필요함.
                                        userId: context
                                                .read<FirebaseAuthService>()
                                                .getCurrentUserUid() ??
                                            "고객", // 고객 userId 입력 필요함.
                                      ),
                                    ),
                                  );

                                  if (paymentResult is Map<String, String> &&
                                      paymentResult.containsKey('paymentKey') &&
                                      paymentResult.containsKey('orderId') &&
                                      paymentResult.containsKey('amount')) {
                                    // 1단계: 결제 확인 중 다이얼로그 표시
                                    showDialog(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (context) =>
                                          PaymentProgressDialog(
                                        state: PaymentState.verifying,
                                        message: "안전하게 결제를 확인하고 있어요",
                                      ),
                                    );

                                    try {
                                      // ✅ 결제 성공 -> 예약 생성
                                      final success =
                                          await cartService.processPayment(
                                        context.read<ReservationService>(),
                                        paymentResult['paymentKey']!,
                                        paymentResult['orderId']!,
                                        int.parse(paymentResult['amount']!),
                                      );

                                      // 확인 중 다이얼로그 닫기
                                      Navigator.of(context).pop();

                                      if (success) {
                                        // 2단계: 결제 성공 다이얼로그 표시
                                        await showDialog(
                                          context: context,
                                          barrierDismissible: false,
                                          builder: (context) =>
                                              PaymentProgressDialog(
                                            state: PaymentState.success,
                                            message: "예약이 성공적으로 완료되었어요!",
                                            onClose: () {
                                              Navigator.pushAndRemoveUntil(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      CustomerMainView(
                                                          initialIndex: 1),
                                                ),
                                                (route) => false,
                                              );
                                            },
                                          ),
                                        );
                                      } else {
                                        // 결제 검증 실패
                                        await showDialog(
                                          context: context,
                                          barrierDismissible: false,
                                          builder: (context) =>
                                              PaymentProgressDialog(
                                            state: PaymentState.failed,
                                            message: "결제가 취소되었어요. 다시 시도해주세요.",
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      // 확인 중 다이얼로그가 열려있다면 닫기
                                      if (Navigator.canPop(context)) {
                                        Navigator.of(context).pop();
                                      }

                                      // 3단계: 결제 실패 다이얼로그 표시
                                      await showDialog(
                                        context: context,
                                        barrierDismissible: false,
                                        builder: (context) =>
                                            PaymentProgressDialog(
                                          state: PaymentState.failed,
                                          message: "결제 처리 중 문제가 발생했어요",
                                        ),
                                      );

                                      print(e);
                                    }
                                  } else {
                                    // ❌ 결제 실패 또는 취소됨
                                    showCustomToast(
                                      context: context,
                                      message: "결제가 취소되었습니다.",
                                      theme: theme,
                                      isSuccess: false,
                                    );
                                  }
                                } catch (e) {
                                  print(e);
                                  showCustomToast(
                                    context: context,
                                    message: "예약 생성에 실패했습니다. 다시 시도해주세요.",
                                    theme: theme,
                                    isSuccess: false,
                                  );
                                }
                              },
                        child: Text(
                          '결제하기',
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
                    left: 4, right: 4, top: 12, bottom: 12),
                child: Row(
                  children: [
                    Checkbox(
                      visualDensity: VisualDensity.compact,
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
                      child: CachedNetworkImage(
                        imageUrl: item.product.imageUrl,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 80,
                          height: 80,
                          color: theme.color.hintContainer,
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.color.primary,
                              ),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) {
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
                        mainAxisSize: MainAxisSize.min,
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

class _StockChangeDialog extends StatelessWidget {
  final List<CartItem> adjustedItems;
  final StoreService storeService;
  final String? additionalMessage;

  const _StockChangeDialog({
    required this.adjustedItems,
    required this.storeService,
    this.additionalMessage,
  });

  static void show({
    required BuildContext context,
    required List<CartItem> adjustedItems,
    required StoreService storeService,
    String? additionalMessage,
  }) {
    final theme = context.read<ThemeService>().theme;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: theme.color.primary,
              size: 28,
            ),
            const SizedBox(width: 12),
            Text(
              '장바구니 변경 알림',
              style: theme.typo.headline3.copyWith(
                color: theme.color.text,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '재고 변동으로 인해 다음 상품의 수량이\n자동으로 조정되었습니다.',
              style: theme.typo.body1.copyWith(
                color: theme.color.subtext,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: theme.color.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.color.hint.withOpacity(0.3),
                ),
              ),
              child: Column(
                children: [
                  ...adjustedItems.map((item) {
                    final newStock =
                        storeService.getDailyStock(item.product.name);
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: theme.color.hint.withOpacity(0.3),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.product.name,
                                  style: theme.typo.subtitle1.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            theme.color.hint.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${item.count}개',
                                        style: theme.typo.body2.copyWith(
                                          color: theme.color.subtext,
                                          decoration:
                                              TextDecoration.lineThrough,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.arrow_forward,
                                      size: 16,
                                      color: theme.color.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.color.primary
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '$newStock개',
                                        style: theme.typo.body2.copyWith(
                                          color: theme.color.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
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
                  }),
                ],
              ),
            ),
            if (additionalMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.color.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.color.primary.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: theme.color.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        additionalMessage,
                        style: theme.typo.body2.copyWith(
                          color: theme.color.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              '확인',
              style: theme.typo.subtitle1.copyWith(
                color: theme.color.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        actionsPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink(); // 이 위젯은 직접 사용되지 않습니다.
  }
}
