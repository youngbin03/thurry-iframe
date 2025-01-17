import 'package:flutter/material.dart';
import 'package:tosspayments_widget_sdk_flutter/model/payment_info.dart';
import 'package:tosspayments_widget_sdk_flutter/model/payment_widget_options.dart';
import 'package:tosspayments_widget_sdk_flutter/payment_widget.dart';
import 'package:tosspayments_widget_sdk_flutter/widgets/agreement.dart';
import 'package:tosspayments_widget_sdk_flutter/widgets/payment_method.dart';

class TossPaymentView extends StatefulWidget {
  final int amount;
  final String orderId;
  final String orderName;
  final Function(String) onSuccess;
  final Function(String) onFail;

  const TossPaymentView({
    super.key,
    required this.amount,
    required this.orderId,
    required this.orderName,
    required this.onSuccess,
    required this.onFail,
  });

  @override
  State<TossPaymentView> createState() => _TossPaymentViewState();
}

class _TossPaymentViewState extends State<TossPaymentView> {
  late PaymentWidget _paymentWidget;
  PaymentMethodWidgetControl? _paymentMethodWidgetControl;
  AgreementWidgetControl? _agreementWidgetControl;

  @override
  void initState() {
    super.initState();
    _initPaymentWidget();
  }

  void _initPaymentWidget() {
    _paymentWidget = PaymentWidget(
      clientKey: 'test_ck_D5GePWvyJnrK9PKLqZVQgLzN97Eo',
      customerKey: 'ANONYMOUS',
    );

    _paymentWidget
        .renderPaymentMethods(
      selector: 'payment-methods',
      amount: Amount(
        value: widget.amount,
        currency: Currency.KRW,
        country: "KR",
      ),
    )
        .then((control) {
      _paymentMethodWidgetControl = control;
    });

    _paymentWidget
        .renderAgreement(
      selector: 'agreement',
    )
        .then((control) {
      _agreementWidgetControl = control;
    });
  }

  Future<void> _requestPayment() async {
    // 약관 동의 체크
    final agreement = await _agreementWidgetControl?.getAgreementStatus();
    if (agreement?.agreedRequiredTerms != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('필수 약관에 동의해주세요')),
      );
      return;
    }

    // 결제 요청
    final paymentResult = await _paymentWidget.requestPayment(
      paymentInfo: PaymentInfo(
        orderId: widget.orderId,
        orderName: widget.orderName,
      ),
    );

    if (paymentResult.success != null) {
      widget.onSuccess(paymentResult.success!.paymentKey);
    } else if (paymentResult.fail != null) {
      widget.onFail(paymentResult.fail!.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('결제하기'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  PaymentMethodWidget(
                    paymentWidget: _paymentWidget,
                    selector: 'payment-methods',
                  ),
                  AgreementWidget(
                    paymentWidget: _paymentWidget,
                    selector: 'agreement',
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: _requestPayment,
                child: Text('${widget.amount}원 결제하기'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
