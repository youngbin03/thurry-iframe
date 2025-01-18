import 'package:Thurry/features/customer/models/reservation.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import 'package:intl/intl.dart';
import '../../../services/manager_reservation_service.dart';
import 'package:intl/intl.dart';
import 'package:collection/collection.dart';
import '../../../widgets/reservation_card.dart';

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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _setupNotifications();
  }

  Future<void> _setupNotifications() async {
    final managerReservationService =
        Provider.of<ManagerReservationService>(context, listen: false);

    managerReservationService.listenToNewReservations(
      widget.storeId,
      onNewReservation: (reservation) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '새로운 예약이 들어왔습니다: ${reservation.items.first.productName} 외 ${reservation.items.length - 1}개, ${reservation.totalAmount}원',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white,
                  ),
            ),
            backgroundColor: Theme.of(context).primaryColor,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: '확인하기',
              textColor: Colors.white,
              onPressed: () {
                _tabController.animateTo(0); // 대기중 탭으로 이동
              },
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    final managerReservationService =
        Provider.of<ManagerReservationService>(context, listen: false);
    managerReservationService.disposeReservationListener();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final managerReservationService =
        context.watch<ManagerReservationService>();

    return Scaffold(
      appBar: AppBar(
        title: Text('예약 관리', style: theme.typo.headline2),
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
            storeId: widget.storeId,
            status: 'pending',
          ),
          ReservationListTab(
            storeId: widget.storeId,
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
          return a.pickupTime.compareTo(b.pickupTime);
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
      return DateFormat('yyyy년 MM월 dd일').format(r.pickupTime);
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
                              DateFormat('yyyy-MM-dd').format(r.pickupTime);
                          final selectedDate =
                              DateFormat('yyyy-MM-dd').format(_selectedDate!);
                          return reservationDate == selectedDate;
                        }).toList();

                  if (filteredReservations.isEmpty) {
                    return Center(
                      child: Text(
                        _selectedDate == null
                            ? '등록된 예약이 없습니다.'
                            : '${DateFormat('yyyy년 MM월 dd일').format(_selectedDate!)}에\n등록된 예약이 없습니다.',
                        textAlign: TextAlign.center,
                        style: theme.typo.body1,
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

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                date,
                                style: theme.typo.headline4.copyWith(
                                  color: theme.color.primary,
                                  fontWeight: FontWeight.bold,
                                ),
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
