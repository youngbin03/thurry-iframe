import 'dart:async';

import 'package:Thurry/core/services/auth_service.dart';
import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/widgets/notification.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import 'package:intl/intl.dart';
import '../../../services/manager_reservation_service.dart';
import 'package:intl/intl.dart';
import 'package:collection/collection.dart';
import '../../../widgets/reservation_card.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ManagerReceiptView extends StatefulWidget {
  final String storeId;

  const ManagerReceiptView({
    Key? key,
    required this.storeId,
  }) : super(key: key);

  @override
  State<ManagerReceiptView> createState() => _ManagerReceiptViewState();
}

class _ManagerReceiptViewState extends State<ManagerReceiptView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  StreamSubscription? _reservationSubscription;
  final _authService = AuthService();
  String? _currentStoreId;
  Timer? _autoRejectTimer;
  String? _storeClosingTime;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _getCurrentStoreId();
    _setupAutoRejectTimer();
  }

  void _setupAutoRejectTimer() {
    // 1분마다 체크
    _autoRejectTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (_currentStoreId != null && _storeClosingTime != null) {
        final managerReservationService =
            Provider.of<ManagerReservationService>(context, listen: false);
        managerReservationService.autoRejectPendingReservations(
          _currentStoreId!,
          _storeClosingTime!,
        );
      }
    });
  }

  Future<void> _getCurrentStoreId() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      print('DEBUG: 현재 사용자 ID를 찾을 수 없음');
      return;
    }
    print('DEBUG: 현재 사용자 ID: $userId');

    try {
      final storesRef = FirebaseDatabase.instance.ref().child('stores');
      final storesSnapshot = await storesRef.get();

      if (!storesSnapshot.exists) {
        print('DEBUG: stores 데이터가 없음');
        return;
      }

      // stores의 모든 매장을 순회하며 ownerId 또는 staffs에 현재 사용자 ID가 있는지 확인
      final stores = storesSnapshot.value as Map;
      String? foundStoreId;
      String? closingTime;

      stores.forEach((storeKey, value) {
        if (value is Map) {
          print('DEBUG: 매장 확인 - Key: $storeKey, Name: ${value['name']}');

          // ownerId 확인
          if (value['ownerId'] == userId) {
            foundStoreId = storeKey; // Firebase 키값 사용
            closingTime = value['closingTime'] as String?;
            print('DEBUG: 매장 소유자로 발견! ID: $foundStoreId');
            return;
          }

          // staffs 확인 (List 또는 Map 형태 모두 처리)
          final staffsData = value['staffs'];
          if (staffsData != null) {
            print(
                'DEBUG: staffs 데이터 타입: ${staffsData.runtimeType}, 값: $staffsData');

            bool isStaff = false;
            if (staffsData is List) {
              final staffs = staffsData
                  .cast<String?>()
                  .where((s) => s != null)
                  .cast<String>()
                  .toList();
              print('DEBUG: List 형태 staffs 확인 결과: ${staffs.contains(userId)}');
              isStaff = staffs.contains(userId);
            } else if (staffsData is Map) {
              print(
                  'DEBUG: Map 형태 staffs 확인 결과: ${staffsData.values.contains(userId)}');
              isStaff = staffsData.values.contains(userId);
            }

            if (isStaff) {
              foundStoreId = storeKey; // Firebase 키값 사용
              closingTime = value['closingTime'] as String?;
              print('DEBUG: 직원으로 매장 발견! ID: $foundStoreId');
              return;
            }
          }
        }
      });

      if (foundStoreId != null) {
        setState(() {
          _currentStoreId = foundStoreId;
          _storeClosingTime = closingTime;
        });
        print('DEBUG: 현재 매장 ID 설정됨: $_currentStoreId');
        _setupReservationListener();
      } else {
        print('DEBUG: 사용자가 속한 매장을 찾을 수 없음');
      }
    } catch (e) {
      print('DEBUG: 매장 조회 중 에러 발생: $e');
      throw e;
    }
  }

  void _setupReservationListener() {
    if (_currentStoreId == null) {
      print('DEBUG: 매장 ID가 없어 리스너 설정 실패');
      return;
    }

    try {
      final reservationsRef =
          FirebaseDatabase.instance.ref().child('reservations');
      //print('DEBUG: 예약 리스너 설정 시작: $_currentStoreId');

      _reservationSubscription = reservationsRef
          .orderByChild('storeId')
          .equalTo(_currentStoreId)
          .onChildAdded
          .listen((event) {
        if (!event.snapshot.exists) return;

        final reservationData = event.snapshot.value as Map<dynamic, dynamic>;
        final createdAt =
            DateTime.parse(reservationData['createdAt'] as String);

        if (DateTime.now().difference(createdAt).inMinutes <= 1) {
          final items = (reservationData['items'] as List?)
                  ?.cast<Map<dynamic, dynamic>>() ??
              [];
          if (items.isEmpty) return;

          String notificationBody;
          if (items.length == 1) {
            final item = items[0];
            final productName = item['productName'] as String;
            final quantity = item['quantity'] as int;
            notificationBody = '$productName ${quantity}개';
          } else {
            final firstItem = items[0]['productName'] as String;
            notificationBody = '$firstItem 외 ${items.length - 1}개';
          }

          print(
              'DEBUG: 새 예약 감지 - ${reservationData['id']} - $notificationBody');
          NotificationService.showLocalNotification(
            title: '떠리 주문',
            body: notificationBody + ' 예약이 들어왔어요',
          );
        }
      }, onError: (error) {
        print('DEBUG: 리스너 에러: $error');
      });
    } catch (e) {
      print('DEBUG: 리스너 설정 에러: $e');
    }
  }

  @override
  void dispose() {
    //print('DEBUG: 리스너 해제');
    _autoRejectTimer?.cancel();
    _reservationSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final managerReservationService =
        context.watch<ManagerReservationService>();

    // _currentStoreId가 null이면 로딩 표시
    if (_currentStoreId == null) {
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('예약 관리', style: theme.typo.headline1),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: theme.color.primary,
              ),
              const SizedBox(height: 16),
              Text(
                '매장 정보를 불러오는 중...',
                style: theme.typo.body1.copyWith(
                  color: theme.color.subtext,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('예약 관리', style: theme.typo.headline1),
        bottom: TabBar(
          controller: _tabController,
          labelStyle: theme.typo.subtitle1,
          unselectedLabelStyle: theme.typo.subtitle1,
          labelColor: theme.color.primary,
          unselectedLabelColor: theme.color.hint,
          indicatorColor: theme.color.primary,
          indicatorWeight: 1.5,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: theme.color.hint.withOpacity(0.1),
          tabs: const [
            Tab(text: '대기중'),
            Tab(text: '수락됨'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          ReservationListTab(
            storeId: _currentStoreId!, // widget.storeId 대신 _currentStoreId 사용
            status: 'pending',
          ),
          ReservationListTab(
            storeId: _currentStoreId!, // widget.storeId 대신 _currentStoreId 사용
            status: 'ready',
          ),
        ],
      ),
    );
  }
}

class ReservationListTab extends StatefulWidget {
  final String storeId;
  final String status;

  const ReservationListTab({
    Key? key,
    required this.storeId,
    required this.status,
  }) : super(key: key);

  @override
  State<ReservationListTab> createState() => _ReservationListTabState();
}

class _ReservationListTabState extends State<ReservationListTab>
    with AutomaticKeepAliveClientMixin {
  String _sortBy = 'time';
  DateTime? _selectedDate;

  void _sortReservations(List<Reservation> reservations) {
    reservations.sort((a, b) {
      if (a.status == 'completed' && b.status != 'completed') return 1;
      if (a.status != 'completed' && b.status == 'completed') return -1;

      switch (_sortBy) {
        case 'time':
          return a.createdAt.compareTo(b.createdAt);
        case 'price_high':
          return b.totalAmount.compareTo(a.totalAmount);
        case 'price_low':
          return a.totalAmount.compareTo(b.totalAmount);
        case 'quantity_high':
          int aTotal = a.items.fold(0, (sum, item) => sum + item.quantity);
          int bTotal = b.items.fold(0, (sum, item) => sum + item.quantity);
          return bTotal.compareTo(aTotal);
        case 'quantity_low':
          int aTotal = a.items.fold(0, (sum, item) => sum + item.quantity);
          int bTotal = b.items.fold(0, (sum, item) => sum + item.quantity);
          return aTotal.compareTo(bTotal);
        default:
          return 0;
      }
    });
  }

  Future<void> _selectDate(BuildContext context, AppTheme theme) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      locale: const Locale('ko', 'KR'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: theme.color.primary,
              onPrimary: theme.color.onPrimary,
              surface: theme.color.surface,
              onSurface: theme.color.text,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  bool get wantKeepAlive => true;

  Map<String, List<Reservation>> _groupReservationsByDate(
      List<Reservation> reservations) {
    return groupBy(reservations, (Reservation r) {
      return DateFormat('yyyy년 MM월 dd일').format(r.createdAt);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = context.watch<ThemeService>().theme;
    final managerReservationService =
        context.watch<ManagerReservationService>();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (widget.status == 'ready') ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _selectDate(context, theme),
                      icon: Icon(
                        Icons.calendar_today,
                        color: theme.color.primary,
                        size: 20,
                      ),
                      label: Text(
                        _selectedDate == null
                            ? '날짜 선택'
                            : DateFormat('yyyy년 MM월 dd일')
                                .format(_selectedDate!),
                        style: theme.typo.body1.copyWith(
                          color: theme.color.primary,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: theme.color.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  if (_selectedDate != null) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() => _selectedDate = null),
                      icon: Icon(
                        Icons.close,
                        color: theme.color.subtext,
                      ),
                      tooltip: '날짜 선택 초기화',
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (widget.status == 'pending') ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _SortButton(
                      label: '예약시간순',
                      isSelected: _sortBy == 'time',
                      onTap: () => setState(() => _sortBy = 'time'),
                      theme: theme,
                    ),
                    const SizedBox(width: 8),
                    _SortButton(
                      label: '가격 높은순',
                      isSelected: _sortBy == 'price_high',
                      onTap: () => setState(() => _sortBy = 'price_high'),
                      theme: theme,
                    ),
                    const SizedBox(width: 8),
                    _SortButton(
                      label: '수량 많은순',
                      isSelected: _sortBy == 'quantity_high',
                      onTap: () => setState(() => _sortBy = 'quantity_high'),
                      theme: theme,
                    ),
                    const SizedBox(width: 8),
                    _SortButton(
                      label: '수량 적은순',
                      isSelected: _sortBy == 'quantity_low',
                      onTap: () => setState(() => _sortBy = 'quantity_low'),
                      theme: theme,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            Expanded(
              child: StreamBuilder<List<Reservation>>(
                stream: widget.status == 'ready'
                    ? managerReservationService.getStoreReservationsByStatuses(
                        widget.storeId,
                        ['ready', 'completed'],
                      )
                    : managerReservationService.getStoreReservationsByStatus(
                        widget.storeId,
                        widget.status,
                      ),
                builder: (context, snapshot) {
                  print(
                      'DEBUG: ReservationListTab - storeId: ${widget.storeId}, status: ${widget.status}');

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('에러가 발생했습니다: ${snapshot.error}'));
                  }

                  final reservations = snapshot.data ?? [];
                  _sortReservations(reservations);

                  final filteredReservations = _selectedDate == null
                      ? reservations
                      : reservations.where((r) {
                          final reservationDate =
                              DateFormat('yyyy-MM-dd').format(r.createdAt);
                          final selectedDate =
                              DateFormat('yyyy-MM-dd').format(_selectedDate!);
                          return reservationDate == selectedDate;
                        }).toList();

                  if (filteredReservations.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/images/scon_no.png',
                            width: 150,
                            height: 150,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            _selectedDate == null
                                ? '등록된 예약이 없습니다.'
                                : '${DateFormat('yyyy년 MM월 dd일').format(_selectedDate!)}에\n등록된 예약이 없습니다.',
                            textAlign: TextAlign.center,
                            style: theme.typo.body1,
                          ),
                        ],
                      ),
                    );
                  }

                  if (widget.status == 'ready') {
                    final groupedReservations =
                        _groupReservationsByDate(filteredReservations);
                    final sortedDates = groupedReservations.keys.toList()
                      ..sort((a, b) => DateFormat('yyyy년 MM월 dd일')
                          .parse(b)
                          .compareTo(DateFormat('yyyy년 MM월 dd일').parse(a)));

                    return ListView.builder(
                      itemCount: sortedDates.length,
                      itemBuilder: (context, index) {
                        final date = sortedDates[index];
                        final dateReservations = groupedReservations[date]!;

                        // 해당 날짜의 총 판매금액 계산
                        final dailyTotal = dateReservations
                            .where((r) => r.status == 'completed')
                            .fold<int>(
                                0,
                                (sum, reservation) =>
                                    sum + reservation.totalAmount);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    date,
                                    style: theme.typo.headline4.copyWith(
                                      color: theme.color.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (dailyTotal > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.color.primary
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: theme.color.primary
                                              .withOpacity(0.3),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.monetization_on_outlined,
                                            size: 16,
                                            color: theme.color.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '총 ${NumberFormat('#,###').format(dailyTotal)}원',
                                            style: theme.typo.body2.copyWith(
                                              color: theme.color.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            ...dateReservations.map((reservation) =>
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 400),
                                  switchInCurve: Curves.easeOutQuart,
                                  switchOutCurve: Curves.easeInQuart,
                                  transitionBuilder: (Widget child,
                                      Animation<double> animation) {
                                    return FadeTransition(
                                      opacity: CurvedAnimation(
                                        parent: animation,
                                        curve: Interval(0.0, 1.0),
                                      ),
                                      child: SlideTransition(
                                        position: animation.drive(
                                          Tween<Offset>(
                                            begin: Offset(
                                                0.0,
                                                animation.status ==
                                                        AnimationStatus.reverse
                                                    ? -0.15
                                                    : 0.15),
                                            end: Offset.zero,
                                          ).chain(CurveTween(
                                              curve: Curves.easeInOut)),
                                        ),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: ReservationCard(
                                    key: ValueKey(reservation.id),
                                    reservation: reservation,
                                    status: widget.status,
                                    theme: theme,
                                    managerReservationService:
                                        managerReservationService,
                                    parentContext: context,
                                  ),
                                )),
                          ],
                        );
                      },
                    );
                  }

                  return ListView.builder(
                    itemCount: filteredReservations.length,
                    itemBuilder: (context, index) {
                      final reservation = filteredReservations[index];
                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        switchInCurve: Curves.easeOutQuart,
                        switchOutCurve: Curves.easeInQuart,
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: CurvedAnimation(
                              parent: animation,
                              curve: Interval(0.0, 1.0),
                            ),
                            child: SlideTransition(
                              position: animation.drive(
                                Tween<Offset>(
                                  begin: Offset(
                                      0.0,
                                      animation.status ==
                                              AnimationStatus.reverse
                                          ? -0.15
                                          : 0.15),
                                  end: Offset.zero,
                                ).chain(CurveTween(curve: Curves.easeInOut)),
                              ),
                              child: child,
                            ),
                          );
                        },
                        child: ReservationCard(
                          key: ValueKey(reservation.id),
                          reservation: reservation,
                          status: widget.status,
                          theme: theme,
                          managerReservationService: managerReservationService,
                          parentContext: context,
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
    );
  }
}

class _SortButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final AppTheme theme;

  const _SortButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.color.primary.withOpacity(0.1)
              : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? theme.color.primary
                : theme.color.subtext.withOpacity(0.3),
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: theme.typo.body1.copyWith(
            color: isSelected ? theme.color.primary : theme.color.subtext,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
