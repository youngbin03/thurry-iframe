import 'package:flutter/material.dart';

class PaymentResult {
  final bool isSuccess;
  PaymentResult({required this.isSuccess});
}

class PaymentService extends ChangeNotifier {
  Future<PaymentResult> verifyPayment({
    required String paymentKey,
    required String orderId,
    required int amount,
  }) async {
    try {
      // TODO: 서버 검증 API 호출
      return PaymentResult(isSuccess: true);
    } catch (e) {
      return PaymentResult(isSuccess: false);
    }
  }
}
