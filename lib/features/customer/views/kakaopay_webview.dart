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
          onUrlChange: (change) {
            final url = change.url ?? '';
            print("URL 변경: $url");

            if (url.contains('kakaoPaySuccess')) {
              Navigator.pop(context, '결제 성공');
            } else if (url.contains('kakaoPayCancel')) {
              Navigator.pop(context, '결제 취소');
            } else if (url.contains('kakaoPayFail')) {
              Navigator.pop(context, '결제 실패');
            }
          },
          onPageFinished: (url) {
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (error) {
            print("웹뷰 에러: ${error.description}");
          },
        ),
      )
      ..setUserAgent('Mozilla/5.0')
      ..enableZoom(false)
      ..loadRequest(Uri.parse(widget.paymentUrl));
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
