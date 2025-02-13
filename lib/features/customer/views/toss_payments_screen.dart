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

    // ✅ 성공 & 실패 URL 설정
    final successUrl = "https://thurry-a244e.firebaseapp.com/success";
    final failUrl = "https://thurry-a244e.firebaseapp.com/fail";

    final htmlContent = '''
    <!DOCTYPE html>
    <html lang="ko">
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <script src="https://js.tosspayments.com/v2/standard"></script>
        <style>
          #payment-button {
            padding: 15px 25px;
            font-size: 18px;
            background-color: rgb(246, 117, 36); 
            color: white;
            border: none;
            border-radius: 16px;
            cursor: pointer;
            transition: background-color 0.3s ease-in-out;
            width: 90%;
            max-width: 440px;
            display: block;
            margin: 30px auto;
            text-align: center;
            user-select: none;
          }
          #payment-button:hover {
            background-color: #ff8f5e;
          }
          #payment-button:active {
            transform: scale(0.95);
          }
          #no-drag {
            user-select: none;
          }
        </style>
      </head>
      <body>
        <div id="payment-widget"></div>
        <div id="agreement"></div>
        <button class="button" id="payment-button" draggable="false">
          결제하기
        </button>
        <script>
          (async function() {
            const tossPayments = TossPayments("test_gck_docs_Ovk5rk1EwkEbP0W43n07xlzm");
            const widgets = tossPayments.widgets({
              customerKey: "ANONYMOUS",
            });

            await widgets.setAmount({
              currency: "KRW",
              value: ${widget.amount},
            });

            await Promise.all([
              widgets.renderPaymentMethods({ selector: "#payment-widget" }),
              widgets.renderAgreement({ selector: "#agreement" }),
            ]);

            document.getElementById("payment-button").addEventListener("click", async () => {
              try {
                await widgets.requestPayment({
                  orderId: "${widget.orderId}",
                  orderName: "${widget.orderName}",
                  successUrl: "$successUrl?orderId=${widget.orderId}&amount=${widget.amount}",
                  failUrl: "$failUrl?orderId=${widget.orderId}",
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

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (url) {
          if (url.startsWith(successUrl)) {
            Navigator.pop(context, true); // ✅ 결제 성공 반환
          } else if (url.startsWith(failUrl)) {
            Navigator.pop(context, false); // ❌ 결제 실패 반환
          }
        },
      ))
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
