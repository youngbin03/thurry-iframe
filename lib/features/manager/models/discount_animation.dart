import 'package:flutter/material.dart';
import '../views/discount_manager_view.dart';

mixin DiscountAnimation on State<DiscountManagerView>, TickerProvider {
  late AnimationController _reorderAnimationController;
  List<AnimationController> _controllers = [];
  final Map<String, double> _oldPositions = {};

  @override
  void initState() {
    super.initState();
    _reorderAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _reorderAnimationController.dispose();
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void initAnimationControllers(int itemCount) {
    // 기존 컨트롤러들 dispose
    for (var controller in _controllers) {
      controller.dispose();
    }

    // 새로운 컨트롤러 생성
    _controllers = List.generate(
      itemCount,
      (index) => AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 400 + (index * 100)),
      ),
    );

    // 순차적으로 애니메이션 시작
    for (var controller in _controllers) {
      Future.delayed(
        const Duration(milliseconds: 100),
        () => controller.forward(),
      );
    }
  }

  double? getOldPosition(String productId) {
    return _oldPositions[productId];
  }
}
