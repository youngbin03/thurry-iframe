import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/manager_reservation_service.dart';
import '../../../widgets/custom_toast.dart';
import '../../../widgets/notification.dart';

class ReservationCard extends StatelessWidget {
  final Reservation reservation;
  final String status;
  final AppTheme theme;
  final ManagerReservationService managerReservationService;
  final BuildContext parentContext;

  const ReservationCard({
    Key? key,
    required this.reservation,
    required this.status,
    required this.theme,
    required this.managerReservationService,
    required this.parentContext,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isCompleted = reservation.status == 'completed';

    return InkWell(
      onTap: status == 'ready'
          ? () => _handleStatusUpdate(
                isCompleted ? 'ready' : 'completed',
                isCompleted ? '픽업완료가 취소되었습니다.' : '픽업완료 처리되었습니다.',
              )
          : null,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isCompleted
                ? theme.color.primary
                : theme.color.secondary.withOpacity(0.3),
            width: 1,
          ),
        ),
        color: isCompleted ? theme.color.primary.withOpacity(0.2) : null,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildItemsList(),
              const SizedBox(height: 20),
              _buildTotalAmount(),
              if (status == 'pending') ...[
                const SizedBox(height: 20),
                _buildActionButtons(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final isCompleted = reservation.status == 'completed';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '예약번호: ${reservation.reservationNum}',
          style: theme.typo.headline4.copyWith(
            color: isCompleted ? theme.color.primary : theme.color.text,
          ),
        ),
        if (status != 'ready') ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.color.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: theme.color.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  DateFormat('HH:mm').format(reservation.pickupTime),
                  style: theme.typo.body1.copyWith(
                    color: theme.color.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '픽업완료',
                style: theme.typo.subtitle2.copyWith(
                  color: theme.color.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: reservation.status == 'completed'
                        ? theme.color.primary
                        : theme.color.hint,
                    width: 2,
                  ),
                  color: reservation.status == 'completed'
                      ? theme.color.primary
                      : Colors.transparent,
                ),
                child: reservation.status == 'completed'
                    ? Icon(
                        Icons.check,
                        size: 16,
                        color: theme.color.onPrimary,
                      )
                    : null,
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildItemsList() {
    final isCompleted = reservation.status == 'completed';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: isCompleted
              ? theme.color.primary
              : theme.color.hint.withOpacity(0.2),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children:
            reservation.items.map((item) => _buildItemCard(item)).toList(),
      ),
    );
  }

  Widget _buildItemCard(ReservationItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              item.imageUrl,
              width: 70,
              height: 70,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: theme.typo.subtitle1.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${NumberFormat('#,###').format(item.price)}원',
                            style: theme.typo.body1.copyWith(
                              color: theme.color.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: theme.color.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${item.quantity}개',
                        style: theme.typo.subtitle2.copyWith(
                          color: theme.color.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalAmount() {
    final isCompleted = reservation.status == 'completed';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: isCompleted
              ? theme.color.primary
              : theme.color.hint.withOpacity(0.3),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '총 결제금액',
            style: theme.typo.body1,
          ),
          Text(
            '${NumberFormat('#,###').format(reservation.totalAmount)}원',
            style: theme.typo.headline4.copyWith(
              color: theme.color.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => _handleStatusUpdate('rejected', '예약이 거절되었습니다.'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.color.primary,
              side: BorderSide(color: theme.color.primary),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(
              '거절',
              style: theme.typo.subtitle1.copyWith(
                color: theme.color.primary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: () => _handleStatusUpdate('ready', '예약이 수락되었습니다.'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.color.primary,
              elevation: 0,
              foregroundColor: theme.color.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(
              '수락',
              style: theme.typo.subtitle1.copyWith(
                color: theme.color.onPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleStatusUpdate(
      String newStatus, String successMessage) async {
    try {
      await managerReservationService.updateReservationStatus(
        reservation.id,
        newStatus,
      );

      if (newStatus == 'ready') {
        await NotificationService.showNotification(
          title: '예약 메뉴 준비 완료',
          body: '주문하신 메뉴가 준비되었습니다. 매장에서 픽업해주세요.',
        );
      }

      if (parentContext.mounted) {
        showCustomToast(
          context: parentContext,
          message: successMessage,
          theme: theme,
          isSuccess: true,
        );
      }
    } catch (e) {
      if (parentContext.mounted) {
        showCustomToast(
          context: parentContext,
          message: '오류가 발생했습니다',
          theme: theme,
          isSuccess: false,
        );
      }
    }
  }
}
