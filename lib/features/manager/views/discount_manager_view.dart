import 'package:Thurry/widgets/bottom_button.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../theme/foundation/app_theme.dart';
import '../../../services/theme_service.dart';
import '../../customer/models/store.dart';
import '../../customer/models/product.dart';
import 'dart:math' as math;
import 'dart:async';

class DiscountManagerView extends StatefulWidget {
  const DiscountManagerView({super.key});

  @override
  State<DiscountManagerView> createState() => DiscountManagerViewState();
}

class DiscountManagerViewState extends State<DiscountManagerView>
    with TickerProviderStateMixin {
  String? _storeId;
  bool _isLoading = false;
  Store? _store;
  List<Product> products = [];
  final Map<String, int> _dailyStocks = {};
  final Map<String, double> _dailyDiscountRates = {};
  bool _hasChanges = false;
  double _globalDiscountRate = 0.0;

  // 할인율 옵션 리스트 추가
  final List<double> _discountOptions = [
    0.0,
    0.1,
    0.2,
    0.3,
    0.4,
    0.5,
    0.6,
    0.7,
    0.8,
    0.9
  ];

  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  List<AnimationController> _controllers = [];

  // 애니메이션 관련 컨트롤러 추가
  late AnimationController _reorderAnimationController;

  // 이전 위치를 저장하기 위한 맵 추가
  final Map<String, double> _oldPositions = {};

  String? _lastModifiedProductId;

  Timer? _sortingTimer; // 정렬 타이머 추가
  List<Product> _displayProducts = []; // 표시용 제품 리스트 추가

  @override
  void initState() {
    super.initState();
    _reorderAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _initializeData();
  }

  @override
  void dispose() {
    _sortingTimer?.cancel(); // 타이머 정리
    _reorderAnimationController.dispose();
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initializeAnimationControllers() {
    // 기존 컨트롤러들 dispose
    for (var controller in _controllers) {
      controller.dispose();
    }

    // 새로운 컨트롤러 생성
    _controllers = List.generate(
      products.length,
      (index) => AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 400 + (index * 100)),
      ),
    );

    // 순차적으로 애니메이션 시작
    for (var controller in _controllers) {
      Future.delayed(
        const Duration(milliseconds: 100),
        () => controller.forward(),
      );
    }
  }

  Future<void> _initializeData() async {
    setState(() => _isLoading = true);
    await _loadStoreData();
    await _loadDailyDiscounts();
// Firebase에서 discountRate 가져오기
    if (_storeId != null) {
      final storeSnapshot =
          await FirebaseDatabase.instance.ref('stores/$_storeId').get();
      if (storeSnapshot.exists) {
        final storeData = storeSnapshot.value as Map<dynamic, dynamic>;
        final discountRate = storeData['discountRate'];

        if (discountRate != null) {
          setState(() {
            _globalDiscountRate = (discountRate is int)
                ? discountRate.toDouble() / 100 // int면 100으로 나누어 변환
                : discountRate as double; // 이미 double이면 그대로 사용
          });
        }
      }
    }
    // 초기 로드 시 정렬 적용
    setState(() {
      _displayProducts = List<Product>.from(products)
        ..sort((a, b) =>
            (_dailyStocks[b.id] ?? 0).compareTo(_dailyStocks[a.id] ?? 0));
      _isLoading = false;
    });
  }

  Future<void> _loadStoreData() async {
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userSnapshot = await FirebaseDatabase.instance
            .ref('users/${user.uid}/storeId')
            .get();

        if (userSnapshot.exists) {
          _storeId = userSnapshot.value as String;

          final storeSnapshot =
              await FirebaseDatabase.instance.ref('stores/$_storeId').get();

          if (storeSnapshot.exists) {
            final storeData = storeSnapshot.value as Map<dynamic, dynamic>;
            final menuSnapshot = await FirebaseDatabase.instance
                .ref('stores/$_storeId/menus')
                .get();

            List<Product> menuList = [];
            if (menuSnapshot.exists && menuSnapshot.value != null) {
              final menuData = menuSnapshot.value as Map<dynamic, dynamic>?;
              if (menuData != null) {
                menuData.forEach((key, value) {
                  // value가 Map인지 확인 후 처리
                  if (value is Map<dynamic, dynamic>) {
                    try {
                      menuList.add(Product.fromJson({
                        'id': key,
                        ...Map<String, dynamic>.from(value),
                      }));
                    } catch (e) {
                      print('메뉴 데이터 파싱 오류 (ID: $key): $e');
                    }
                  } else {
                    print('예상치 못한 메뉴 데이터 형식 (ID: $key): ${value.runtimeType}');
                  }
                });
              }
            }

            setState(() {
              _store = Store.fromJson(storeData);
              products = menuList;
              _initializeAnimationControllers(); // 애니메이션 컨트롤러 초기화
            });
          }
        } else {
          showCustomToast(
            context: context,
            message: '매장 정보를 찾을 수 없습니다.',
            theme: context.read<ThemeService>().theme,
            isSuccess: false,
          );
        }
      } else {
        showCustomToast(
          context: context,
          message: '로그인이 필요합니다.',
          theme: context.read<ThemeService>().theme,
          isSuccess: false,
        );
      }
    } catch (e) {
      showCustomToast(
        context: context,
        message: '메뉴 정보를 불러오는데 실패했습니다: $e',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadDailyDiscounts() async {
    try {
      if (_storeId == null) return;

      final today = DateFormat('yyyyMMdd').format(DateTime.now());
      final dailyDiscountsRef =
          FirebaseDatabase.instance.ref('dailyDiscounts/$_storeId/$today');
      final snapshot = await dailyDiscountsRef.get();

      setState(() {
        // 먼저 모든 제품의 기본값을 설정
        for (final product in products) {
          if (product.id.isNotEmpty) {
            _dailyStocks[product.id] = product.stock;
            _dailyDiscountRates[product.id] = 0.0;
          }
        }

        // Firebase에 저장된 데이터가 있다면 덮어쓰기
        if (snapshot.exists && snapshot.value != null) {
          final data = snapshot.value as Map<dynamic, dynamic>?;
          if (data != null) {
            data.forEach((menuId, value) {
              // value가 Map인지 확인 후 처리
              if (value is Map<dynamic, dynamic>) {
                _dailyStocks[menuId] = value['quantity'] ?? 0;
                _dailyDiscountRates[menuId] = value['discountedRate'] != null
                    ? (value['discountedRate'] is int
                        ? (value['discountedRate'] as num).toDouble()
                        : value['discountedRate'] as double)
                    : 0.0;
              } else {
                print(
                    '예상치 못한 할인 데이터 형식 (메뉴 ID: $menuId): ${value.runtimeType}');
              }
            });
          }
        }
      });
    } catch (e) {
      showCustomToast(
        context: context,
        message: '할인 정보를 불러오는데 실패했습니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  Future<void> _saveAllChanges() async {
    try {
      final today = DateFormat('yyyyMMdd').format(DateTime.now());
      final dailyDiscountUpdates = <String, dynamic>{};
      final dailyDiscountRef =
          FirebaseDatabase.instance.ref('dailyDiscounts/$_storeId/$today');

      if (_storeId == null) return;

      // 현재 저장된 데이터 가져오기
      final snapshot = await dailyDiscountRef.get();
      final existingMenuIds = snapshot.exists
          ? (snapshot.value as Map<dynamic, dynamic>)
              .keys
              .cast<String>()
              .toSet()
          : <String>{};

      // 현재 메뉴들 처리
      for (final product in products) {
        if (product.id.isEmpty) continue;

        final stock = _dailyStocks[product.id] ?? 0;

        if (stock == 0) {
          if (existingMenuIds.contains(product.id)) {
            dailyDiscountUpdates['$today/${product.id}'] = null;
          }
          continue;
        }

        final discountRate = _dailyDiscountRates[product.id] ?? 0.0;
        dailyDiscountUpdates['$today/${product.id}'] = {
          'discountedPrice': (product.price * (1 - discountRate)).round(),
          'discountedRate': discountRate,
          'quantity': stock,
          'menuName': product.name,
        };
      }

      if (dailyDiscountUpdates.isNotEmpty) {
        await FirebaseDatabase.instance
            .ref('dailyDiscounts/$_storeId')
            .update(dailyDiscountUpdates);

        // 저장 완료 후 정렬 적용
        setState(() {
          _hasChanges = false;
          _displayProducts = List<Product>.from(products)
            ..sort((a, b) =>
                (_dailyStocks[b.id] ?? 0).compareTo(_dailyStocks[a.id] ?? 0));
        });

        showCustomToast(
          context: context,
          message: '할인 정보가 저장되었습니다.',
          theme: context.read<ThemeService>().theme,
          isSuccess: true,
        );
      }
    } catch (e) {
      showCustomToast(
        context: context,
        message: '할인 정보 저장에 실패했습니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  void _handleChange() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  void _updateStock(String productId, int newStock) {
    setState(() {
      _dailyStocks[productId] = newStock;
      _lastModifiedProductId = productId;
      _handleChange();
    });
  }

  void _updateDiscountRate(String productId, double newRate) {
    setState(() {
      _dailyDiscountRates[productId] = newRate;
      _handleChange();
    });
  }

  // 전체 할인율을 설정하는 메서드 수정
  void _applyDiscountToAll(double rate) {
    setState(() {
      _globalDiscountRate = rate;
      for (final product in products) {
        _dailyDiscountRates[product.id] = rate;
      }
      _handleChange();
    });
  }

  // 전체 마감 메서드 추가
  void _closeAllMenus() {
    setState(() {
      for (final product in products) {
        _dailyStocks[product.id] = 0;
      }
      _handleChange();
    });
  }

  // 변경사항 되돌리기 메서드 추가
  Future<void> _resetChanges() async {
    setState(() => _isLoading = true);
    await _loadDailyDiscounts(); // 저장된 데이터 다시 불러오기
    setState(() {
      _hasChanges = false;
      _globalDiscountRate = 0.0;
      _isLoading = false;
    });
  }

  // 데이터 새로고침 메서드
  void refreshData() {
    _initializeData();
  }

  double? _getOldPosition(String productId) {
    return _oldPositions[productId];
  }

  Widget _buildMenuItem(Product product, AppTheme theme, double buttonWidth) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.color.secondary.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 메뉴 이미지
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: product.imageUrl,
                    width: 62,
                    height: 62,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: theme.color.hintContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.color.primary,
                          ),
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: theme.color.surface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.fastfood,
                        color: theme.color.hint,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // 메뉴 정보 및 설정
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 메뉴 이름과 가격을 한 줄에 표시
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              product.name,
                              style: theme.typo.body1.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                '₩${NumberFormat('#,###').format(product.price)}',
                                style: theme.typo.body2.copyWith(
                                  color: theme.color.subtext,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '₩${NumberFormat('#,###').format(product.price * (1 - (_dailyDiscountRates[product.id] ?? 0.0)))}',
                                style: theme.typo.body2.copyWith(
                                  color: theme.color.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 할인율과 재고 설정 UI 개선
                      Row(
                        children: [
                          // 할인율 설정 개선
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: theme.color.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: theme.color.secondary.withOpacity(0.3),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.color.hint.withOpacity(0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: DropdownButtonHideUnderline(
                                child: ButtonTheme(
                                  alignedDropdown: true,
                                  child: DropdownButton<double>(
                                    value:
                                        _dailyDiscountRates[product.id] ?? 0.0,
                                    isExpanded: true,
                                    icon: Transform.rotate(
                                      angle: -math.pi / 2,
                                      child: Icon(
                                        Icons.chevron_left_rounded,
                                        color: theme.color.primary,
                                        size: 24,
                                      ),
                                    ),
                                    dropdownColor: theme.color.surface,
                                    menuMaxHeight: 300,
                                    borderRadius: BorderRadius.circular(10),
                                    items: _discountOptions.map((double value) {
                                      final percentage = (value * 100).toInt();
                                      final isSmallScreen =
                                          MediaQuery.of(context).size.width <
                                              400;

                                      return DropdownMenuItem<double>(
                                        value: value,
                                        child: Row(
                                          children: [
                                            if (!isSmallScreen &&
                                                percentage > 0)
                                              Icon(
                                                Icons.discount,
                                                size: 18,
                                                color: theme.color.primary,
                                              ),
                                            if (!isSmallScreen &&
                                                percentage > 0)
                                              const SizedBox(width: 8),
                                            Text(
                                              percentage == 0
                                                  ? '할인없음'
                                                  : '$percentage%',
                                              style: theme.typo.body2.copyWith(
                                                color: percentage == 0
                                                    ? theme.color.subtext
                                                    : theme.color.text,
                                                fontWeight: percentage == 0
                                                    ? FontWeight.normal
                                                    : FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (double? newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          _dailyDiscountRates[product.id] =
                                              newValue;
                                          _handleChange();
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // 재고 설정 개선
                          Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: theme.color.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: theme.color.secondary.withOpacity(0.3),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.color.hint.withOpacity(0.05),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: (_dailyStocks[product.id] ?? 0) == 0
                                ? // 재고가 0일 때의 추가하기 버튼
                                InkWell(
                                    onTap: () {
                                      setState(() {
                                        _dailyStocks[product.id] = 1;
                                        // 처음 추가되는 메뉴인 경우 전체 할인율 적용
                                        if ((_dailyStocks[product.id] ?? 0) <=
                                                1 &&
                                            (_dailyDiscountRates[product.id] ??
                                                    0.0) ==
                                                0.0) {
                                          _dailyDiscountRates[product.id] =
                                              _globalDiscountRate;
                                        }
                                        _handleChange();
                                      });
                                    },
                                    child: Container(
                                      width: buttonWidth,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16),
                                      decoration: BoxDecoration(
                                        color: theme.color.primary
                                            .withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.add_circle_rounded,
                                            color: theme.color.primary,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '추가',
                                            style: theme.typo.body1.copyWith(
                                              color: theme.color.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : // 재고가 있을 때의 카운터
                                Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildStockButton(
                                        icon: Icons.remove_rounded,
                                        onPressed: () {
                                          final currentStock =
                                              _dailyStocks[product.id] ?? 0;
                                          if (currentStock > 0) {
                                            setState(() {
                                              _dailyStocks[product.id] =
                                                  currentStock - 1;
                                              _handleChange();
                                            });
                                          }
                                        },
                                        theme: theme,
                                      ),
                                      Container(
                                        width: 40,
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${_dailyStocks[product.id] ?? 0}',
                                          style: theme.typo.subtitle2.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      _buildStockButton(
                                        icon: Icons.add_rounded,
                                        onPressed: () {
                                          final currentStock =
                                              _dailyStocks[product.id] ?? 0;
                                          setState(
                                            () {
                                              _dailyStocks[product.id] =
                                                  currentStock + 1;
                                              _handleChange();
                                            },
                                          );
                                        },
                                        theme: theme,
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStockButton({
    required IconData icon,
    required VoidCallback onPressed,
    required AppTheme theme,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 40,
          height: 44,
          decoration: BoxDecoration(
            border: Border.all(
              color: theme.color.secondary.withOpacity(0.2),
              width: 0.5,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: theme.color.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedList() {
    if (_displayProducts.isEmpty) {
      _displayProducts = List<Product>.from(products);
    }

    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(
            height: (_displayProducts.length * 120.0) + 80,
            child: Stack(
              alignment: Alignment.topCenter,
              children: _displayProducts.asMap().entries.map((entry) {
                final index = entry.key;
                final product = entry.value;
                final yPosition = index * 120.0;

                return AnimatedPositioned(
                  key: ValueKey(product.id),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  top: yPosition,
                  left: 0,
                  right: 0,
                  child: _buildMenuItem(
                    product,
                    context.watch<ThemeService>().theme,
                    MediaQuery.of(context).size.width < 360 ? 80.0 : 120.0,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;
    final buttonWidth = MediaQuery.of(context).size.width < 360 ? 80.0 : 120.0;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false, // 뒤로가기 버튼 제거
        title: Text('할인 메뉴관리', style: theme.typo.headline1),
        backgroundColor: Colors.white,
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: _storeId != null
            ? FirebaseDatabase.instance
                .ref(
                    'dailyDiscounts/$_storeId/${DateFormat('yyyyMMdd').format(DateTime.now())}')
                .onValue
            : null,
        builder: (context, snapshot) {
          // 스냅샷이 있고 변경사항이 없을 때만 데이터 업데이트
          if (snapshot.hasData && !_hasChanges) {
            final dailyDiscountData =
                snapshot.data!.snapshot.value as Map<dynamic, dynamic>?;

            // 모든 메뉴의 재고를 우선 0으로 초기화
            for (final product in products) {
              _dailyStocks[product.id] = 0;
              _dailyDiscountRates[product.id] = 0.0;
            }

            // dailyDiscounts에 있는 메뉴들의 재고와 할인율 업데이트
            if (dailyDiscountData != null) {
              dailyDiscountData.forEach((menuId, value) {
                final menuData = value as Map<dynamic, dynamic>;
                final menuName = menuData['menuName'] as String;

                final product = products.firstWhere(
                  (p) => p.name == menuName,
                  orElse: () => Product(
                    id: '',
                    name: '',
                    price: 0,
                    imageUrl: '',
                    stock: 0,
                    description: '',
                  ),
                );

                if (product.id.isNotEmpty) {
                  _dailyStocks[product.id] = menuData['quantity'] as int;
                  _dailyDiscountRates[product.id] =
                      (menuData['discountedRate'] ?? 0.0).toDouble();
                }
              });
            }

            // 초기 로드 시에만 _displayProducts 업데이트
            if (_displayProducts.isEmpty) {
              _displayProducts = List<Product>.from(products)
                ..sort((a, b) => (_dailyStocks[b.id] ?? 0)
                    .compareTo(_dailyStocks[a.id] ?? 0));
            }
          }

          return _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.color.surface,
                        border: Border(
                          bottom: BorderSide(
                            color: theme.color.secondary.withOpacity(0.2),
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              // 전체 메뉴 마감하기 버튼
                              Expanded(
                                child: SizedBox(
                                  height: 40,
                                  child: TextButton(
                                    onPressed: _closeAllMenus,
                                    style: TextButton.styleFrom(
                                      backgroundColor:
                                          theme.color.primary.withOpacity(0.1),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        side: BorderSide(
                                          color: theme.color.primary,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.access_time_filled_rounded,
                                          size: 20,
                                          color: theme.color.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '전체 메뉴 마감하기',
                                          style: theme.typo.body1.copyWith(
                                            color: theme.color.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (_hasChanges) const SizedBox(width: 12),
                              // 되돌리기 버튼
                              if (_hasChanges)
                                SizedBox(
                                  height: 40,
                                  child: TextButton(
                                    onPressed: _resetChanges,
                                    style: TextButton.styleFrom(
                                      backgroundColor:
                                          theme.color.primary.withOpacity(0.1),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        side: BorderSide(
                                          color: theme.color.primary,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.restore_rounded,
                                          size: 20,
                                          color: theme.color.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '되돌리기',
                                          style: theme.typo.body1.copyWith(
                                            color: theme.color.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // 기존의 전체 메뉴 할인율 설정 부분
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: theme.color.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: theme.color.secondary,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '전체 메뉴 할인율 설정',
                                    style: theme.typo.subtitle2.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.color.primary,
                                    ),
                                  ),
                                ),
                                Container(
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: theme.color.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: theme.color.secondary,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: ButtonTheme(
                                      alignedDropdown: true,
                                      child: DropdownButton<double>(
                                        value: _globalDiscountRate,
                                        icon: Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: theme.color.primary,
                                          size: 22,
                                        ),
                                        menuMaxHeight: 300,
                                        borderRadius: BorderRadius.circular(10),
                                        items: _discountOptions
                                            .map((double value) {
                                          final percentage =
                                              (value * 100).toInt();
                                          return DropdownMenuItem<double>(
                                            value: value,
                                            child: Text(
                                              percentage == 0
                                                  ? '할인없음'
                                                  : '$percentage%',
                                              style: theme.typo.body1.copyWith(
                                                color: percentage == 0
                                                    ? theme.color.subtext
                                                    : theme.color.primary,
                                                fontWeight: percentage == 0
                                                    ? FontWeight.normal
                                                    : FontWeight.bold,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (double? newValue) {
                                          if (newValue != null) {
                                            _applyDiscountToAll(newValue);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: products.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.restaurant_menu,
                                      size: 64, color: theme.color.hint),
                                  const SizedBox(height: 16),
                                  Text(
                                    '등록된 메뉴가 없습니다',
                                    style: theme.typo.body1.copyWith(
                                      color: theme.color.hint,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Align(
                              alignment: Alignment.topCenter,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 100),
                                child: _buildAnimatedList(),
                              ),
                            ),
                    ),
                  ],
                );
        },
      ),
      bottomNavigationBar: _hasChanges
          ? BottomButton(
              text: '모든 변경사항 저장',
              onPressed: _saveAllChanges,
              bottomPadding: 10,
            )
          : null,
    );
  }
}
