import 'package:flutter/material.dart';
import 'package:tosspayments_widget_sdk_flutter/model/payment_info.dart';
import 'package:tosspayments_widget_sdk_flutter/payment_widget.dart';
import 'package:tosspayments_widget_sdk_flutter/model/payment_widget_options.dart';
import 'package:tosspayments_widget_sdk_flutter/widgets/payment_method.dart';

class PaymentView extends StatefulWidget {
  final int totalAmount;

  const PaymentView({super.key, required this.totalAmount});

  @override
  _PaymentViewState createState() => _PaymentViewState();
}

class _PaymentViewState extends State<PaymentView> {
  late PaymentWidget _paymentWidget;

  @override
  void initState() {
    super.initState();

    _paymentWidget = PaymentWidget(
      clientKey: "test_gck_docs_Ovk5rk1EwkEbP0W43n07xlzm", // 실제 키로 교체
      customerKey: "customer_key_123", // 사용자 식별 키
    );

    // PaymentMethodWidget 렌더링
    _initializePaymentMethods();
  }

  Future<void> _initializePaymentMethods() async {
    try {
      await _paymentWidget.renderPaymentMethods(
        selector: 'methods',
        amount: Amount(
          value: widget.totalAmount,
          currency: Currency.KRW,
          country: "KR",
        ),
      );
      debugPrint("renderPaymentMethods 성공: ");
    } catch (e) {
      debugPrint("결제 방법 렌더링 실패: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('결제 페이지')),
      body: Column(
        children: [
          // 결제 수단 위젯
          Expanded(
            child: PaymentMethodWidget(
              paymentWidget: _paymentWidget,
              selector: 'methods', // renderPaymentMethods와 동일한 selector
            ),
          ),
          // 결제 버튼
          ElevatedButton(
            onPressed: () async {
              try {
                final paymentResult = await _paymentWidget.requestPayment(
                  paymentInfo: PaymentInfo(
                    orderId: "order_${DateTime.now().millisecondsSinceEpoch}",
                    orderName: "장바구니 결제",
                  ),
                );

                if (paymentResult.success != null) {
                  debugPrint("결제 성공: ${paymentResult.success}");
                } else if (paymentResult.fail != null) {
                  debugPrint("결제 실패: ${paymentResult.fail?.errorMessage}");
                }
              } catch (e) {
                debugPrint("결제 오류: $e");
              }
            },
            child: const Text('결제하기'),
          ),
        ],
      ),
    );
  }
}
