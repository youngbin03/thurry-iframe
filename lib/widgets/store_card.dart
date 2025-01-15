import 'package:Thurry/features/customer/models/product.dart';
import 'package:Thurry/features/customer/services/store_service.dart';
import 'package:flutter/material.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:provider/provider.dart';
import '../../../features/customer/views/store_home_view.dart';
import '../../../features/customer/models/store.dart';
import 'package:intl/intl.dart';

class StoreCard extends StatefulWidget {
  final AppTheme theme;
  final Store store;
  final int remainingItems;

  const StoreCard({
    required this.theme,
    required this.store,
    required this.remainingItems,
    Key? key,
  }) : super(key: key);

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
      onTap: () {
        final storeService = context.read<StoreService>();
        storeService.setCurrentStore(widget.store);

        Navigator.pushNamed(
          context,
          '/store_detail_view',
          arguments: widget.store,
        );
      },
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
                  widget.theme.color.text.withOpacity(_isPressed ? 0.03 : 0.05),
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
                      Text(
                        widget.store.name,
                        style: widget.theme.typo.headline2,
                      ),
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
                      Icon(
                        Icons.schedule_outlined,
                        size: 14,
                        color: widget.theme.color.subtext,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.store.walkingTime,
                        style: widget.theme.typo.body1.copyWith(
                          color: widget.theme.color.subtext,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '•',
                        style: widget.theme.typo.body2.copyWith(
                          color: widget.theme.color.subtext,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.store.address,
                        style: widget.theme.typo.body2.copyWith(
                          color: widget.theme.color.subtext,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: widget.store.products.length,
                padding: const EdgeInsets.only(left: 20),
                itemBuilder: (context, index) {
                  final product = widget.store.products[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == widget.store.products.length - 1 ? 20 : 8,
                    ),
                    child: _buildProductCard(product),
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
                    child: Row(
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
                          '${widget.store.totalRemainingStock}개',
                          style: widget.theme.typo.headline5.copyWith(
                            color: widget.theme.color.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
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

  Widget _buildProductCard(Product product) {
    return Container(
      width: 160,
      decoration: BoxDecoration(
        color: widget.theme.color.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Container(
            height: 150,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                product.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  print('이미지 로딩 에러: $error');
                  return Container(
                    color: widget.theme.color.hintContainer,
                    child: Center(
                      child: Icon(
                        Icons.image_not_supported,
                        color: widget.theme.color.subtext,
                      ),
                    ),
                  );
                },
              ),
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
                color: widget.theme.color.primary.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${(product.discountRate * 100).toInt()}%',
                style: widget.theme.typo.body1.copyWith(
                  color: widget.theme.color.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: widget.theme.typo.body1.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            Text(
                              '₩${NumberFormat('#,###').format(product.price)}',
                              style: widget.theme.typo.body2.copyWith(
                                decoration: TextDecoration.lineThrough,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₩${NumberFormat('#,###').format(product.discountedPrice)}',
                              style: widget.theme.typo.headline3.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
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
  }
}
