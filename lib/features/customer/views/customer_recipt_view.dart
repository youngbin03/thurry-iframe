import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/features/customer/services/store_service.dart';
import 'package:Thurry/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';

class CustomerReciptView extends StatefulWidget {
  const CustomerReciptView({super.key});

  @override
  State<CustomerReciptView> createState() => _CustomerReciptViewState();
}

class _CustomerReciptViewState extends State<CustomerReciptView> {
  late TransformationController _transformationController;

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController();
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  String _getWeekday(DateTime date) {
    final weekdays = ['일', '월', '화', '수', '목', '금', '토'];
    return weekdays[date.weekday % 7];
  }

  String _formatDate(DateTime date) {
    return '${DateFormat('yyyy.MM.dd').format(date)}(${_getWeekday(date)})';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final reservationService = ReservationService(
      context.read<FirebaseAuthService>(),
    );
    final storeService = context.read<StoreService>();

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
              final store = storeService.getStoreByName(reservation.storeName);

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: theme.color.secondary.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 상단: 상태, 날짜, 예약번호
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(theme, reservation.status),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _getStatusText(reservation.status),
                              style: theme.typo.body1.copyWith(
                                color: theme.color.onPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatDate(reservation.createdAt),
                                style: theme.typo.body2,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    '예약번호 ',
                                    style: theme.typo.subtitle1,
                                  ),
                                  Text(
                                    reservation.reservationNum,
                                    style: theme.typo.headline3.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.color.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 매장 정보
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                reservation.storeName,
                                style: theme.typo.headline2,
                              ),
                              const Spacer(),
                              Icon(Icons.access_time,
                                  size: 16, color: theme.color.subtext),
                              const SizedBox(width: 4),
                              Text(
                                '픽업시간: ${store?.openingTime ?? "00:00"}~${store?.closingTime ?? "00:00"}',
                                style: theme.typo.body2.copyWith(
                                  color: theme.color.subtext,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            store?.address ?? '주소 정보 없음',
                            style: theme.typo.body2.copyWith(
                              color: theme.color.subtext,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 120,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.color.secondary.withOpacity(0.3),
                              ),
                            ),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: InteractiveViewer(
                                    transformationController:
                                        _transformationController,
                                    boundaryMargin: EdgeInsets.zero,
                                    minScale: 1.0,
                                    maxScale: 4.0,
                                    constrained: true,
                                    panEnabled: true,
                                    scaleEnabled: true,
                                    child: Image.asset(
                                      'assets/images/mapImage.png',
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 8,
                                  bottom: 8,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color:
                                          theme.color.surface.withOpacity(0.8),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: IconButton(
                                      icon: Icon(
                                        Icons.zoom_in,
                                        color: theme.color.primary,
                                      ),
                                      onPressed: () {
                                        _transformationController.value =
                                            Matrix4.identity()
                                              ..scale(2.0)
                                              ..translate(-100.0, -50.0);
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 주문 상품 목록
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: theme.color.secondary.withOpacity(0.3),
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            dividerColor: Colors.transparent,
                            unselectedWidgetColor: theme.color.subtext,
                            colorScheme: ColorScheme.light(
                              primary: theme.color.subtext,
                            ),
                          ),
                          child: ExpansionTile(
                            tilePadding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            title: Text(
                              '${reservation.items[0].productName} 외 ${reservation.items.length - 1}개',
                              style: theme.typo.body1,
                            ),
                            children: reservation.items.map((item) {
                              final product = storeService
                                  .findProductByName(item.productName);
                              return Container(
                                margin:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color:
                                        theme.color.secondary.withOpacity(0.3),
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        color: theme.color.hintContainer,
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: product?.imageUrl != null
                                            ? Image.network(
                                                product!.imageUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error,
                                                    stackTrace) {
                                                  return Icon(Icons.fastfood,
                                                      color:
                                                          theme.color.subtext);
                                                },
                                              )
                                            : Icon(Icons.fastfood,
                                                color: theme.color.subtext),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(item.productName,
                                              style: theme.typo.body1),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${NumberFormat('#,###').format(item.price)}원',
                                            style: theme.typo.body2.copyWith(
                                              color: theme.color.subtext,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.color.primary
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${item.quantity}개',
                                        style: theme.typo.body1.copyWith(
                                          color: theme.color.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),
                      Divider(color: theme.color.hint.withOpacity(0.3)),
                      const SizedBox(height: 16),

                      // 총 결제금액
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('총 결제금액', style: theme.typo.headline4),
                          Text(
                            '${NumberFormat('#,###').format(reservation.totalAmount)}원',
                            style: theme.typo.headline4.copyWith(
                              color: theme.color.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 취소 버튼
                      if (reservation.status == 'pending')
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              // TODO: 취소 로직 구현
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.color.primary,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              '예약 취소',
                              style: theme.typo.subtitle1.copyWith(
                                color: theme.color.onPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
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

  Color _getStatusColor(AppTheme theme, String status) {
    switch (status) {
      case 'pending':
        return theme.color.primary;
      case 'ready':
        return Colors.green;
      case 'completed':
        return theme.color.hint;
      default:
        return theme.color.hint;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return '준비중';
      case 'ready':
        return '픽업대기';
      case 'completed':
        return '완료';
      default:
        return status;
    }
  }
}
