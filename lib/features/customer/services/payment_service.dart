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
    int retry = 5, // 최대 3회 재시도
    Duration delay = const Duration(seconds: 1),
  }) async {
    final url = Uri.parse('$_baseUrl/api/payment/verify');

    for (int i = 0; i < retry; i++) {
      try {
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'paymentKey': paymentKey}),
        );

        final data = jsonDecode(response.body);

        if (response.statusCode == 200 && data['isSuccess'] == true) {
          return PaymentResult(isSuccess: true);
        }

        final currentStatus = data['data']?['status'] ?? '';
        print('🔁 [재시도 $i] 결제 상태: $currentStatus');

        if (currentStatus != 'IN_PROGRESS') {
          return PaymentResult(isSuccess: false, message: data['message']);
        }

        // IN_PROGRESS이면 지연 후 재시도
        await Future.delayed(delay);
      } catch (e) {
        print('🚨 결제 검증 중 예외 발생: $e');
        return PaymentResult(isSuccess: false, message: '결제 검증 중 오류 발생');
      }
    }

    return PaymentResult(isSuccess: false, message: '결제 상태가 완료되지 않았습니다.');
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
