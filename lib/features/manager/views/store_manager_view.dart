import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/bottom_button.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import '../../customer/models/product.dart';
import '../../customer/services/store_service.dart';
import 'package:intl/intl.dart';
import 'dart:io';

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
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _openingTimeController = TextEditingController();
  final _closingTimeController = TextEditingController();
  final _discountRateController = TextEditingController();

  // 메뉴 관련 컨트롤러
  final _menuNameController = TextEditingController();
  final _menuPriceController = TextEditingController();
  final _menuDescriptionController = TextEditingController();

  bool _isBasicInfoEditing = false;
  List<String> storeImages = [
    'assets/images/shop_image.png',
    'assets/images/shop_image2.png',
    'assets/images/shop_image3.png',
  ];

  int _currentImageIndex = 0;
  final PageController _pageController = PageController();

  Store? _store;
  List<Product> get products => _store?.products ?? [];

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadStoreInfo();
  }

  void _loadStoreInfo() {
    final storeService = context.read<StoreService>();
    _store = storeService.getStoreByName(widget.storeName);

    if (_store != null) {
      _nameController.text = _store!.name;
      _addressController.text = _store!.address;
      _openingTimeController.text = _store!.openingTime;
      _closingTimeController.text = _store!.closingTime;
      // TODO: 할인율 설정
      setState(() {
        storeImages = _store!.menuImages;
      });
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        // 선택된 이미지를 storeImages 리스트에 추가
        storeImages.add(image.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text('매장정보', style: theme.typo.headline1),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom + 120,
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: BottomButton(
        text: '저장하기',
        onPressed: _handleSave,
        isEnabled: true,
      ),
    );
  }

  Widget _buildImageManager(AppTheme theme) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.color.secondary, width: 2),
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
            Divider(
              height: 32,
              color: theme.color.hint,
              thickness: 1.5,
            ),
            SizedBox(
              height: 140,
              child: ReorderableListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 0),
                itemCount: storeImages.length,
                itemBuilder: (context, index) {
                  return Container(
                    key: ValueKey(storeImages[index]),
                    width: 180,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: theme.color.inactive.withOpacity(0.3)),
                    ),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: storeImages[index].startsWith('assets/')
                              ? Image.asset(
                                  storeImages[index],
                                  width: 180,
                                  height: 180,
                                  fit: BoxFit.cover,
                                )
                              : Image.file(
                                  File(storeImages[index]),
                                  width: 180,
                                  height: 180,
                                  fit: BoxFit.cover,
                                ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            decoration: BoxDecoration(
                              color: theme.color.surface,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: Icon(Icons.close,
                                  color: theme.color.tertiary),
                              onPressed: () => _removeImage(index),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (oldIndex < newIndex) {
                      newIndex -= 1;
                    }
                    final item = storeImages.removeAt(oldIndex);
                    storeImages.insert(newIndex, item);
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfo(AppTheme theme) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.color.secondary, width: 2),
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
        side: BorderSide(color: theme.color.secondary, width: 2),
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
          child: Image.asset(
            product.imageUrl,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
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
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final theme = context.watch<ThemeService>().theme;
        return Padding(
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
                Text(
                  '메뉴 추가',
                  style: theme.typo.headline2,
                ),
                const SizedBox(height: 20),
                Center(
                  child: GestureDetector(
                    onTap: _pickMenuImage,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: theme.color.surface,
                        border: Border.all(
                            color: theme.color.primary.withOpacity(0.3),
                            width: 2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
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
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.color.surface,
                          foregroundColor: theme.color.text,
                          padding: EdgeInsets.symmetric(vertical: 15),
                          elevation: 0,
                          side:
                              BorderSide(color: theme.color.primary, width: 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          '취소',
                          style: theme.typo.subtitle2
                              .copyWith(color: theme.color.text),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          // TODO: 메뉴 추가 로직 구현
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.color.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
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
        );
      },
    );
  }

  void _removeImage(int index) {
    setState(() {
      storeImages.removeAt(index);
    });
  }

  Future<void> _handleSave() async {
    if (_formKey.currentState!.validate()) {
      // TODO: 저장 로직 구현
      Navigator.pop(context);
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
                  child: CustomTextField(
                    controller: _openingTimeController,
                    hintText: '',
                    keyboardType: TextInputType.datetime,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('~', style: theme.typo.body1),
                ),
                Expanded(
                  child: CustomTextField(
                    controller: _closingTimeController,
                    hintText: '',
                    keyboardType: TextInputType.datetime,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildInputField(
          theme,
          label: '할인율',
          controller: _discountRateController,
          hintText: '기본 할인율을 입력해주세요 (%)',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          suffix: '%',
        ),
      ],
    );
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final theme = context.watch<ThemeService>().theme;
        return Padding(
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
                Text(
                  '메뉴 수정',
                  style: theme.typo.headline2,
                ),
                const SizedBox(height: 20),
                Center(
                  child: GestureDetector(
                    onTap: _pickMenuImage,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        border: Border.all(color: theme.color.inactive),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: product.imageUrl.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.asset(
                                product.imageUrl,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Icon(
                              Icons.add_photo_alternate,
                              color: theme.color.inactive,
                              size: 50,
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
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.color.surface,
                          foregroundColor: theme.color.text,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(
                            color: theme.color.primary,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          '취소',
                          style: theme.typo.subtitle2
                              .copyWith(color: theme.color.text),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          _registerMenu(product);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.color.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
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
        );
      },
    );
  }

  Future<void> _pickMenuImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      // TODO: 이미지 업로드 및 메뉴 이미지 업데이트 로직 구현
      setState(() {
        // 선택된 이미지 처리
      });
    }
  }

  void _registerMenu(Product product) {
    // TODO: 메뉴 등록 로직 구현
    Navigator.pop(context);
  }

  Future<void> _selectTime(
      BuildContext context, TextEditingController controller) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked != null) {
      String hour = picked.hour.toString().padLeft(2, '0');
      String minute = picked.minute.toString().padLeft(2, '0');
      controller.text = '$hour:$minute';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _openingTimeController.dispose();
    _closingTimeController.dispose();
    _discountRateController.dispose();
    _pageController.dispose();
    super.dispose();
  }
}
