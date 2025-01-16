import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class KakaoPayWebView extends StatefulWidget {
  final String paymentUrl;

  const KakaoPayWebView({super.key, required this.paymentUrl});

  @override
  State<KakaoPayWebView> createState() => _KakaoPayWebViewState();
}

class _KakaoPayWebViewState extends State<KakaoPayWebView> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted) // 자바스크립트 활성화
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (url.contains("success")) {
              Navigator.pop(context, "결제 성공");
            } else if (url.contains("cancel")) {
              Navigator.pop(context, "결제 취소");
            } else if (url.contains("fail")) {
              Navigator.pop(context, "결제 실패");
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl)); // 초기 URL 로드
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('카카오페이 결제'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: WebViewWidget(controller: _controller), // WebView 위젯 사용
    );
  }
}
