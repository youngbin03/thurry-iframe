import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TossPaymentsScreen extends StatefulWidget {
  final int amount;
  final String orderId;
  final String orderName;

  const TossPaymentsScreen({
    super.key,
    required this.amount,
    required this.orderId,
    required this.orderName,
  });

  @override
  State<TossPaymentsScreen> createState() => _TossPaymentsScreenState();
}

class _TossPaymentsScreenState extends State<TossPaymentsScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();

    // HTML 콘텐츠 정의
    final htmlContent = '''
    <!DOCTYPE html>
    <html lang="ko">
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <script src="https://js.tosspayments.com/v2/standard"></script>
      </head>
      <body>
        <div id="payment-widget"></div>
        <div id="agreement"></div>
        <button class="button" id="payment-button" style="margin-top: 30px">결제하기</button>

        <script>
          (async function() {
            const tossPayments = TossPayments("test_gck_docs_Ovk5rk1EwkEbP0W43n07xlzm");
            const widgets = tossPayments.widgets({
              customerKey: "ANONYMOUS",
            });

            // 결제 금액 설정
            await widgets.setAmount({
              currency: "KRW",
              value: ${widget.amount}, // Flutter에서 amount 값 전달
            });

            // 결제 UI 렌더링
            await Promise.all([
              widgets.renderPaymentMethods({
                selector: "#payment-widget",
              }),
              widgets.renderAgreement({
                selector: "#agreement",
              }),
            ]);

            // 결제 요청
            document.getElementById("payment-button").addEventListener("click", async () => {
              try {
                await widgets.requestPayment({
                  orderId: "${widget.orderId}", // Flutter에서 orderId 값 전달
                  orderName: "${widget.orderName}", // Flutter에서 orderName 값 전달
                  successUrl: "https://api-wv2sh5q5nq-uc.a.run.app/success.html",
                  failUrl: "https://api-wv2sh5q5nq-uc.a.run.app/fail.html",
                });
              } catch (error) {
                console.error(error);
              }
            });
          })();
        </script>
      </body>
    </html>
    ''';

    // WebViewController 초기화 및 HTML 로드
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadHtmlString(htmlContent);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("결제하기"),
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
