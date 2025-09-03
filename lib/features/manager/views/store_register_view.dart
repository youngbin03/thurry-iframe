import 'package:Thurry/features/auth/views/manager_register_view.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/widgets/custom_toast.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../services/theme_service.dart';
import '../../../widgets/bottom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../customer/models/product.dart';
import '../../customer/models/store.dart';
import '../views/manager_main_view.dart';
import '../../../core/services/firebase_storage_service.dart';
import '../../../core/services/firebase_auth_service.dart';
import '../views/loading_view.dart';

class StoreRegisterView extends StatefulWidget {
  final User user;
  final String storeName;
  final String storeAddress;

  const StoreRegisterView({
    super.key,
    required this.user,
    required this.storeName,
    required this.storeAddress,
  });

  @override
  State<StoreRegisterView> createState() => _StoreRegisterViewState();
}

class _StoreRegisterViewState extends State<StoreRegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _openingTimeController = TextEditingController();
  final _closingTimeController = TextEditingController();
  final _discountRateController = TextEditingController();

  List<File> storeImages = [];
  List<Product> menuItems = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // 초기값 설정
    _nameController.text = widget.storeName;
    _addressController.text = widget.storeAddress;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: Transform.scale(
                  scaleX: -1,
                  child: SvgPicture.asset(
                    'assets/icons/chevron-right.svg',
                    colorFilter: ColorFilter.mode(
                      theme.color.subtext,
                      BlendMode.srcIn,
                    ),
                    width: 32,
                    height: 32,
                  ),
                ),
                onPressed: () async {
                  // 현재 유저의 데이터를 가져옴
                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    final snapshot = await FirebaseDatabase.instance
                        .ref('users/${user.uid}')
                        .get();

                    if (snapshot.exists) {
                      final userData =
                          Map<String, dynamic>.from(snapshot.value as Map);
                      if (mounted) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ManagerRegisterView(
                              loginType: userData['loginType'] ?? 'kakao',
                              user: user,
                              userData: userData, // 저장된 manager 정보 전달
                            ),
                          ),
                        );
                      }
                    }
                  }
                },
              ),
            ),
            body: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildImageSection(theme),
                          const SizedBox(height: 32),
                          _buildBasicInfoSection(theme),
                          const SizedBox(height: 32),
                          _buildMenuSection(theme),
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
            bottomNavigationBar: BottomButton(
              text: '등록하기',
              onPressed: _handleSubmit,
              isEnabled: _canRegister(),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageSection(AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('매장 이미지 (필수)', style: theme.typo.headline3),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...storeImages.map((image) => _buildImagePreview(theme, image)),
              if (storeImages.length < 3) _buildAddImageButton(theme),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImagePreview(AppTheme theme, File image) {
    return Container(
      width: 120,
      height: 120,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.color.inactive),
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              image,
              width: 120,
              height: 120,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              icon: Icon(Icons.close, color: theme.color.tertiary),
              onPressed: () => _removeImage(image),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddImageButton(AppTheme theme) {
    return GestureDetector(
      onTap: _pickStoreImage,
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          border: Border.all(color: theme.color.primary.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate,
                size: 32, color: theme.color.primary),
            const SizedBox(height: 8),
            Text(
              '이미지 추가',
              style: theme.typo.body2.copyWith(color: theme.color.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfoSection(AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('기본 정보', style: theme.typo.headline3),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _nameController,
          hintText: '매장명을 입력해주세요',
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _addressController,
          hintText: '매장 주소를 입력해주세요',
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildTimeDropdown(
                context,
                _openingTimeController,
                '마감시간',
                theme,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('~'),
            ),
            Expanded(
              child: _buildTimeDropdown(
                context,
                _closingTimeController,
                '마감종료',
                theme,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildDiscountRateDropdown(theme),
      ],
    );
  }

  Widget _buildTimeDropdown(
    BuildContext context,
    TextEditingController controller,
    String label,
    AppTheme theme,
  ) {
    List<String> timeOptions = [];
    for (int hour = 0; hour < 24; hour++) {
      final String hourStr = hour.toString().padLeft(2, '0');
      timeOptions.add('$hourStr:00');
      timeOptions.add('$hourStr:30');
    }

    // 시작 시간에 따라 종료 시간 옵션 필터링
    if (label == '마감종료' && _openingTimeController.text.isNotEmpty) {
      timeOptions = timeOptions.where((time) {
        return _compareTime(time, _openingTimeController.text) > 0;
      }).toList();
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.color.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.color.primary.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: ButtonTheme(
          alignedDropdown: true,
          child: DropdownButton<String>(
            value: controller.text.isEmpty ? null : controller.text,
            hint: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                label,
                style: theme.typo.body1.copyWith(
                  color: theme.color.text.withOpacity(0.8),
                ),
              ),
            ),
            isExpanded: true,
            icon: Container(
              padding: const EdgeInsets.only(right: 12),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: theme.color.subtext,
              ),
            ),
            dropdownColor: theme.color.surface,
            borderRadius: BorderRadius.circular(12),
            items: timeOptions.map((String time) {
              return DropdownMenuItem<String>(
                value: time,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    time,
                    style: theme.typo.body1.copyWith(
                      color: theme.color.text,
                    ),
                  ),
                ),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  controller.text = newValue;
                  // 시작 시간이 종료 시간보다 늦으면 종료 시간 초기화
                  if (label == '마감시간' &&
                      _closingTimeController.text.isNotEmpty) {
                    if (_compareTime(_closingTimeController.text, newValue) <=
                        0) {
                      _closingTimeController.clear();
                    }
                  }
                });
              }
            },
          ),
        ),
      ),
    );
  }

  // 시간 비교 함수 추가
  int _compareTime(String time1, String time2) {
    final t1 = time1.split(':');
    final t2 = time2.split(':');
    final minutes1 = int.parse(t1[0]) * 60 + int.parse(t1[1]);
    final minutes2 = int.parse(t2[0]) * 60 + int.parse(t2[1]);
    return minutes1 - minutes2;
  }

  Widget _buildDiscountRateDropdown(AppTheme theme) {
    List<int> discountOptions = List.generate(11, (index) => index * 10);

    return Container(
      decoration: BoxDecoration(
        color: theme.color.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.color.primary.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: ButtonTheme(
          alignedDropdown: true,
          child: DropdownButton<String>(
            value: _discountRateController.text.isEmpty
                ? null
                : _discountRateController.text,
            hint: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '기본 할인율을 선택해주세요',
                style: theme.typo.body1.copyWith(
                  color: theme.color.text.withOpacity(0.8),
                ),
              ),
            ),
            isExpanded: true,
            icon: Container(
              padding: const EdgeInsets.only(right: 12),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: theme.color.subtext,
              ),
            ),
            dropdownColor: theme.color.surface,
            borderRadius: BorderRadius.circular(12),
            items: discountOptions.map((int value) {
              return DropdownMenuItem<String>(
                value: value.toString(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '${value}%',
                    style: theme.typo.body1.copyWith(
                      color: theme.color.text,
                    ),
                  ),
                ),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  _discountRateController.text = newValue;
                });
              }
            },
          ),
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    try {
      // 로딩 화면으로 전환
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const LoadingView(),
          ),
        );
      }

      final storageService = FirebaseStorageService();

      // 1. Firebase에 빈 스토어 데이터 먼저 생성하여 ID 확보
      final storeRef = FirebaseDatabase.instance.ref('stores').push();
      final storeId = storeRef.key!;

      // 2. 매장 이미지 업로드 - 경로 수정
      final storeImageUrls = await storageService.uploadMultipleImages(
          storeImages, 'stores/$storeId/images');

      // 3. 메뉴 이미지 업로드 및 메뉴 데이터 준비 - 경로 수정 (메뉴가 있는 경우에만)
      final List<Map<String, dynamic>> menuDataList = [];
      if (menuItems.isNotEmpty) {
        for (var menu in menuItems) {
          final imageUrl = await storageService.uploadImage(File(menu.imageUrl),
              'stores/$storeId/menus/${DateTime.now().millisecondsSinceEpoch}.jpg');

          menuDataList.add({
            'name': menu.name,
            'price': menu.price,
            'description': menu.description,
            'imageUrl': imageUrl,
            'discountRate': menu.discountRate,
            'stock': menu.stock,
          });
        }
      }

      // 4. 스토어 데이터 생성
      final storeData = {
        'id': storeId,
        'name': _nameController.text,
        'address': _addressController.text,
        'openingTime': _openingTimeController.text,
        'closingTime': _closingTimeController.text,
        'imageUrls': storeImageUrls,
        'staffs': [widget.user.uid],
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
        'discountRate': int.parse(_discountRateController.text),
      };

      // 5. Firebase에 스토어 데이터 저장
      await storeRef.set(storeData);

      // 6. 메뉴 데이터 저장 (메뉴가 있는 경우에만)
      if (menuDataList.isNotEmpty) {
        final menuRef = storeRef.child('menus');
        for (var menuData in menuDataList) {
          // Firebase에서 생성될 메뉴 ID를 미리 생성
          final newMenuRef = menuRef.push();
          final menuId = newMenuRef.key!;

          // 메뉴 데이터에 id와 storeId 추가
          menuData['id'] = menuId;
          menuData['storeId'] = storeId;

          await newMenuRef.set(menuData);
        }
      }

      // 7. 사용자의 매장 정보 업데이트
      await FirebaseDatabase.instance.ref('users/${widget.user.uid}').update({
        'storeId': storeId,
        'role': 'manager',
        'isRegistrationComplete': true, // 등록 완료 상태로 업데이트
        'updatedAt': ServerValue.timestamp,
      });

      // FCM 토큰 등록 (회원가입 완료 후)
      final authService =
          Provider.of<FirebaseAuthService>(context, listen: false);
      await authService.updateFcmToken();

      // 로딩 화면 제거 후 메인 화면으로 이동
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const ManagerMainView()),
          (route) => false,
        );
      }
    } catch (e) {
      // 에러 처리
      if (mounted) {
        Navigator.pop(context); // 로딩 화면 제거
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('매장 등록에 실패했습니다: $e')),
        );
      }
    }
  }

  bool _canRegister() {
    return storeImages.isNotEmpty &&
        _nameController.text.isNotEmpty &&
        _addressController.text.isNotEmpty &&
        _openingTimeController.text.isNotEmpty &&
        _closingTimeController.text.isNotEmpty &&
        _discountRateController.text.isNotEmpty;
    // menuItems.isNotEmpty; // 메뉴 등록 필수 조건 제거
  }

  Future<void> _pickStoreImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85, // 이미지 품질 조정
        maxWidth: 1024, // 최대 너비 제한
      );

      if (image != null) {
        final File imageFile = File(image.path);
        if (await imageFile.exists()) {
          setState(() {
            storeImages.add(imageFile);
          });
        } else {
          throw Exception('선택한 이미지 파일이 존재하지 않습니다');
        }
      }
    } catch (e) {
      print('이미지 선택 실패: $e');
      showCustomToast(
        context: context,
        message: '이미지 선택에 실패했습니다',
        theme: context.read<ThemeService>().theme,
        isSuccess: false,
      );
    }
  }

  void _removeImage(File image) {
    setState(() {
      storeImages.remove(image);
    });
  }

  Widget _buildMenuSection(AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Row(
        //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
        //   children: [
        //     Text('메뉴 등록 (필수)', style: theme.typo.headline3),
        //     TextButton.icon(
        //       onPressed: _showAddMenuDialog,
        //       icon: Icon(Icons.add, color: theme.color.primary),
        //       label: Text(
        //         '메뉴 추가',
        //         style: theme.typo.body1.copyWith(color: theme.color.primary),
        //       ),
        //     ),
        //   ],
        // ),
        if (menuItems.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Text(
                '메뉴를 추가는 매장 관리 페이지에서 가능해요',
                style: theme.typo.body1.copyWith(color: theme.color.hint),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: menuItems.length,
            separatorBuilder: (_, __) => Divider(
              color: theme.color.hint,
            ),
            itemBuilder: (context, index) {
              final menu = menuItems[index];
              return ListTile(
                leading: menu.imageUrl.startsWith('http')
                    ? CachedNetworkImage(
                        imageUrl: menu.imageUrl,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 48,
                          height: 48,
                          color: Colors.grey[200],
                          child: Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 48,
                          height: 48,
                          color: Colors.grey[200],
                          child: Icon(Icons.error, size: 20),
                        ),
                      )
                    : Image.file(File(menu.imageUrl), width: 48, height: 48),
                title: Text(menu.name),
                subtitle: Text('${menu.price}원'),
                trailing: IconButton(
                  icon: Icon(Icons.delete, color: theme.color.tertiary),
                  onPressed: () => setState(() => menuItems.removeAt(index)),
                ),
              );
            },
          ),
      ],
    );
  }

  void _showAddMenuDialog() {
    final menuNameController = TextEditingController();
    final menuPriceController = TextEditingController();
    final menuDescriptionController = TextEditingController();
    File? menuImage;
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final theme = context.watch<ThemeService>().theme;
            return Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.only(top: 12, bottom: 8),
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.color.hintContainer,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).viewInsets.bottom,
                          left: 20,
                          right: 20,
                          top: 4,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('새 메뉴 추가', style: theme.typo.headline2),
                            const SizedBox(height: 20),
                            Center(
                              child: GestureDetector(
                                onTap: () async {
                                  final ImagePicker picker = ImagePicker();
                                  final XFile? image = await picker.pickImage(
                                    source: ImageSource.gallery,
                                    imageQuality: 50,
                                    maxWidth: 1024,
                                  );
                                  if (image != null) {
                                    setModalState(() {
                                      menuImage = File(image.path);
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
                                  child: menuImage != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          child: Image.file(
                                            menuImage!,
                                            width: 140,
                                            height: 140,
                                            fit: BoxFit.cover,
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
                                            const SizedBox(height: 8),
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
                              controller: menuNameController,
                              hintText: '메뉴명',
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: menuPriceController,
                              hintText: '가격',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: menuDescriptionController,
                              hintText: '메뉴 설명',
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: isLoading
                                        ? null
                                        : () => Navigator.pop(context),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: context
                                          .watch<ThemeService>()
                                          .theme
                                          .color
                                          .surface,
                                      foregroundColor: context
                                          .watch<ThemeService>()
                                          .theme
                                          .color
                                          .text,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 15),
                                      elevation: 0,
                                      side: BorderSide(
                                          color: context
                                              .watch<ThemeService>()
                                              .theme
                                              .color
                                              .primary,
                                          width: 1),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      '취소',
                                      style: context
                                          .watch<ThemeService>()
                                          .theme
                                          .typo
                                          .subtitle2
                                          .copyWith(
                                              color: context
                                                  .watch<ThemeService>()
                                                  .theme
                                                  .color
                                                  .text),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: isLoading
                                        ? null
                                        : () {
                                            if (menuImage != null &&
                                                menuNameController
                                                    .text.isNotEmpty &&
                                                menuPriceController
                                                    .text.isNotEmpty) {
                                              // 이미지 업로드 없이 로컬 경로만 저장
                                              final newMenu = Product(
                                                name: menuNameController.text,
                                                price: int.parse(
                                                    menuPriceController.text),
                                                description:
                                                    menuDescriptionController
                                                        .text,
                                                imageUrl: menuImage!.path,
                                                discountRate: int.parse(
                                                        _discountRateController
                                                            .text) /
                                                    100,
                                                stock: 0,
                                              );

                                              setState(
                                                  () => menuItems.add(newMenu));
                                              Navigator.pop(context);
                                            }
                                          },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: context
                                          .watch<ThemeService>()
                                          .theme
                                          .color
                                          .primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 15),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      '추가',
                                      style: context
                                          .watch<ThemeService>()
                                          .theme
                                          .typo
                                          .subtitle2
                                          .copyWith(color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 36),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (isLoading)
                  Container(
                    color: Colors.black.withOpacity(0.3),
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _openingTimeController.dispose();
    _closingTimeController.dispose();
    _discountRateController.dispose();
    super.dispose();
  }
}
