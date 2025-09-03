import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:Thurry/features/customer/services/payment_service.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/manager_reservation_service.dart';
import '../../../widgets/custom_toast.dart';
import '../../../widgets/notification.dart';
import 'package:firebase_database/firebase_database.dart';

class ReservationCard extends StatelessWidget {
  final Reservation reservation;
  final String status;
  final AppTheme theme;
  final ManagerReservationService managerReservationService;
  final BuildContext parentContext;

  const ReservationCard({
    super.key,
    required this.reservation,
    required this.status,
    required this.theme,
    required this.managerReservationService,
    required this.parentContext,
  });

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
                : theme.color.secondary.withOpacity(0.6),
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
                  DateFormat('HH:mm').format(reservation.createdAt),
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
            child: CachedNetworkImage(
              imageUrl: item.imageUrl,
              width: 70,
              height: 70,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                width: 70,
                height: 70,
                color: theme.color.hintContainer,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.color.primary,
                    ),
                  ),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                width: 70,
                height: 70,
                color: theme.color.surface,
                child: Icon(
                  Icons.fastfood,
                  color: theme.color.hint,
                  size: 30,
                ),
              ),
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
              : theme.color.secondary.withOpacity(0.6),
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
    final bool isChecked =
        await managerReservationService.getIsChecked(reservation.id);

    if (newStatus == 'rejected') {
      try {
        // 데이터베이스에서 최신 예약 정보를 직접 가져옵니다 (paymentKey 포함)
        final reservationSnapshot = await FirebaseDatabase.instance
            .ref('reservations')
            .child(reservation.id)
            .get();

        if (!reservationSnapshot.exists) {
          print('예약을 찾을 수 없음: ${reservation.id}');
          return;
        }

        final reservationData =
            reservationSnapshot.value as Map<dynamic, dynamic>;
        final paymentKey = reservationData['paymentKey'] as String?;

        // 디버깅 정보 추가
        print('거절할 예약 ID: ${reservation.id}');
        print('예약 정보에서 찾은 paymentKey: $paymentKey');

        // 환불 처리 (paymentKey가 있는 경우)
        if (paymentKey != null && paymentKey.isNotEmpty) {
          await PaymentService.cancelPayment(
            paymentKey: paymentKey,
            cancelReason: '매장 측 요청으로 거절됨',
          );
        } else {
          print('환불 불가: paymentKey가 없음 (${reservation.id})');
        }

        // 예약 상태 업데이트
        await managerReservationService.updateReservationStatus(
          reservation.id,
          newStatus,
        );

        if (parentContext.mounted) {
          showCustomToast(
            context: parentContext,
            message: successMessage,
            theme: theme,
            isSuccess: true,
          );
        }
      } catch (e) {
        print('예약 거절 및 환불 처리 중 오류: $e');
        if (parentContext.mounted) {
          showCustomToast(
            context: parentContext,
            message: '환불 처리 중 오류가 발생했습니다',
            theme: theme,
            isSuccess: false,
          );
        }
      }
    } else {
      // 기존 로직 - 'ready'로 상태 변경 시 실행
      if (newStatus == 'ready') {
        final insufficientItems =
            await managerReservationService.checkStockAvailability(
          reservation.storeId,
          reservation.items,
        );

        if (insufficientItems.isNotEmpty &&
            parentContext.mounted &&
            !isChecked) {
          final warningMessages = insufficientItems.entries.map((entry) {
            final orderItem = reservation.items
                .firstWhere((item) => item.productName == entry.key);
            return '• ${entry.key}\n'
                '   현재 재고: ${Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.color.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${entry.value}개',
                style: theme.typo.body1.copyWith(
                  color: theme.color.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )}\n'
                '   주문 수량: ${Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.color.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${orderItem.quantity}개',
                style: theme.typo.body1.copyWith(
                  color: theme.color.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )}';
          }).join('\n\n');

          final shouldProceed = await showDialog<bool>(
            context: parentContext,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Center(
                child: Text(
                  '재고 부족 경고',
                  style: theme.typo.headline2.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.color.primary,
                  ),
                ),
              ),
              contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...insufficientItems.entries.map((entry) {
                      final orderItem = reservation.items
                          .firstWhere((item) => item.productName == entry.key);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: theme.typo.subtitle1.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Text('현재 재고: ', style: theme.typo.subtitle2),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.color.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${entry.value}개',
                                    style: theme.typo.subtitle1.copyWith(
                                      color: theme.color.tertiary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text('주문 수량: ', style: theme.typo.subtitle2),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.color.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${orderItem.quantity}개',
                                    style: theme.typo.subtitle1.copyWith(
                                      color: theme.color.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Text(
                      '정말로 수락하시겠습니까?',
                      style: theme.typo.body1.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: theme.color.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          '취소',
                          style: theme.typo.subtitle1.copyWith(
                            color: theme.color.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.color.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          '네, 수락합니다',
                          style: theme.typo.subtitle1.copyWith(
                            color: theme.color.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            ),
          );

          if (shouldProceed != true) return;
        }
      }

      // 상태 업데이트
      try {
        await managerReservationService.updateReservationStatus(
          reservation.id,
          newStatus,
        );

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
}
