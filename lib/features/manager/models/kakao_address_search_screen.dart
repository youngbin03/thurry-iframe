import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class KakaoAddressSearchScreen extends StatefulWidget {
  const KakaoAddressSearchScreen({Key? key}) : super(key: key);

  @override
  _KakaoAddressSearchScreenState createState() =>
      _KakaoAddressSearchScreenState();
}

class _KakaoAddressSearchScreenState extends State<KakaoAddressSearchScreen> {
  InAppWebViewController? _controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("주소 검색")),
      body: InAppWebView(
        initialOptions: InAppWebViewGroupOptions(
          crossPlatform: InAppWebViewOptions(
            javaScriptEnabled: true,
          ),
          android: AndroidInAppWebViewOptions(
            useHybridComposition: true,
          ),
          ios: IOSInAppWebViewOptions(
            allowsInlineMediaPlayback: true,
          ),
        ),
        onWebViewCreated: (controller) {
          _controller = controller;

          // JavaScript 핸들러 등록 (반드시 값을 반환해야 하므로 return null;)
          controller.addJavaScriptHandler(
            handlerName: 'onSelectAddress',
            callback: (args) {
              if (args.isNotEmpty && args[0] is Map) {
                final data = args[0] as Map;
                final address = data['address'] as String?;
                if (address != null) {
                  print("Flutter received address: $address");
                  Navigator.pop(context, address);
                }
              }
              return null; // 반드시 null 반환
            },
          );

          // HTML 파일 로드
          _loadLocalHtml();
        },
        onLoadStop: (controller, url) {
          // 필요시 추가 작업 수행
        },
      ),
    );
  }

  Future<void> _loadLocalHtml() async {
    // assets/kakao_address.html 파일을 읽어옵니다.
    String fileText = await DefaultAssetBundle.of(context)
        .loadString('assets/kakao_address.html');
    print("Loaded HTML content: $fileText");
    _controller?.loadData(
      data: fileText,
      mimeType: "text/html",
      encoding: "utf-8",
      baseUrl: WebUri("https://thurry.local"),
    );
  }
}
