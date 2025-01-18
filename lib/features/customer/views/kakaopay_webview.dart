import 'dart:io';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart'; // 앱스토어로 리다이렉트를 위한 패키지
import 'dart:async';

class KakaoPayWebView extends StatefulWidget {
  final String paymentUrl;
  final Function(bool success)? onPaymentComplete; // 결제 완료 콜백 추가

  const KakaoPayWebView({
    super.key,
    required this.paymentUrl,
    this.onPaymentComplete,
  });

  @override
  State<KakaoPayWebView> createState() => _KakaoPayWebViewState();
}

class _KakaoPayWebViewState extends State<KakaoPayWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;

  // 결제 상태 체크 타이머
  Timer? _paymentCheckTimer;

  void _startPaymentStatusCheck() {
    // 이전 타이머가 있다면 취소
    _paymentCheckTimer?.cancel();

    // 3초마다 결제 상태 확인
    _paymentCheckTimer =
        Timer.periodic(const Duration(seconds: 3), (timer) async {
      try {
        // 원래 결제 페이지로 돌아와서 상태 확인
        await _controller.loadRequest(Uri.parse(widget.paymentUrl));
      } catch (e) {
        print('결제 상태 확인 실패: $e');
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) async {
            final url = request.url;
            print("URL 요청: $url");

            // 결제 성공 시
            if (url.contains('payment_success') ||
                url.contains('SUCCESS') ||
                url.contains('done')) {
              // done URL도 체크
              widget.onPaymentComplete?.call(true);

              // 성공 메시지 표시 후 예약내역 탭으로 이동
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('결제가 완료되었습니다.')),
                );
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (context) =>
                        const CustomerMainView(initialIndex: 1),
                  ),
                  (route) => false,
                );
              }
              return NavigationDecision.prevent;
            }

            // 카카오톡 앱으로 이동 후 결제 완료시 처리
            if (url.contains('online-payment.kakaopay.com/next')) {
              _startPaymentStatusCheck(); // 결제 상태 체크 시작
              return NavigationDecision.navigate;
            }

            if (url.contains('payment_fail') || url.contains('FAIL')) {
              widget.onPaymentComplete?.call(false);
              Navigator.pop(context, false);
              return NavigationDecision.prevent;
            }

            // 카카오톡으로 바로 열기
            if (url.contains('online-payment.kakaopay.com')) {
              try {
                final uri = Uri.parse(url);
                await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication, // 외부 앱에서 열기
                );
                return NavigationDecision.prevent;
              } catch (e) {
                print('URL 실행 오류: $e');
              }
            }

            return NavigationDecision.navigate;
          },
          onPageFinished: (url) {
            setState(() {
              _isLoading = false;
            });

            // 결제 완료 여부를 확인하는 JavaScript 수정
            _controller.runJavaScript('''
              if (document.body.innerText.includes("결제가 완료되었습니다") || 
                  document.body.innerText.includes("결제완료") ||
                  document.body.innerText.includes("정상처리")) {
                window.location.href = "payment_success";
              } else if (document.body.innerText.includes("결제가 실패하였습니다")) {
                window.location.href = "payment_fail";
              }
            ''');
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  @override
  void dispose() {
    _paymentCheckTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // 뒤로가기 시 결제 취소 처리
        widget.onPaymentComplete?.call(false);
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('카카오페이 결제'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              widget.onPaymentComplete?.call(false);
              Navigator.pop(context, false);
            },
          ),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }
}
