class PaymentDataModel {
  final int amount;
  final String orderId;
  final String paymentKey;

  const PaymentDataModel({
    required this.amount,
    required this.orderId,
    required this.paymentKey,
  });
}
