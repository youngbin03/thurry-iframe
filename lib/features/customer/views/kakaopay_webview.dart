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
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            setState(() {
              _isLoading = true;
            });
            print("현재 페이지 로드 중 URL: $url");

            if (url.contains("approval_url") && url.contains("pg_token")) {
              final Uri uri = Uri.parse(url);
              final String? pgToken = uri.queryParameters['pg_token'];

              if (pgToken != null) {
                Navigator.pop(context, pgToken);
              }
            } else if (url.contains("cancel")) {
              Navigator.pop(context, "결제 취소");
            } else if (url.contains("fail")) {
              Navigator.pop(context, "결제 실패");
            }
          },
          onPageFinished: (url) {
            setState(() {
              _isLoading = false;
            });
            print("현재 페이지 로드 완료: $url");
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl)); // URL 로드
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
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
