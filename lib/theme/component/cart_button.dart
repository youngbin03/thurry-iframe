import 'package:Thurry/features/customer/services/cart_service.dart';
import 'package:Thurry/theme/component/counter_badge.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) {
    int count = context.watch<CartService>().cartItemList.length;
    return CounterBadge(
      label: "$count",
      isShow: count > 0,
      child: IconButton(
        icon: SvgPicture.asset(
          'assets/icons/basket.svg',
          width: 24,
          height: 24,
          colorFilter: ColorFilter.mode(
            Theme.of(context).iconTheme.color ?? Colors.black,
            BlendMode.srcIn,
          ),
        ),
        onPressed: () {
          Navigator.pushNamed(context, '/cart_view');
        },
      ),
    );
  }
}
