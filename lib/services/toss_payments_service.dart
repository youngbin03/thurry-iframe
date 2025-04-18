import 'dart:convert';
import 'package:http/http.dart' as http;

Future<bool> requestCancelPayment(
    String paymentKey, int cancelAmount, String cancelReason) async {
  final url = Uri.parse(
      "https://server-40it.onrender.com/api/payments/cancel"); // 예시 API 엔드포인트

  final response = await http.post(
    url,
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'paymentKey': paymentKey,
      'cancelAmount': cancelAmount,
      'cancelReason': cancelReason,
    }),
  );

  if (response.statusCode == 200) {
    print("✅ 서버에서 결제 취소 완료");
    return true;
  } else {
    print("❌ 결제 취소 실패: ${response.body}");
    return false;
  }
}
