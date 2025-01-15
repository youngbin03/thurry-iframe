import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import 'package:intl/intl.dart';
import '../../../services/manager_reservation_service.dart';
import 'package:intl/intl.dart';

class ManagerReceiptView extends StatelessWidget {
  final String storeId;

  const ManagerReceiptView({
    Key? key,
    required this.storeId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final managerReservationService =
        context.watch<ManagerReservationService>();

    print('현재 매장 ID: $storeId');

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('오늘의 예약', style: theme.typo.headline2),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<List<Reservation>>(
                  stream:
                      managerReservationService.getStoreReservations(storeId),
                  builder: (context, snapshot) {
                    print('스냅샷 상태: ${snapshot.connectionState}');
                    print('스냅샷 데이터: ${snapshot.data}');
                    print('스냅샷 에러: ${snapshot.error}');

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                          child: Text('에러가 발생했습니다: ${snapshot.error}'));
                    }

                    final reservations = snapshot.data ?? [];
                    print('예약 목록 길이: ${reservations.length}');

                    if (reservations.isEmpty) {
                      return const Center(child: Text('예약이 없습니다.'));
                    }

                    return ListView.builder(
                      itemCount: reservations.length,
                      itemBuilder: (context, index) {
                        final reservation = reservations[index];
                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: theme.color.secondary.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '예약번호: ${reservation.reservationNum}',
                                      style: theme.typo.headline4,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: theme.color.primary
                                            .withOpacity(0.1),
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
                                            DateFormat('HH:mm')
                                                .format(reservation.pickupTime),
                                            style: theme.typo.body1.copyWith(
                                              color: theme.color.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                      color: theme.color.hint.withOpacity(0.2),
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      ...reservation.items.map((item) =>
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 8),
                                            child: Row(
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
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
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const SizedBox(height: 8),
                                                      Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .spaceBetween,
                                                        children: [
                                                          Expanded(
                                                            child: Column(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                Text(
                                                                  item.productName,
                                                                  style: theme
                                                                      .typo
                                                                      .subtitle1
                                                                      .copyWith(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                    height: 8),
                                                                Text(
                                                                  '${NumberFormat('#,###').format(item.price)}원',
                                                                  style: theme
                                                                      .typo
                                                                      .body1
                                                                      .copyWith(
                                                                    color: theme
                                                                        .color
                                                                        .primary,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                          Container(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                              horizontal: 12,
                                                              vertical: 6,
                                                            ),
                                                            decoration:
                                                                BoxDecoration(
                                                              color: theme
                                                                  .color.primary
                                                                  .withOpacity(
                                                                      0.1),
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          20),
                                                            ),
                                                            child: Text(
                                                              '${item.quantity}개',
                                                              style: theme.typo
                                                                  .subtitle2
                                                                  .copyWith(
                                                                color: theme
                                                                    .color
                                                                    .primary,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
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
                                          )),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: theme.color.hint.withOpacity(0.3),
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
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
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () async {
                                          try {
                                            await managerReservationService
                                                .updateReservationStatus(
                                              reservation.id,
                                              'rejected',
                                            );
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                    content:
                                                        Text('예약이 거절되었습니다.')),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                    content:
                                                        Text('오류가 발생했습니다: $e')),
                                              );
                                            }
                                          }
                                        },
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: theme.color.primary,
                                          side: BorderSide(
                                              color: theme.color.primary),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 14),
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
                                        onPressed: () async {
                                          try {
                                            await managerReservationService
                                                .updateReservationStatus(
                                              reservation.id,
                                              'ready',
                                            );
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                    content:
                                                        Text('예약이 수락되었습니다.')),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                    content:
                                                        Text('오류가 발생했습니다: $e')),
                                              );
                                            }
                                          }
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: theme.color.primary,
                                          elevation: 0,
                                          foregroundColor:
                                              theme.color.onPrimary,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 14),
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
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
