import 'package:Thurry/core/services/firebase_storage_service.dart';
import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/features/customer/services/store_service.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/bottom_button.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import '../../customer/models/product.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../manager/views/manager_setting_view.dart';

class StoreManagerView extends StatefulWidget {
  final String storeName;

  const StoreManagerView({
    super.key,
    required this.storeName,
  });

  @override
  State<StoreManagerView> createState() => _StoreManagerViewState();
}

class _StoreManagerViewState extends State<StoreManagerView> {
  String? _storeId;
  bool _isLoading = false;
  bool _isBasicInfoEditing = false;
  Store? _store;
  List<Product> products = [];
  final _formKey = GlobalKey<FormState>();

  // 기본 정보 컨트롤러
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _openingTimeController = TextEditingController();
  final _closingTimeController = TextEditingController();
  final _discountRateController = TextEditingController();

  // 메뉴 관련 컨트롤러
  final _menuNameController = TextEditingController();
  final _menuPriceController = TextEditingController();
  final _menuDescriptionController = TextEditingController();

  List<String> storeImages = [];

  // 초기값 저장을 위한 변수들 추가
  String _initialName = '';
  String _initialAddress = '';
  String _initialOpeningTime = '';
  String _initialClosingTime = '';
  String _initialDiscountRate = '';
  List<String> _initialImages = [];
  bool _hasChanges = false;
  bool _isInitialized = false; // 초기화 상태 추가

  // 마감시간과 할인율을 드롭다운으로 구현하기 위한 변수들
  String? _selectedDiscountRate;

  // 00:00부터 24:00까지 30분 간격으로 시간 옵션 생성
  final List<String> _openingTimes = [
    ...List<String>.generate(48, (index) {
      int hour = index ~/ 2;
      int minute = (index % 2) * 30;
      return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    }),
    '24:00',
  ];

  // 마감 시간은 새벽 시간대(00:00~04:00)도 포함
  final List<String> _closingTimes = [
    ...List<String>.generate(56, (index) {
      int hour = index ~/ 2;
      int minute = (index % 2) * 30;
      if (hour >= 24) {
        hour = hour - 24; // 24시 이후는 0시부터 시작
      }
      return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    }),
    '24:00',
  ];

  // 할인율 옵션: 0%부터 90%까지 10% 단위로 생성 (총 10개 옵션)
  final List<String> _discountRateOptions =
      List<String>.generate(10, (index) => '${index * 10}');

  @override
  void initState() {
    super.initState();
    _loadStoreData();
    // 초기 이미지 목록 저장
    _initialImages = [];
    // 컨트롤러들의 리스너 추가
    _nameController.addListener(_checkChanges);
    _addressController.addListener(_checkChanges);
    _openingTimeController.addListener(_checkChanges);
    _closingTimeController.addListener(_checkChanges);
    _discountRateController.addListener(_checkChanges);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStoreData().then((_) {
        // 초기값 설정
        setState(() {
          _selectedDiscountRate = _discountRateController.text;
        });
      });
    });
  }

  // 변경사항 체크 함수
  void _checkChanges() {
    final hasTextChanges = _nameController.text != _initialName ||
        _addressController.text != _initialAddress ||
        _openingTimeController.text != _initialOpeningTime ||
        _closingTimeController.text != _initialClosingTime ||
        _discountRateController.text != _initialDiscountRate;

    final hasImageChanges = !listEquals(storeImages, _initialImages);

    setState(() {
      _hasChanges = hasTextChanges || hasImageChanges;
    });
  }

  Future<void> _navigateToSettings() async {
    final storeService = context.read<StoreService>();
    final storeId = await storeService
        .getStoreIdByUserId(FirebaseAuth.instance.currentUser!.uid);

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ManagerSettingView(
          storeId: storeId ?? '',
        ),
        fullscreenDialog: true, // 모달 형태로 전환
      ),
    );
  }

  Future<void> _loadStoreData() async {
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final storeService = context.read<StoreService>();

        final storeId = await storeService.getStoreIdByUserId(user.uid);

        if (storeId != null) {
          _storeId = storeId;
          final snapshot =
              await FirebaseDatabase.instance.ref('stores/$storeId').get();

          if (snapshot.exists && snapshot.value != null) {
            final storeData = snapshot.value as Map<dynamic, dynamic>?;
            if (storeData != null) {
              setState(() {
                _store = Store.fromJson(storeData);
                _nameController.text = _store?.name ?? '';
                _addressController.text = _store?.address ?? '';
                _openingTimeController.text = _store?.openingTime ?? '';
                _closingTimeController.text = _store?.closingTime ?? '';
                _discountRateController.text =
                    storeData['discountRate']?.toString() ?? '0';

                // imageUrls 필드에서 이미지 URL 가져오기
                if (storeData['imageUrls'] != null) {
                  try {
                    storeImages = List<String>.from(
                        storeData['imageUrls'] as List<dynamic>);
                  } catch (e) {
                    print('이미지 URL 파싱 오류: $e');
                    storeImages = [];
                  }
                } else {
                  storeImages = [];
                }

                products = _store?.products ?? [];

                // 초기값 저장
                _initialName = _nameController.text;
                _initialAddress = _addressController.text;
                _initialOpeningTime = _openingTimeController.text;
                _initialClosingTime = _closingTimeController.text;
                _initialDiscountRate = _discountRateController.text;
                _initialImages = List<String>.from(storeImages);

                _isInitialized = true; // 초기화 완료 표시
                _hasChanges = false; // 변경사항 초기화
              });
            }
          }
        }
      }
    } catch (e) {
      print('매장 데이터 로딩 실패: $e');
      showCustomToast(
        context: context,
        message: '매장 정보를 불러오는데 실패했습니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // 새로고침 메서드 추가
  Future<void> _refreshStoreData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final storeService = context.read<StoreService>();

        final storeId = await storeService.getStoreIdByUserId(user.uid);

        if (storeId != null) {
          _storeId = storeId;
          final snapshot =
              await FirebaseDatabase.instance.ref('stores/$storeId').get();

          if (snapshot.exists) {
            final storeData = snapshot.value as Map<dynamic, dynamic>;
            setState(() {
              _store = Store.fromJson(storeData);
              _nameController.text = _store?.name ?? '';
              _addressController.text = _store?.address ?? '';
              _openingTimeController.text = _store?.openingTime ?? '';
              _closingTimeController.text = _store?.closingTime ?? '';
              _discountRateController.text =
                  storeData['discountRate']?.toString() ?? '0';

              // imageUrls 필드에서 이미지 URL 가져오기
              if (storeData['imageUrls'] != null) {
                storeImages =
                    List<String>.from(storeData['imageUrls'] as List<dynamic>);
              } else {
                storeImages = [];
              }

              products = _store?.products ?? [];

              // 초기값 저장
              _initialName = _nameController.text;
              _initialAddress = _addressController.text;
              _initialOpeningTime = _openingTimeController.text;
              _initialClosingTime = _closingTimeController.text;
              _initialDiscountRate = _discountRateController.text;
              _initialImages = List<String>.from(storeImages);

              _isInitialized = true; // 초기화 완료 표시
              _hasChanges = false; // 변경사항 초기화
            });

            // 새로고침 성공 메시지
            showCustomToast(
              context: context,
              message: '매장 정보가 새로고침되었습니다.',
              theme: context.read<ThemeService>().theme,
              isSuccess: true,
            );
          }
        }
      }
    } catch (e) {
      print('매장 데이터 새로고침 실패: $e');
      showCustomToast(
        context: context,
        message: '새로고침에 실패했습니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        storeImages.add(image.path);
        _checkChanges(); // 이미지 추가 후 변경사항 체크
      });
    }
  }

  Future<void> _removeImage(String imageUrl) async {
    try {
      setState(() => _isLoading = true);

      // Firebase Storage에서 이미지 삭제
      if (imageUrl.startsWith('http')) {
        try {
          final uri = Uri.parse(imageUrl);
          final path = uri.path;
          final startIndex = path.indexOf('/o/') + 3;
          final endIndex = path.indexOf('?');
          final storagePath =
              Uri.decodeFull(path.substring(startIndex, endIndex));

          final storage = FirebaseStorage.instance;
          await storage.ref(storagePath).delete();
        } catch (e) {
          print('Storage 이미지 삭제 실패: $e');
        }
      }

      // Realtime Database에서 이미지 URL 삭제
      final updatedImageUrls =
          storeImages.where((url) => url != imageUrl).toList();
      await FirebaseDatabase.instance
          .ref('stores/$_storeId/imageUrls')
          .set(updatedImageUrls);

      setState(() {
        storeImages = updatedImageUrls;
        _checkChanges(); // 이미지 삭제 후 변경사항 체크
      });

      showCustomToast(
        context: context,
        message: '이미지가 삭제되었습니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: true,
      );
    } catch (e) {
      print('이미지 삭제 실패: $e');
      showCustomToast(
        context: context,
        message: '이미지 삭제에 실패했습니다',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(), // 화면 터치시 키보드 숨김
      child: Consumer<StoreService>(
        builder: (context, storeService, child) {
          final theme = context.watch<ThemeService>().theme;

          return Stack(
            children: [
              Scaffold(
                appBar: AppBar(
                  automaticallyImplyLeading: false,
                  title: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text('매장정보', style: theme.typo.headline1),
                  ),
                  actions: [
                    IconButton(
                      padding: const EdgeInsets.only(right: 16),
                      icon: Icon(Icons.settings, color: theme.color.primary),
                      onPressed: _navigateToSettings,
                    ),
                  ],
                ),
                body: RefreshIndicator(
                  onRefresh: _refreshStoreData,
                  color: theme.color.primary,
                  backgroundColor: theme.color.surface,
                  child: Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      physics:
                          const AlwaysScrollableScrollPhysics(), // 스크롤 가능하도록 설정
                      padding: EdgeInsets.only(
                        top: 12,
                        bottom: MediaQuery.of(context).padding.bottom + 100,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildImageManager(theme),
                          const SizedBox(height: 16),
                          _buildBasicInfo(theme),
                          const SizedBox(height: 16),
                          _buildMenuManager(theme),
                        ],
                      ),
                    ),
                  ),
                ),
                floatingActionButtonLocation:
                    FloatingActionButtonLocation.centerDocked,
                floatingActionButton: (_isInitialized && _hasChanges)
                    ? BottomButton(
                        text: '저장하기',
                        onPressed: _handleSave,
                        isEnabled: true,
                        bottomPadding: 10,
                      )
                    : SizedBox.shrink(),
              ),
              if (_isLoading)
                Container(
                  color: Colors.black.withOpacity(0.5),
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildImageManager(AppTheme theme) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.color.hint.withOpacity(0.3), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('매장 이미지', style: theme.typo.headline2),
                TextButton.icon(
                  onPressed: _pickImage,
                  style: TextButton.styleFrom(
                    foregroundColor: theme.color.primary,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                          color: theme.color.primary.withOpacity(0.3),
                          width: 1),
                    ),
                  ),
                  icon: Icon(Icons.add_photo_alternate,
                      color: theme.color.primary),
                  label: Text(
                    '이미지 추가',
                    style: theme.typo.body1.copyWith(
                        color: theme.color.primary,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            Divider(height: 32, color: theme.color.hint, thickness: 1.5),
            SizedBox(
              height: 140,
              child: storeImages.isEmpty
                  ? _buildEmptyImagePlaceholder(theme)
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: storeImages.map((imageUrl) {
                          return Stack(
                            children: [
                              Container(
                                width: 180,
                                margin: const EdgeInsets.only(right: 12),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: imageUrl.startsWith('http')
                                      ? CachedNetworkImage(
                                          imageUrl: imageUrl,
                                          width: 180,
                                          height: 140,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              Container(
                                            width: 180,
                                            height: 140,
                                            color: theme.color.hintContainer,
                                            child: Center(
                                              child: CircularProgressIndicator(
                                                color: theme.color.primary,
                                              ),
                                            ),
                                          ),
                                          errorWidget: (context, url, error) =>
                                              _buildImageErrorWidget(theme),
                                        )
                                      : Image.file(
                                          File(imageUrl),
                                          width: 180,
                                          height: 140,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              _buildImageErrorWidget(theme),
                                        ),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 20,
                                child: GestureDetector(
                                  onTap: () =>
                                      _showDeleteConfirmDialog(imageUrl),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.5),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageErrorWidget(AppTheme theme) {
    return Container(
      width: 180,
      height: 140,
      color: theme.color.surface,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.broken_image_outlined, size: 32, color: theme.color.hint),
          const SizedBox(height: 8),
          Text(
            '이미지를 불러올 수 없습니다',
            style: theme.typo.body2.copyWith(color: theme.color.hint),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyImagePlaceholder(AppTheme theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_not_supported_outlined,
              size: 48, color: theme.color.hint),
          const SizedBox(height: 8),
          Text(
            '등록된 이미지가 없습니다',
            style: theme.typo.body1.copyWith(color: theme.color.hint),
          ),
        ],
      ),
    );
  }

  Widget _buildBasicInfo(AppTheme theme) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.color.hint.withOpacity(0.3), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('기본 정보', style: theme.typo.headline2),
                IconButton(
                  icon: Icon(
                    _isBasicInfoEditing ? Icons.check : Icons.edit,
                    color: theme.color.primary,
                  ),
                  onPressed: () {
                    setState(() {
                      _isBasicInfoEditing = !_isBasicInfoEditing;
                    });
                  },
                ),
              ],
            ),
            Divider(
              height: 32,
              color: theme.color.hint,
              thickness: 1.5,
            ),
            if (_isBasicInfoEditing) ...[
              _buildEditableFields(theme),
            ] else ...[
              _buildInfoDisplay(theme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMenuManager(AppTheme theme) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.color.hint.withOpacity(0.3), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('메뉴 관리', style: theme.typo.headline2),
                TextButton.icon(
                  onPressed: _showAddMenuDialog,
                  style: TextButton.styleFrom(
                    foregroundColor: theme.color.primary,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                          color: theme.color.primary.withOpacity(0.3),
                          width: 1),
                    ),
                  ),
                  icon: Icon(Icons.add, color: theme.color.primary),
                  label: Text(
                    '메뉴 추가',
                    style: theme.typo.body1.copyWith(
                        color: theme.color.primary,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            Divider(
              height: 32,
              color: theme.color.hint,
              thickness: 1.5,
            ),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              separatorBuilder: (context, index) =>
                  Divider(height: 24, color: theme.color.hint),
              itemBuilder: (context, index) {
                final product = products[index];
                return _buildMenuItem(theme, product);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(AppTheme theme, Product product) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: product.imageUrl.startsWith('http')
              ? CachedNetworkImage(
                  imageUrl: product.imageUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    width: 60,
                    height: 60,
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
                  errorWidget: (context, url, error) {
                    return Container(
                      width: 60,
                      height: 60,
                      color: theme.color.surface,
                      child: Icon(
                        Icons.fastfood,
                        color: theme.color.hint,
                        size: 30,
                      ),
                    );
                  },
                )
              : Image.asset(
                  'assets/images/default_menu.png', // 기본 메뉴 이미지
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 60,
                      height: 60,
                      color: theme.color.surface,
                      child: Icon(
                        Icons.fastfood,
                        color: theme.color.hint,
                        size: 30,
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.name, style: theme.typo.headline4),
              const SizedBox(height: 4),
              Text(
                '₩${NumberFormat('#,###').format(product.price)}',
                style: theme.typo.body1.copyWith(color: theme.color.subtext),
              ),
            ],
          ),
        ),
        IconButton(
          icon: Icon(Icons.edit, color: theme.color.primary),
          onPressed: () => _showEditMenuDialog(product),
        ),
      ],
    );
  }

  void _showAddMenuDialog() {
    // 다이얼로그를 열 때 컨트롤러 초기화
    _menuNameController.clear();
    _menuPriceController.clear();
    _menuDescriptionController.clear();
    _menuImageUrl = null; // 이미지 URL 초기화

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        final theme = context.watch<ThemeService>().theme;
        return StatefulBuilder(
          builder: (context, setState) {
            return Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    // 상단 그립 표시
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.color.hint.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewInsets.bottom,
                        left: 20,
                        right: 20,
                        top: 20,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Text('메뉴 추가', style: theme.typo.headline2),
                            const SizedBox(height: 20),
                            Center(
                              child: GestureDetector(
                                onTap: () async {
                                  final ImagePicker picker = ImagePicker();
                                  final XFile? image = await picker.pickImage(
                                    source: ImageSource.gallery,
                                    maxWidth: 1024,
                                    maxHeight: 1024,
                                  );

                                  if (image != null) {
                                    setState(() {
                                      _menuImageUrl = image.path;
                                    });
                                  }
                                },
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    color: theme.color.surface,
                                    border: Border.all(
                                      color:
                                          theme.color.primary.withOpacity(0.3),
                                      width: 2,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: _menuImageUrl != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          child: _menuImageUrl!
                                                  .startsWith('http')
                                              ? CachedNetworkImage(
                                                  imageUrl: _menuImageUrl!,
                                                  fit: BoxFit.cover,
                                                  placeholder: (context, url) =>
                                                      Container(
                                                    color: theme
                                                        .color.hintContainer,
                                                    child: Center(
                                                      child:
                                                          CircularProgressIndicator(
                                                        color:
                                                            theme.color.primary,
                                                      ),
                                                    ),
                                                  ),
                                                  errorWidget:
                                                      (context, url, error) =>
                                                          _buildMenuImageError(
                                                              theme),
                                                )
                                              : Image.file(
                                                  File(_menuImageUrl!),
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      _buildMenuImageError(
                                                          theme),
                                                ),
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_photo_alternate,
                                              color: theme.color.primary,
                                              size: 60,
                                            ),
                                            SizedBox(height: 8),
                                            Text(
                                              '이미지 추가',
                                              style: theme.typo.body1.copyWith(
                                                color: theme.color.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            CustomTextField(
                              controller: _menuNameController,
                              hintText: '메뉴명',
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: _menuPriceController,
                              hintText: '가격(원)',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: _menuDescriptionController,
                              hintText: '메뉴 설명',
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _isLoading
                                        ? null // 로딩 중일 때는 버튼 비활성화
                                        : () =>
                                            _handleAddMenu(context, setState),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: theme.color.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding:
                                          EdgeInsets.symmetric(vertical: 15),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  color: Colors.white,
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                '추가 중...',
                                                style: theme.typo.subtitle2
                                                    .copyWith(
                                                        color: Colors.white),
                                              ),
                                            ],
                                          )
                                        : Text(
                                            '추가',
                                            style: theme.typo.subtitle2
                                                .copyWith(color: Colors.white),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 36),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMenuImageError(AppTheme theme) {
    return Container(
      color: theme.color.surface,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.fastfood, color: theme.color.hint, size: 30),
          const SizedBox(height: 4),
          Text(
            '이미지 없음',
            style: theme.typo.body2.copyWith(color: theme.color.hint),
          ),
        ],
      ),
    );
  }

  String? _menuImageUrl; // 클래스 변수로 추가

  Future<void> _handleAddMenu(
      BuildContext context, StateSetter setState) async {
    // 1. 필드 유효성 검사
    if (_menuNameController.text.isEmpty || _menuPriceController.text.isEmpty) {
      showCustomToast(
        context: context,
        message: '메뉴명과 가격을 입력해주세요',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
      return;
    }

    try {
      setState(() => _isLoading = true);

      String? imageUrl;
      if (_menuImageUrl != null && !_menuImageUrl!.startsWith('http')) {
        // 이미지 업로드
        final file = File(_menuImageUrl!);
        final ref = FirebaseStorage.instance
            .ref()
            .child('stores/$_storeId/menus')
            .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

        await ref.putFile(file);
        imageUrl = await ref.getDownloadURL();
      }

      // 매장의 할인율을 소수점으로 변환 (50 -> 0.5)
      final storeDiscountRate = (_store?.discountRate ?? 0.0) / 100;

      // stores/{storeId}/menus에만 메뉴 추가 (중복 저장 방지)
      final newMenuRef =
          FirebaseDatabase.instance.ref('stores/$_storeId/menus').push();

      // 생성된 메뉴 ID로 저장
      await newMenuRef.set({
        'name': _menuNameController.text,
        'price': int.parse(_menuPriceController.text),
        'description': _menuDescriptionController.text,
        'imageUrl': imageUrl ?? '',
        'stock': 0,
        'storeId': _storeId,
        'discountRate': storeDiscountRate,
        'createdAt': ServerValue.timestamp,
      });

      print('✅ 새 메뉴 추가 성공: ${newMenuRef.key}');

      // 4. 성공 메시지 표시
      if (!mounted) return;
      showCustomToast(
        context: context,
        message: '메뉴가 추가되었습니다',
        theme: context.read<ThemeService>().theme,
        isSuccess: true,
      );

      // 5. 메뉴 목록 새로고침
      _loadStoreData();

      // 6. 다이얼로그 닫기
      Navigator.pop(context);
    } catch (e) {
      print('메뉴 추가 실패: $e');
      if (!mounted) return;
      showCustomToast(
        context: context,
        message: '메뉴 추가에 실패했습니다',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleSave() async {
    // 키보드 숨기기
    FocusScope.of(context).unfocus();

    try {
      setState(() {
        _isLoading = true;
        _isBasicInfoEditing = false; // 편집 상태 해제
      });

      final storageService = FirebaseStorageService();
      List<String> updatedImageUrls = [];

      // 1. 새로 추가된 이미지 업로드
      for (var image in storeImages) {
        if (image.startsWith('http')) {
          // 기존 이미지는 그대로 사용
          updatedImageUrls.add(image);
        } else {
          // 새로운 이미지 업로드
          final imageUrl = await storageService.uploadImage(File(image),
              'stores/$_storeId/images/${DateTime.now().millisecondsSinceEpoch}.jpg');
          updatedImageUrls.add(imageUrl);
        }
      }

      // 2. 매장 정보 업데이트
      final updates = {
        'name': _nameController.text,
        'address': _addressController.text,
        'openingTime': _openingTimeController.text,
        'closingTime': _closingTimeController.text,
        'discountRate': int.parse(_discountRateController.text),
        'imageUrls': updatedImageUrls, // menuImages 대신 imageUrls 사용
        'updatedAt': ServerValue.timestamp,
      };

      await FirebaseDatabase.instance.ref('stores/$_storeId').update(updates);

      // 저장 성공 후 초기값 업데이트
      setState(() {
        _initialName = _nameController.text;
        _initialAddress = _addressController.text;
        _initialOpeningTime = _openingTimeController.text;
        _initialClosingTime = _closingTimeController.text;
        _initialDiscountRate = _discountRateController.text;
        _initialImages = List<String>.from(updatedImageUrls);
        _hasChanges = false; // 변경사항 초기화
      });

      showCustomToast(
        context: context,
        message: '매장 정보가 업데이트되었습니다.',
        theme: context.read<ThemeService>().theme,
        isSuccess: true,
      );
    } catch (e) {
      print('매장 정보 저장 실패: $e');
      showCustomToast(
        context: context,
        message: '매장 정보 저장에 실패했습니다',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildEditableFields(AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputField(
          theme,
          label: '가게명',
          controller: _nameController,
          hintText: '가게명을 입력해주세요',
        ),
        const SizedBox(height: 20),
        _buildInputField(
          theme,
          label: '주소',
          controller: _addressController,
          hintText: '주소를 입력해주세요',
        ),
        const SizedBox(height: 20),
        // 마감 시간 드롭다운
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '마감 시간',
              style: theme.typo.body2.copyWith(color: theme.color.subtext),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: theme.color.hintContainer,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: theme.color.hintContainer,
                          width: 1,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 11.5,
                        horizontal: 16,
                      ),
                      filled: true,
                      fillColor: theme.color.hintContainer,
                    ),
                    value: _openingTimeController.text.isNotEmpty &&
                            _openingTimes.contains(_openingTimeController.text)
                        ? _openingTimeController.text
                        : null,
                    hint: Text('시작 시간'),
                    items: _openingTimes.toSet().toList().map((time) {
                      return DropdownMenuItem<String>(
                        value: time,
                        child: Text(time),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _openingTimeController.text = value;
                          // 시작 시간이 종료 시간보다 늦으면 종료 시간 초기화
                          if (_closingTimeController.text.isNotEmpty &&
                              _compareTime(value, _closingTimeController.text) >
                                  0) {
                            _closingTimeController.text = '';
                          }
                          _checkChanges();
                        });
                      }
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('~', style: theme.typo.body1),
                ),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: theme.color.hintContainer,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: theme.color.hintContainer,
                          width: 1,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 11.5,
                        horizontal: 16,
                      ),
                      filled: true,
                      fillColor: theme.color.hintContainer,
                    ),
                    value: _closingTimeController.text.isNotEmpty &&
                            _openingTimeController.text.isNotEmpty &&
                            _closingTimes
                                .where((time) =>
                                    _compareTime(
                                        _openingTimeController.text, time) <
                                    0)
                                .contains(_closingTimeController.text)
                        ? _closingTimeController.text
                        : null,
                    hint: Text('종료 시간'),
                    items: _openingTimeController.text.isEmpty
                        ? []
                        : _closingTimes
                            .where((time) =>
                                _compareTime(
                                    _openingTimeController.text, time) <
                                0)
                            .toSet() // 중복 제거
                            .toList()
                            .map((time) {
                            return DropdownMenuItem<String>(
                              value: time,
                              child: Text(time),
                            );
                          }).toList(),
                    onChanged: _openingTimeController.text.isEmpty
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() {
                                _closingTimeController.text = value;
                                _checkChanges();
                              });
                            }
                          },
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        // 할인율 드롭다운
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '할인율',
              style: theme.typo.body2.copyWith(color: theme.color.subtext),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(
                    color: theme.color.hintContainer,
                    width: 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: theme.color.hintContainer,
                    width: 1,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 11.5,
                  horizontal: 16,
                ),
                filled: true,
                fillColor: theme.color.hintContainer,
              ),
              value: _selectedDiscountRate ?? _discountRateController.text,
              hint: Text('할인율 선택'),
              items: _discountRateOptions.map((rate) {
                return DropdownMenuItem<String>(
                  value: rate,
                  child: Text('$rate%'),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedDiscountRate = value;
                  _discountRateController.text = value ?? '';
                  _checkChanges();
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  // 시간 비교 헬퍼 메서드 (새벽 시간대 지원)
  int _compareTime(String time1, String time2) {
    final t1 = time1.split(':');
    final t2 = time2.split(':');

    // 시간을 24시간 형식으로 변환
    var hour1 = int.parse(t1[0]);
    var hour2 = int.parse(t2[0]);
    final minute1 = int.parse(t1[1]);
    final minute2 = int.parse(t2[1]);

    // 새벽 시간대(0~4시)는 24시간 이후로 처리
    if (hour1 < 5) hour1 += 24;
    if (hour2 < 5) hour2 += 24;

    // 시간 비교
    if (hour1 != hour2) {
      return hour1.compareTo(hour2);
    }

    // 분 비교
    return minute1.compareTo(minute2);
  }

  Widget _buildInputField(
    AppTheme theme, {
    required String label,
    required TextEditingController controller,
    required String hintText,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.typo.body2.copyWith(color: theme.color.subtext),
        ),
        const SizedBox(height: 8),
        CustomTextField(
          controller: controller,
          hintText: hintText,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          suffixWidget: suffix != null
              ? Text(
                  suffix,
                  style: theme.typo.body1.copyWith(color: theme.color.subtext),
                )
              : null,
        ),
      ],
    );
  }

  Widget _buildInfoDisplay(AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoItem(
          theme,
          icon: Icons.store,
          label: '가게명',
          value: _nameController.text,
        ),
        const SizedBox(height: 16),
        _buildInfoItem(
          theme,
          icon: Icons.location_on,
          label: '주소',
          value: _addressController.text,
        ),
        const SizedBox(height: 16),
        _buildInfoItem(
          theme,
          icon: Icons.access_time,
          label: '마감 시간',
          value:
              '${_openingTimeController.text} ~ ${_closingTimeController.text}',
        ),
        const SizedBox(height: 16),
        _buildInfoItem(
          theme,
          icon: Icons.discount,
          label: '할인율',
          value: '${_discountRateController.text}%',
        ),
      ],
    );
  }

  Widget _buildInfoItem(
    AppTheme theme, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.color.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: theme.color.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.typo.body2.copyWith(color: theme.color.subtext),
              ),
              const SizedBox(height: 4),
              Text(value, style: theme.typo.headline4),
            ],
          ),
        ),
      ],
    );
  }

  void _showEditMenuDialog(Product product) {
    _menuNameController.text = product.name;
    _menuPriceController.text = product.price.toString();
    _menuDescriptionController.text = product.description;
    _menuImageUrl = product.imageUrl; // 기존 이미지 URL 설정

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        final theme = context.watch<ThemeService>().theme;
        return StatefulBuilder(
          builder: (context, setState) {
            return Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    // 상단 그립 표시
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.color.hint.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewInsets.bottom,
                        left: 20,
                        right: 20,
                        top: 20,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('메뉴 수정', style: theme.typo.headline2),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: theme.color.tertiary,
                                  ),
                                  onPressed: () =>
                                      _showDeleteMenuConfirmDialog(product),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Center(
                              child: GestureDetector(
                                onTap: () async {
                                  final ImagePicker picker = ImagePicker();
                                  final XFile? image = await picker.pickImage(
                                    source: ImageSource.gallery,
                                    maxWidth: 1024,
                                    maxHeight: 1024,
                                  );

                                  if (image != null) {
                                    setState(() {
                                      _menuImageUrl = image.path;
                                    });
                                  }
                                },
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    color: theme.color.surface,
                                    border: Border.all(
                                      color:
                                          theme.color.primary.withOpacity(0.3),
                                      width: 2,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: _menuImageUrl != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          child: _menuImageUrl!
                                                  .startsWith('http')
                                              ? CachedNetworkImage(
                                                  imageUrl: _menuImageUrl!,
                                                  fit: BoxFit.cover,
                                                  placeholder: (context, url) =>
                                                      Container(
                                                    color: theme
                                                        .color.hintContainer,
                                                    child: Center(
                                                      child:
                                                          CircularProgressIndicator(
                                                        color:
                                                            theme.color.primary,
                                                      ),
                                                    ),
                                                  ),
                                                  errorWidget:
                                                      (context, url, error) =>
                                                          _buildMenuImageError(
                                                              theme),
                                                )
                                              : Image.file(
                                                  File(_menuImageUrl!),
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      _buildMenuImageError(
                                                          theme),
                                                ),
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_photo_alternate,
                                              color: theme.color.primary,
                                              size: 60,
                                            ),
                                            SizedBox(height: 8),
                                            Text(
                                              '이미지 추가',
                                              style: theme.typo.body1.copyWith(
                                                color: theme.color.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            CustomTextField(
                              controller: _menuNameController,
                              hintText: '메뉴명',
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: _menuPriceController,
                              hintText: '가격',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: _menuDescriptionController,
                              hintText: '메뉴 설명',
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    style: TextButton.styleFrom(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 15),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: BorderSide(
                                          color: theme.color.primary,
                                          width: 1,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      '취소',
                                      style: theme.typo.subtitle2
                                          .copyWith(color: theme.color.subtext),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _isLoading
                                        ? null
                                        : () => _handleEditMenu(
                                            context, setState, product),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: theme.color.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding:
                                          EdgeInsets.symmetric(vertical: 15),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  color: Colors.white,
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                '저장 중...',
                                                style: theme.typo.subtitle2
                                                    .copyWith(
                                                        color: Colors.white),
                                              ),
                                            ],
                                          )
                                        : Text(
                                            '저장',
                                            style: theme.typo.subtitle2
                                                .copyWith(color: Colors.white),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _handleEditMenu(
      BuildContext context, StateSetter setState, Product product) async {
    // 1. 필드 유효성 검사
    if (_menuNameController.text.isEmpty || _menuPriceController.text.isEmpty) {
      showCustomToast(
        context: context,
        message: '메뉴명과 가격을 입력해주세요',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
      return;
    }

    try {
      FocusScope.of(context).unfocus();
      setState(() => _isLoading = true);

      String imageUrl = product.imageUrl;
      // 새로운 이미지가 선택된 경우
      if (_menuImageUrl != null && !_menuImageUrl!.startsWith('http')) {
        // 기존 이미지 삭제
        if (product.imageUrl.isNotEmpty &&
            product.imageUrl.startsWith('http')) {
          try {
            await FirebaseStorage.instance
                .refFromURL(product.imageUrl)
                .delete();
          } catch (e) {
            print('기존 이미지 삭제 실패: $e');
          }
        }

        // 새 이미지 업로드
        final file = File(_menuImageUrl!);
        final ref = FirebaseStorage.instance
            .ref()
            .child('stores/$_storeId/menus')
            .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

        await ref.putFile(file);
        imageUrl = await ref.getDownloadURL();
      }

      // 메뉴 ID 확인 - Firebase key를 사용
      final String menuId = product.id.isNotEmpty
          ? product.id
          : FirebaseDatabase.instance.ref('stores/$_storeId/menus').push().key!;

      // 메뉴 정보 업데이트
      final updates = {
        'name': _menuNameController.text,
        'price': int.parse(_menuPriceController.text),
        'description': _menuDescriptionController.text,
        'imageUrl': imageUrl,
        'stock': product.stock, // ✅ 기존 stock 유지
        'storeId': _storeId, // ✅ storeId 유지
        'discountRate': product.discountRate, // ✅ 기존 discountRate 유지
        'updatedAt': ServerValue.timestamp,
      };

      // stores/{storeId}/menus/{menuId} 업데이트
      await FirebaseDatabase.instance
          .ref('stores/$_storeId/menus/$menuId')
          .update(updates);

      print('✅ 메뉴 수정 성공: $menuId');

      if (!mounted) return;
      showCustomToast(
        context: context,
        message: '메뉴가 수정되었습니다',
        theme: context.read<ThemeService>().theme,
        isSuccess: true,
      );

      // 메뉴 목록 새로고침
      _loadStoreData();

      // 다이얼로그 닫기
      Navigator.pop(context);
    } catch (e) {
      print('❌ 메뉴 수정 실패: $e');
      if (!mounted) return;
      showCustomToast(
        context: context,
        message: '메뉴 수정에 실패했습니다: ${e.toString()}',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteMenu(Product product) async {
    try {
      setState(() => _isLoading = true);

      if (_storeId != null) {
        // 1. Firebase Storage에서 이미지 삭제
        if (product.imageUrl.isNotEmpty &&
            product.imageUrl.startsWith('http')) {
          try {
            await FirebaseStorage.instance
                .refFromURL(product.imageUrl)
                .delete();
          } catch (e) {
            print('이미지 삭제 실패: $e');
          }
        }

        // 2. Realtime Database에서 메뉴 데이터 삭제
        await FirebaseDatabase.instance
            .ref('stores/$_storeId/menus/${product.id}')
            .remove();

        print('✅ 메뉴 삭제 성공: ${product.id}');

        // 3. 성공 메시지 표시
        if (!mounted) return;
        showCustomToast(
          context: context,
          message: '메뉴가 삭제되었습니다',
          theme: context.read<ThemeService>().theme,
          isSuccess: true,
        );

        // 4. 메뉴 목록 새로고침
        _loadStoreData();
      }
    } catch (e) {
      print('메뉴 삭제 실패: $e');
      if (!mounted) return;
      showCustomToast(
        context: context,
        message: '메뉴 삭제에 실패했습니다',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _showDeleteMenuConfirmDialog(Product product) async {
    final theme = context.read<ThemeService>().theme;

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('메뉴 삭제', style: theme.typo.headline3),
        content: Text('이 메뉴를 삭제하시겠습니까?', style: theme.typo.body1),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('취소',
                style: theme.typo.body1.copyWith(color: theme.color.subtext)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop(); // 다이얼로그 닫기
              Navigator.of(context).pop(); // 메뉴 수정 다이얼로그 닫기
              await _deleteMenu(product);
            },
            child: Text('삭제',
                style: theme.typo.body1.copyWith(color: theme.color.tertiary)),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteConfirmDialog(String imageUrl) async {
    final theme = context.read<ThemeService>().theme;

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('이미지 삭제', style: theme.typo.headline3),
        content: Text('이 이미지를 삭제하시겠습니까?', style: theme.typo.body1),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('취소',
                style: theme.typo.body1.copyWith(color: theme.color.subtext)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _removeImage(imageUrl);
            },
            child: Text('삭제',
                style: theme.typo.body1.copyWith(color: theme.color.tertiary)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // 리스너 제거
    _nameController.removeListener(_checkChanges);
    _addressController.removeListener(_checkChanges);
    _openingTimeController.removeListener(_checkChanges);
    _closingTimeController.removeListener(_checkChanges);
    _discountRateController.removeListener(_checkChanges);
    super.dispose();
  }
}
