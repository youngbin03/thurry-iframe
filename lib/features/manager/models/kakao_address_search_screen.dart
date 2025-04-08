// lib/screens/kakao_address_search_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';


class KakaoAddressSearchScreen extends StatefulWidget {
  const KakaoAddressSearchScreen({Key? key}) : super(key: key);

  @override
  _KakaoAddressSearchScreenState createState() => _KakaoAddressSearchScreenState();
}

class _KakaoAddressSearchScreenState extends State<KakaoAddressSearchScreen> {
  late final WebViewController _controller;

  // JavaScript 채널 정의: HTML에서 'AddressChannel.postMessage(...)'가 호출되면 이 채널을 통해 주소를 전달받습니다.
  JavascriptChannel _addressChannel(BuildContext context) {
    return JavascriptChannel(
      name: 'AddressChannel',
      onMessageReceived: (JavascriptMessage message) {
        // message.message에 선택된 주소 데이터가 문자열로 들어옵니다.
        Navigator.pop(context, message.message);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("주소 검색"),
      ),
      body: WebView(
        javascriptMode: JavascriptMode.unrestricted,
        javascriptChannels: <JavascriptChannel>{
          _addressChannel(context),
        },
        onWebViewCreated: (WebViewController controller) {
          _controller = controller;
          _loadLocalHtml();
        },
      ),
    );
  }

  Future<void> _loadLocalHtml() async {
    String fileText = await DefaultAssetBundle.of(context)
        .loadString('assets/kakao_adress.html');
    _controller.loadUrl(Uri.dataFromString(
      fileText,
      mimeType: 'text/html',
      encoding: Encoding.getByName('utf-8'),
    ).toString());
  }
}
