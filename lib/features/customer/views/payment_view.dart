import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:Thurry/theme/light_theme.dart';
import 'package:Thurry/services/theme_service.dart';
import 'package:intl/intl.dart';
import 'kakaopay_webview.dart';

class PaymentView extends StatefulWidget {
  final int totalAmount;

  const PaymentView({super.key, required this.totalAmount});

  @override
  _PaymentViewState createState() => _PaymentViewState();
}

class _PaymentViewState extends State<PaymentView> {
  String? _selectedPaymentMethod; // 선택된 결제 수단을 관리하는 상태 변수

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '결제 페이지',
          style: theme.typo.headline2.copyWith(color: theme.color.text),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 결제 금액 표시
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: theme.color.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: theme.color.background,
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '총 결제 금액:',
                    style: theme.typo.body1.copyWith(color: theme.color.text),
                  ),
                  Text(
                    '₩${NumberFormat('#,###').format(widget.totalAmount)}',
                    style: theme.typo.headline3.copyWith(
                      color: theme.color.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // 결제 수단 선택
            Expanded(
              child: ListView(
                children: [
                  PaymentOption(
                    title: '카카오페이',
                    icon: Icons.payment,
                    theme: theme,
                    isSelected: _selectedPaymentMethod == '카카오페이',
                    onTap: () {
                      setState(() {
                        _selectedPaymentMethod =
                            _selectedPaymentMethod == '카카오페이' ? null : '카카오페이';
                      });
                    },
                  ),
                  PaymentOption(
                    title: '네이버페이',
                    icon: Icons.payments_outlined,
                    theme: theme,
                    isSelected: _selectedPaymentMethod == '네이버페이',
                    onTap: () {
                      setState(() {
                        _selectedPaymentMethod =
                            _selectedPaymentMethod == '네이버페이' ? null : '네이버페이';
                      });
                    },
                  ),
                  PaymentOption(
                    title: '신용카드',
                    icon: Icons.credit_card,
                    theme: theme,
                    isSelected: _selectedPaymentMethod == '신용카드',
                    onTap: () {
                      setState(() {
                        _selectedPaymentMethod =
                            _selectedPaymentMethod == '신용카드' ? null : '신용카드';
                      });
                    },
                  ),
                ],
              ),
            ),
            // 결제 버튼
            Padding(
              padding: const EdgeInsets.only(top: 16.0, bottom: 32.0),
              child: ElevatedButton(
                onPressed: _selectedPaymentMethod != null
                    ? () {
                        _handlePayment(context, widget.totalAmount);
                      }
                    : null, // 결제 수단이 선택되지 않으면 버튼 비활성화
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: _selectedPaymentMethod != null
                      ? theme.color.primary
                      : theme.color.subtext,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  '결제하기',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w200,
                    color: theme.color.surface,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handlePayment(BuildContext context, int totalAmount) {
    switch (_selectedPaymentMethod) {
      case '카카오페이':
        _handleKakaoPay(context, totalAmount);
        break;
      case '네이버페이':
        _handleNaverPay();
        break;
      case '신용카드':
        _handleCreditCard();
        break;
      default:
        print('결제 수단이 선택되지 않았습니다.');
    }
  }

  void _handleKakaoPay(BuildContext context, int totalAmount) async {
    try {
      final HttpsCallable callable =
          FirebaseFunctions.instance.httpsCallable('kakaoPayReady');
      print(callable.toString());
      // Firebase Functions 호출
      final response = await callable.call({
        'totalAmount': totalAmount,
        'orderId': 'order123',
        'userId': 'user123',
        'itemName': 'Thurry',
      });
      print(response.data.toString());
      // 응답 데이터 확인
      final data = response.data as Map<String, dynamic>;
      print('Firebase Functions Response: $data');

      if (data['success'] == true) {
        final nextRedirectUrl = data['next_redirect_url'];
        print('Redirect URL: $nextRedirectUrl');

        // WebView로 URL 열기
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => KakaoPayWebView(paymentUrl: nextRedirectUrl),
          ),
        );

        // 결제 결과 처리
        if (result == '결제 성공') {
          print('결제가 성공적으로 완료되었습니다.');
        } else if (result == '결제 취소') {
          print('결제가 취소되었습니다.');
        } else if (result == '결제 실패') {
          print('결제가 실패하였습니다.');
        }
      } else {
        print('결제 준비 실패: ${data['message']}');
      }
    } catch (e) {
      print('결제 준비 오류: $e');
    }
  }

  void _handleNaverPay() {
    // 네이버페이 결제 로직
    print('네이버페이 결제 진행');
  }

  void _handleCreditCard() {
    // 신용카드 결제 로직
    print('신용카드 결제 진행');
  }
}

class PaymentOption extends StatelessWidget {
  final String title;
  final IconData icon;
  final AppTheme theme;
  final VoidCallback onTap;
  final bool isSelected;

  const PaymentOption({
    super.key,
    required this.title,
    required this.icon,
    required this.theme,
    required this.onTap,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16.0),
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: isSelected ? theme.color.inactive : theme.color.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: theme.color.background,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: theme.color.primary,
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: theme.typo.body1.copyWith(
                color: isSelected ? theme.color.primary : theme.color.text,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
