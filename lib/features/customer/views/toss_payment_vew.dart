import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:tosspayments_widget_sdk_flutter/model/payment_info.dart';
import 'package:tosspayments_widget_sdk_flutter/model/payment_widget_options.dart';
import 'package:tosspayments_widget_sdk_flutter/payment_widget.dart';

class TossPaymentView extends StatefulWidget {
  final int amount;
  final String orderId;
  final String orderName;
  final Function(String) onSuccess;
  final Function(String) onFail;

  const TossPaymentView({
    super.key,
    required this.amount,
    required this.orderId,
    required this.orderName,
    required this.onSuccess,
    required this.onFail,
  });

  @override
  State<TossPaymentView> createState() => _TossPaymentViewState();
}

class _TossPaymentViewState extends State<TossPaymentView> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadHtmlString('''
        <!DOCTYPE html>
        <html>
          <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <script src="https://js.tosspayments.com/v1/payment-widget"></script>
          </head>
          <body>
            <!-- 결제 위젯 렌더링 영역 -->
            <div id="payment-widget"></div>
            <div id="payment-methods"></div>
            <div id="agreement"></div>
            
            <script>
              const clientKey = 'test_ck_D5GePWvyJnrK9PKLqZVQgLzN97Eo';
              const customerKey = 'ANONYMOUS';
              
              const paymentWidget = PaymentWidget(clientKey, customerKey);
              
              // 금액 설정
              paymentWidget.renderPaymentMethods(
                "#payment-methods",
                { value: ${widget.amount} },
                { variantKey: "DEFAULT" }
              );

              // 약관 렌더링
              paymentWidget.renderAgreement("#agreement");
            </script>
          </body>
        </html>
      ''');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('결제하기'),
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
