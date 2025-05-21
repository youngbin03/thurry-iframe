import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class TossPaymentsScreen extends StatefulWidget {
  final int amount;
  final String orderId;
  final String orderName;
  final String storeId;
  final String userId;

  const TossPaymentsScreen({
    super.key,
    required this.amount,
    required this.orderId,
    required this.orderName,
    required this.storeId,
    required this.userId,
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
    final successUrl = "https://server-40it.onrender.com/success.html";
    final failUrl = "https://server-40it.onrender.com/fail.html";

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
            font-weight: 600;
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
        <!--결제하기 버튼-->
        <button class="button" id="payment-button" draggable="false">
          ${widget.amount} 원 결제하기
        </button>
        <script>
          (async function() {
           const amount = ${widget.amount}; // 금액을 숫자로 가져옴
           const formattedAmount = amount.toLocaleString("ko-KR"); // ✅ 천 단위 쉼표 추가
           document.getElementById("payment-button").innerText = formattedAmount + "원 결제하기"; // ✅ 버튼 텍스트 적용

            const tossPayments = TossPayments("live_gck_P9BRQmyarYQvQnnnxqwNrJ07KzLN");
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
              console.log("🚀 Toss Payments 결제 요청 시작"); // ✅ 콘솔에서 결제 요청 로그 확인
              try {
                await widgets.requestPayment({
                  orderId: "${widget.orderId}",
                  orderName: "${widget.orderName}",
                  successUrl: "$successUrl",
                  failUrl: "$failUrl?orderId=${widget.orderId}",
                  orderName: "${widget.orderName}",
                  metadata: {
                              storeId: "${widget.storeId}",
                              userId: "${widget.userId}"
                            },
                });
              } catch (error) {
                console.error("❌ Toss Payments 결제 요청 실패:", error);
              }
            });
          })();
        </script>
      </body>
    </html>
    ''';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel("FlutterLog", onMessageReceived: (message) {
        print("📝 Toss Payments 콘솔 로그: ${message.message}");
      })
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (url) {
          if (url == "about:blank") return; // ✅ 빈 페이지 무시
          print("🔍 WebView URL 로딩 완료: $url"); // 현재 로딩된 URL 로그 찍기

          if (url.contains('/success.html')) {
            print("✅ 결제 성공 감지됨!");
            final uri = Uri.parse(url);
            final paymentKey = uri.queryParameters['paymentKey'];
            final orderId = uri.queryParameters['orderId'];
            final amount = uri.queryParameters['amount'];

            if (paymentKey != null && orderId != null && amount != null) {
              Navigator.pop(context, {
                'paymentKey': paymentKey,
                'orderId': orderId,
                'amount': amount,
              }); // ✅ 성공 처리 - Map 형태로 리턴
            } else {
              Navigator.pop(context, false); // ✅ 쿼리 누락된 경우는 실패 처리
            }
          } else if (url.startsWith(failUrl)) {
            print("❌ 결제 실패 감지됨!");
            Navigator.pop(context, false); // 실패 처리
          } else {
            print("⚠️ 예상하지 못한 URL 감지됨: $url");
          }
        },
        onWebResourceError: (error) {
          print("🚨 WebView 오류 발생: ${error.description}");
        },
        onNavigationRequest: (request) async {
          final url = request.url;
          print("[URL 요청] $url");

          // 카카오페이 웹 URL 허용
          if (url.contains('online-payment.kakaopay.com')) {
            print("✅ 카카오페이 웹 URL 감지: $url");
            return NavigationDecision.navigate;
          }

          // 카카오톡 앱 스킴 처리 (카카오페이 포함)
          if (url.startsWith("kakaotalk://")) {
            print("✅ 카카오톡 앱 URL 감지: $url");
            try {
              final success = await launchUrl(Uri.parse(url),
                  mode: LaunchMode.externalApplication);
              if (!success) {
                print("❌ 카카오톡 앱 실행 실패");
              }
              return NavigationDecision.prevent;
            } catch (e) {
              print("🚨 카카오톡 앱 실행 오류: $e");
              return NavigationDecision.prevent;
            }
          }

          // ✅ 카카오톡 or 카카오페이 앱 스킴은 외부로 launch
          if (url.startsWith("kakaotalk://") || url.startsWith("kakaopay://")) {
            print("✅ 외부 앱 실행 URL 감지: $url");
            try {
              final success = await launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              );
              if (!success) print("❌ 외부 앱 실행 실패");
            } catch (e) {
              print("🚨 외부 앱 실행 오류: $e");
            }
            return NavigationDecision.prevent; // WebView에서는 로드하지 않음
          }
          // 기존 앱 스킴 처리
          if (url.startsWith("intent://") ||
              url.startsWith("market://") ||
              url.contains("kakaolink") ||
              url.contains("kakaokompassauth")) {
            try {
              await launchUrl(Uri.parse(url),
                  mode: LaunchMode.externalApplication);
            } catch (e) {
              print("🚨 외부 앱 실행 오류: $e");
            }
            return NavigationDecision.prevent;
          }

          // 토스페이먼츠 도메인 허용
          if (url.contains('tosspayments.com')) {
            return NavigationDecision.navigate;
          }

          // 성공/실패 URL 허용
          if (url.contains('/success.html') || url.contains('/fail.html')) {
            return NavigationDecision.navigate;
          }

          print("⚠️ 기타 URL 감지됨: $url");
          return NavigationDecision.navigate; // 기본적으로는 모든 URL 허용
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
