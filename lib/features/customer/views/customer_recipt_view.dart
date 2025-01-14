import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class CustomerReciptView extends StatelessWidget {
  const CustomerReciptView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final reservationService = ReservationService(
      context.read<FirebaseAuthService>(),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('예약 내역', style: theme.typo.headline1),
        backgroundColor: theme.color.surface,
      ),
      body: StreamBuilder<List<Reservation>>(
        stream: reservationService.getReservations(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('오류가 발생했습니다: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final reservations = snapshot.data!;
          if (reservations.isEmpty) {
            return Center(
              child: Text('예약 내역이 없습니다.', style: theme.typo.body1),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reservations.length,
            itemBuilder: (context, index) {
              final reservation = reservations[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(reservation.storeName,
                              style: theme.typo.headline3),
                          _StatusBadge(status: reservation.status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...reservation.items.map((item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${item.productName} x${item.quantity}'),
                                Text(
                                    '${NumberFormat('#,###').format(item.price * item.quantity)}원'),
                              ],
                            ),
                          )),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('총 결제금액', style: theme.typo.headline4),
                          Text(
                            '${NumberFormat('#,###').format(reservation.totalAmount)}원',
                            style: theme.typo.headline4.copyWith(
                              color: theme.color.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.access_time,
                              size: 16, color: theme.color.subtext),
                          const SizedBox(width: 4),
                          Text(
                            '픽업 예정: ${DateFormat('MM/dd HH:mm').format(reservation.pickupTime)}',
                            style: theme.typo.body2
                                .copyWith(color: theme.color.subtext),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    Color backgroundColor;
    Color textColor;
    String text;

    switch (status) {
      case 'pending':
        backgroundColor = theme.color.primary.withOpacity(0.1);
        textColor = theme.color.primary;
        text = '준비중';
        break;
      case 'ready':
        backgroundColor = Colors.green.withOpacity(0.1);
        textColor = Colors.green;
        text = '픽업대기';
        break;
      case 'completed':
        backgroundColor = Colors.grey.withOpacity(0.1);
        textColor = Colors.grey;
        text = '완료';
        break;
      default:
        backgroundColor = Colors.grey.withOpacity(0.1);
        textColor = Colors.grey;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: theme.typo.body2.copyWith(color: textColor),
      ),
    );
  }
}
