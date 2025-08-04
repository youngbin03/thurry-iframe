import 'dart:async';

import 'package:Thurry/core/services/firebase_auth_service.dart';
import 'package:Thurry/features/customer/models/cart_item.dart';
import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:Thurry/features/customer/services/payment_service.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/features/customer/services/store_service.dart';
import 'package:Thurry/services/theme_service.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;
import 'dart:io';
import 'package:firebase_database/firebase_database.dart';
import 'package:Thurry/widgets/notification.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../auth/views/login_view.dart';

class CustomerReciptView extends StatefulWidget {
  final List<CartItem> items;
  final int totalAmount;

  const CustomerReciptView({
    super.key,
    this.items = const [], // 기본값 추가
    this.totalAmount = 0, // 기본값 추가
  });

  @override
  State<CustomerReciptView> createState() => _CustomerReciptViewState();
}

class _CustomerReciptViewState extends State<CustomerReciptView> {
  late TransformationController _transformationController;
  StreamSubscription? _reservationSubscription;
  final FirebaseAuthService _authService = FirebaseAuthService();

  // 게스트 여부 확인
  bool get _isGuestMode => FirebaseAuth.instance.currentUser == null;

  // 로그인으로 이동
  void _navigateToLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginView()),
      (route) => false,
    );
  }

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController();
    if (!_isGuestMode) {
      _setupReservationListener();
    }
  }

  void _setupReservationListener() {
    final userId = _authService.getCurrentUserUid();
    if (userId == null) return;

    final reservationsRef =
        FirebaseDatabase.instance.ref().child('reservations');
    Map<String, String> previousStatuses = {};

    // 초기 상태 저장을 위한 리스너
    reservationsRef
        .orderByChild('userId')
        .equalTo(userId)
        .onChildAdded
        .listen((event) {
      final reservationData = event.snapshot.value as Map<dynamic, dynamic>;
      final status = reservationData['status'] as String;
      final reservationId = event.snapshot.key ?? '';
      previousStatuses[reservationId] = status;
    });

    // 상태 변경 감지 리스너
    _reservationSubscription = reservationsRef
        .orderByChild('userId')
        .equalTo(userId)
        .onChildChanged
        .listen((event) {
      final reservationData = event.snapshot.value as Map<dynamic, dynamic>;
      final newStatus = reservationData['status'] as String;
      final reservationId = event.snapshot.key ?? '';

      final previousStatus = previousStatuses[reservationId];
      previousStatuses[reservationId] = newStatus;

      if (previousStatus == 'pending' && newStatus == 'ready') {
        NotificationService.showLocalNotification(
          title: '주문하신 메뉴가 준비되었어요!',
          body: '${reservationData['storeName']}에서 픽업해주세요.',
        );
      }
      if (previousStatus == 'pending' && newStatus == 'rejected') {
        NotificationService.showLocalNotification(
          title: '주문이 거절되었어요!',
          body: '${reservationData['storeName']} 요청으로 거절되었어요.',
        );
      }
    });
  }

  @override
  void dispose() {
    _transformationController.dispose();
    _reservationSubscription?.cancel();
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 400;
        final horizontalPadding = isSmallScreen ? 12.0 : 16.0;

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text('예약 내역', style: theme.typo.headline1),
            backgroundColor: theme.color.surface,
          ),
          body: _isGuestMode
              ? _buildGuestView(theme)
              : _buildReservationView(theme, horizontalPadding, isSmallScreen),
        );
      },
    );
  }

  // 게스트 모드 화면
  Widget _buildGuestView(AppTheme theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 떠리 로고
            Container(
              width: 100,
              height: 100,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: theme.color.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(25),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: Image.asset(
                  'assets/images/ThurryLogo2.png',
                  width: 100,
                  height: 100,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.receipt_long_outlined,
                      size: 50,
                      color: theme.color.primary,
                    );
                  },
                ),
              ),
            ),

            Text(
              '로그인이 필요해요',
              style: theme.typo.headline1.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '예약 내역을 확인하려면\n로그인이 필요합니다',
              style: theme.typo.body1.copyWith(
                color: theme.color.subtext,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Container(
              width: 200,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.color.primary,
                    theme.color.primary.withOpacity(0.8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: theme.color.primary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _navigateToLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.login_rounded,
                      size: 24,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '로그인하기',
                      style: theme.typo.headline4.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 예약 내역 화면
  Widget _buildReservationView(
      AppTheme theme, double horizontalPadding, bool isSmallScreen) {
    final reservationService = ReservationService(
      context.read<FirebaseAuthService>(),
      context.read<StoreService>(),
    );
    final storeService = context.read<StoreService>();

    return StreamBuilder<List<Reservation>>(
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
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/no_reservation.png',
                  width: 100,
                  height: 100,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 16),
                Text(
                  '예약 내역이 없습니다',
                  style: theme.typo.subtitle2.copyWith(
                    color: theme.color.subtext,
                  ),
                ),
              ],
            ),
          );
        }

        // 최신순으로 정렬
        final sortedReservations = List<Reservation>.from(reservations)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return ListView.builder(
          padding: EdgeInsets.all(horizontalPadding),
          itemCount: sortedReservations.length,
          itemBuilder: (context, index) {
            final reservation = sortedReservations[index];
            final store = storeService.getStoreByName(reservation.storeName);

            return Card(
              margin: EdgeInsets.only(bottom: horizontalPadding),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: theme.color.secondary.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.all(isSmallScreen ? 16.0 : 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 상단: 상태, 날짜, 예약번호
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmallScreen ? 12 : 16,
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
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _formatDate(reservation.createdAt),
                              style: theme.typo.body2.copyWith(
                                color: theme.color.subtext,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '예약번호 ${reservation.reservationNum}',
                              style: theme.typo.headline2.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.color.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 매장 정보
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reservation.storeName,
                              style: theme.typo.headline2,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              store?.address ?? '주소 정보 없음',
                              style: theme.typo.body2.copyWith(
                                color: theme.color.subtext,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            const SizedBox(width: 16),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 전화하기, 지도보기, 영업시간 Wrap
                    Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              vertical: 16, horizontal: 16),
                          decoration: BoxDecoration(
                            color: theme.color.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.access_time,
                                      size: 18, color: theme.color.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    '픽업시간',
                                    style: theme.typo.body1.copyWith(
                                      color: theme.color.primary,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${store?.openingTime ?? "00:00"} ~ ${store?.closingTime ?? "00:00"}',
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
                    const SizedBox(height: 12),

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
                          initiallyExpanded: true,
                          tilePadding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          title: Text(
                            reservation.items.length > 1
                                ? '${reservation.items[0].productName} 외 ${reservation.items.length - 1}개'
                                : reservation.items[0].productName,
                            style: theme.typo.body1,
                          ),
                          children: reservation.items.map((item) {
                            final product = storeService
                                .findProductByName(item.productName);
                            return Container(
                              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: theme.color.secondary.withOpacity(0.3),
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
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Icon(Icons.fastfood,
                                                    color: theme.color.subtext);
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
                                      color:
                                          theme.color.primary.withOpacity(0.1),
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
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: Text(
                                  '예약 취소',
                                  style: theme.typo.headline2.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                content: Text(
                                  '정말로 예약을 취소하시겠습니까?',
                                  style: theme.typo.body1,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 8),
                                    ),
                                    child: Text(
                                      '아니오',
                                      style: theme.typo.body1.copyWith(
                                        color: theme.color.subtext,
                                      ),
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: theme.color.primary,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 8),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Text(
                                      '네, 취소합니다',
                                      style: theme.typo.body1.copyWith(
                                        color: theme.color.onPrimary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                                actionsPadding:
                                    const EdgeInsets.fromLTRB(8, 0, 16, 16),
                              ),
                            );

                            if (confirmed == true) {
                              try {
                                // 상태 확인
                                if (reservation.status != 'pending') {
                                  showCustomToast(
                                    context: context,
                                    message: '이미 픽업 대기 상태입니다. 취소할 수 없습니다.',
                                    theme: theme,
                                    isSuccess: false,
                                  );
                                  return;
                                }

                                // 결제 취소 (paymentKey 존재 시)
                                if (reservation.paymentKey != null &&
                                    reservation.paymentKey!.isNotEmpty) {
                                  await PaymentService.cancelPayment(
                                    paymentKey: reservation.paymentKey!,
                                    cancelReason: '고객이 예약을 취소함',
                                  );
                                }
                                // 예약 상태 업데이트
                                await reservationService
                                    .cancelReservation(reservation.id);

                                showCustomToast(
                                  context: context,
                                  message: '예약이 성공적으로 취소되었습니다.',
                                  theme: theme,
                                  isSuccess: true,
                                );
                              } catch (e) {
                                print('[예약 취소 오류] $e');
                                showCustomToast(
                                  context: context,
                                  message: '예약 취소 중 문제가 발생했습니다.',
                                  theme: theme,
                                  isSuccess: false,
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.color.primary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 0,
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
      case 'cancelled':
        return theme.color.onHintContainer;
      case 'rejected':
        return theme.color.tertiary;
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
      case 'cancelled':
        return '취소됨';
      case 'rejected':
        return '거절됨';
      default:
        return status;
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required AppTheme theme,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.color.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: theme.color.primary, size: 20),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.typo.body2.copyWith(
              color: theme.color.subtext,
            ),
          ),
        ],
      ),
    );
  }
}
