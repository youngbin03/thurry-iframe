import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import '../../customer/models/product.dart';

class DiscountMenuItem extends StatelessWidget {
  final Product product;
  final Map<String, int> dailyStocks;
  final Map<String, double> dailyDiscountRates;
  final Function(String, int) onStockUpdate;
  final Function(String, double) onDiscountUpdate;
  final List<double> discountOptions;
  final double buttonWidth;

  const DiscountMenuItem({
    Key? key,
    required this.product,
    required this.dailyStocks,
    required this.dailyDiscountRates,
    required this.onStockUpdate,
    required this.onDiscountUpdate,
    required this.discountOptions,
    required this.buttonWidth,
  }) : super(key: key);

  Widget _buildStockButton({
    required IconData icon,
    required VoidCallback onPressed,
    required AppTheme theme,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 40,
          height: 44,
          decoration: BoxDecoration(
            border: Border.all(
              color: theme.color.secondary.withOpacity(0.2),
              width: 0.5,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: theme.color.primary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.color.secondary.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 메뉴 이미지
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    product.imageUrl,
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: theme.color.surface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.fastfood,
                        color: theme.color.hint,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // 메뉴 정보 및 설정
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ... (기존 _buildMenuItem의 나머지 내용)
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
