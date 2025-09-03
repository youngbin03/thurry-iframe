import 'package:Thurry/features/customer/models/product.dart';
import 'package:Thurry/features/customer/services/store_service.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:provider/provider.dart';
import '../../../features/customer/views/store_home_view.dart';
import '../../../features/customer/models/store.dart';
import 'package:intl/intl.dart';

class StoreCard extends StatefulWidget {
  final AppTheme theme;
  final Store store;
  final int remainingItems;
  final VoidCallback onTap;

  const StoreCard({
    required this.theme,
    required this.store,
    required this.remainingItems,
    required this.onTap,
    super.key,
  });

  @override
  State<StoreCard> createState() => _StoreCardState();
}

class _StoreCardState extends State<StoreCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        transform: Matrix4.identity()
          ..translate(MediaQuery.of(context).size.width * 0.5, 0.0, 0.0)
          ..scale(_isPressed ? 0.98 : 1.0)
          ..translate(-MediaQuery.of(context).size.width * 0.5, 0.0, 0.0),
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: _isPressed
              ? widget.theme.color.hintContainer
              : widget.theme.color.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color:
                  widget.theme.color.hint.withOpacity(_isPressed ? 0.03 : 0.05),
              blurRadius: _isPressed ? 5 : 10,
              offset: Offset(0, _isPressed ? 2 : 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.store.name,
                                style: widget.theme.typo.headline2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            // 알림 아이콘 추가
                            Consumer<StoreService>(
                              builder: (context, storeService, child) {
                                final isNotificationEnabled =
                                    storeService.isStoreNotificationEnabled(
                                        widget.store.id);

                                if (!isNotificationEnabled) {
                                  return const SizedBox.shrink();
                                }

                                return Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: widget.theme.color.primary,
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: widget.theme.color.primary
                                            .withOpacity(0.3),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.notifications,
                                    size: 16,
                                    color: widget.theme.color.onPrimary,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: widget.theme.color.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '마감 ${widget.store.closingTime}',
                          style: widget.theme.typo.body2.copyWith(
                            color: widget.theme.color.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.store.address,
                          style: widget.theme.typo.body2.copyWith(
                            color: widget.theme.color.subtext,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.16,
              child: Consumer<StoreService>(
                builder: (context, storeService, child) {
                  // 모든 상품 표시하되 수량순으로 정렬
                  List<Product> availableProducts =
                      List<Product>.from(widget.store.products);

                  // 수량순으로 정렬 (내림차순)
                  availableProducts.sort((a, b) {
                    final stockA = storeService.getDailyStock(a.name);
                    final stockB = storeService.getDailyStock(b.name);
                    return stockB.compareTo(stockA);
                  });

                  if (availableProducts.isEmpty) {
                    return _buildEmptyProductsView();
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = MediaQuery.of(context).size.width * 0.4;
                      final aspectRatio = 13 / 12;

                      return ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: availableProducts.length,
                        padding: const EdgeInsets.only(left: 20),
                        itemBuilder: (context, index) {
                          final product = availableProducts[index];

                          // StoreService에서 직접 할인 정보 가져오기
                          final discountRate = storeService.getDiscountRate(
                              widget.store.id, product);
                          final quantity =
                              storeService.getDailyStock(product.name);

                          return Padding(
                            padding: EdgeInsets.only(
                              right: index == availableProducts.length - 1
                                  ? 20
                                  : 8,
                            ),
                            child: AspectRatio(
                              aspectRatio: aspectRatio,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: widget.theme.color.background,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: CachedNetworkImage(
                                        imageUrl: product.imageUrl,
                                        fit: BoxFit.cover,
                                        placeholder: (context, url) =>
                                            Container(
                                          color:
                                              widget.theme.color.hintContainer,
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              color: widget.theme.color.primary,
                                            ),
                                          ),
                                        ),
                                        errorWidget: (context, url, error) {
                                          return Container(
                                            color:
                                                widget.theme.color.background,
                                            child: Center(
                                              child: SizedBox(
                                                width: MediaQuery.of(context)
                                                        .size
                                                        .width *
                                                    0.2,
                                                height: MediaQuery.of(context)
                                                        .size
                                                        .width *
                                                    0.2,
                                                child: Image.asset(
                                                  'assets/images/ThurryLogo2.png',
                                                  fit: BoxFit.contain,
                                                  color: widget
                                                      .theme.color.primary
                                                      .withOpacity(0.7),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    Container(
                                      height: 150,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Colors.black.withOpacity(0.7),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 12,
                                      right: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: widget.theme.color.primary
                                              .withOpacity(0.7),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          quantity > 0
                                              ? '${(discountRate * 100).toInt()}%'
                                              : '마감됨',
                                          style:
                                              widget.theme.typo.body1.copyWith(
                                            color: widget.theme.color.onPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: quantity > 0 ? null : 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: 12,
                                      right: 12,
                                      bottom: 12,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            product.name,
                                            style: widget.theme.typo.body1
                                                .copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Row(
                                              children: [
                                                Text(
                                                  '₩${NumberFormat('#,###').format(product.price)}',
                                                  style: widget.theme.typo.body2
                                                      .copyWith(
                                                    decoration: TextDecoration
                                                        .lineThrough,
                                                    color: Colors.white70,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  '₩${NumberFormat('#,###').format(quantity > 0 ? storeService.getDiscountedPrice(widget.store.id, product) : product.price)}',
                                                  style: widget
                                                      .theme.typo.headline3
                                                      .copyWith(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: widget.theme.color.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: widget.theme.color.primary.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Consumer<StoreService>(
                      builder: (context, storeService, child) {
                        final totalStock =
                            storeService.getStoreTotalStock(widget.store.id);

                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 16,
                              color: widget.theme.color.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '남은 수량',
                              style: widget.theme.typo.body2.copyWith(
                                color: widget.theme.color.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$totalStock개',
                              style: widget.theme.typo.headline5.copyWith(
                                color: widget.theme.color.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      color: widget.theme.color.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        '주문하기',
                        style: widget.theme.typo.body1.copyWith(
                          color: widget.theme.color.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyProductsView() {
    return Container(
      width: double.infinity,
      height: MediaQuery.of(context).size.height * 0.16,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: widget.theme.color.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.theme.color.primary.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/ThurryLogo2.png',
            height: 60,
            color: widget.theme.color.primary.withOpacity(0.5),
          ),
          const SizedBox(height: 8),
          Text(
            '오늘의 할인 상품이 모두 소진되었어요 🥰',
            style: widget.theme.typo.subtitle2.copyWith(
              color: widget.theme.color.primary,
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
