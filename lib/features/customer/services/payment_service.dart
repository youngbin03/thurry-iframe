import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class PaymentResult {
  final bool isSuccess;
  final String? message;
  PaymentResult({required this.isSuccess, this.message});
}

class PaymentService extends ChangeNotifier {
  static const String _baseUrl = "https://server-40it.onrender.com";

  Future<PaymentResult> verifyPayment({
    required String paymentKey,
  }) async {
    final url = Uri.parse('$_baseUrl/api/payment/verify');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'paymentKey': paymentKey}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return PaymentResult(
          isSuccess: data['isSuccess'] == true,
          message: data['message'],
        );
      } else {
        print('❌ 결제 검증 실패: ${response.body}');
        return PaymentResult(isSuccess: false, message: "결제 상태가 유효하지 않습니다.");
      }
    } catch (e) {
      print('🚨 결제 검증 중 오류 발생: $e');
      return PaymentResult(isSuccess: false, message: "결제 검증 중 오류 발생");
    }
  }

  static Future<void> cancelPayment({
    required String paymentKey,
    String cancelReason = '고객 요청으로 인한 취소',
  }) async {
    final url = Uri.parse('$_baseUrl/api/payment/cancel');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'paymentKey': paymentKey,
          'cancelReason': cancelReason,
        }),
      );

      if (response.statusCode != 200) {
        // 서버 응답이 실패인 경우 로그를 출력하고 예외 던지기
        print('❌ 결제 취소 실패: ${response.statusCode} - ${response.body}');
        throw Exception('결제 취소 실패: ${response.body}');
      }

      print('✅ 결제 취소 성공');
    } catch (e) {
      print('🚨 결제 취소 중 예외 발생: $e');
      rethrow;
    }
  }
}
