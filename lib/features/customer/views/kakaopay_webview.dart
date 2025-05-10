// import 'dart:io';
// import 'package:Thurry/core/services/firebase_auth_service.dart';
// import 'package:Thurry/features/customer/services/cart_service.dart';
// import 'package:Thurry/features/customer/services/reservation_service.dart';
// import 'package:Thurry/features/customer/services/store_service.dart';
// import 'package:Thurry/features/customer/views/customer_main_view.dart';
// import 'package:Thurry/services/theme_service.dart';
// import 'package:Thurry/widgets/custom_toast.dart';
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:webview_flutter/webview_flutter.dart';
// import 'package:url_launcher/url_launcher.dart'; // 앱스토어로 리다이렉트를 위한 패키지
// import 'dart:async';

// class KakaoPayWebView extends StatefulWidget {
//   final String paymentUrl;
//   final Function(bool success)? onPaymentComplete; // 결제 완료 콜백 추가

//   const KakaoPayWebView({
//     super.key,
//     required this.paymentUrl,
//     this.onPaymentComplete,
//   });

//   @override
//   State<KakaoPayWebView> createState() => _KakaoPayWebViewState();
// }

// class _KakaoPayWebViewState extends State<KakaoPayWebView> {
//   late final WebViewController _controller;
//   bool _isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _controller = WebViewController()
//       ..setJavaScriptMode(JavaScriptMode.unrestricted)
//       ..setNavigationDelegate(
//         NavigationDelegate(
//           onNavigationRequest: (request) async {
//             final url = request.url;
//             print("URL 요청: $url");

//             // 카카오페이 URL로 이동할 때 (테스트용 즉시 성공 처리)
//             if (url.contains('online-payment.kakaopay.com')) {
//               try {
//                 // 1. 예약 생성
//                 final reservationService = ReservationService(
//                   context.read<FirebaseAuthService>(),
//                   context.read<StoreService>(),
//                 );

//                 final cartService = context.read<CartService>();
//                 await reservationService.createReservations(
//                   items: cartService.selectedCartItemList,
//                   paymentMethod: 'kakaopay',
//                 );

//                 // 2. 장바구니에서 선택된 항목 제거
//                 cartService.delete(cartService.selectedCartItemList);

//                 if (mounted) {
//                   // 3. 성공 토스트 메시지 표시
//                   showCustomToast(
//                     context: context,
//                     message: '결제가 완료되었습니다.',
//                     theme: context.read<ThemeService>().theme,
//                     isSuccess: true,
//                   );

//                   // 4. 예약내역 탭(인덱스 1)으로 이동
//                   Navigator.pushAndRemoveUntil(
//                     context,
//                     MaterialPageRoute(
//                       builder: (context) =>
//                           const CustomerMainView(initialIndex: 1),
//                     ),
//                     (route) => false,
//                   );
//                 }
//               } catch (e) {
//                 if (mounted) {
//                   showCustomToast(
//                     context: context,
//                     message: '결제 처리 중 오류가 발생했습니다.',
//                     theme: context.read<ThemeService>().theme,
//                     isSuccess: false,
//                   );
//                 }
//               }
//               return NavigationDecision.prevent;
//             }
//             return NavigationDecision.navigate;
//           },
//           onPageFinished: (url) {
//             setState(() {
//               _isLoading = false;
//             });
//           },
//         ),
//       )
//       ..loadRequest(Uri.parse(widget.paymentUrl));
//   }

//   @override
//   void dispose() {
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('카카오페이 결제'),
//         leading: IconButton(
//           icon: const Icon(Icons.close),
//           onPressed: () => Navigator.pop(context),
//         ),
//       ),
//       body: Stack(
//         children: [
//           WebViewWidget(controller: _controller),
//           if (_isLoading)
//             const Center(
//               child: CircularProgressIndicator(),
//             ),
//         ],
//       ),
//     );
//   }
// }
