import 'dart:async';
import 'package:Thurry/core/services/auth_service.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/widgets/bottom_button.dart';
import 'package:Thurry/widgets/custom_text_field.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../utils/phone_number_formatter.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class StaffRegisterView extends StatefulWidget {
  final String loginType;
  final User user;

  const StaffRegisterView({
    super.key,
    required this.loginType,
    required this.user,
  });

  @override
  State<StaffRegisterView> createState() => _StaffRegisterViewState();
}

class _StaffRegisterViewState extends State<StaffRegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _searchController = TextEditingController();

  bool _isSearching = false;
  Map<String, dynamic>? _selectedStore;

  List<Map<String, dynamic>> _searchResults = [];

  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
    _phoneController.addListener(() => setState(() {}));
    _searchController.addListener(_handleSearch);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleSearch() async {
    final query = _searchController.text.toLowerCase().trim();

    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    try {
      final storesRef = FirebaseDatabase.instance.ref('stores');
      final storesSnapshot = await storesRef.get();

      if (!storesSnapshot.exists) {
        setState(() {
          _searchResults = [];
          _isSearching = false;
        });
        return;
      }

      List<Map<String, dynamic>> results = [];

      storesSnapshot.children.forEach((storeSnapshot) {
        final storeData = storeSnapshot.value as Map<dynamic, dynamic>;
        final storeName = storeData['name']?.toString().toLowerCase() ?? '';
        final storeAddress =
            storeData['address']?.toString().toLowerCase() ?? '';

        if (storeName.contains(query) || storeAddress.contains(query)) {
          results.add({
            'id': storeSnapshot.key,
            'name': storeData['name'] ?? '',
            'address': storeData['address'] ?? '',
          });
        }
      });

      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (e) {
      print('매장 검색 오류: $e');
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
    }
  }

  void _selectStore(Map<String, dynamic> store) {
    setState(() {
      _selectedStore = store;
      _searchController.text = store['name'];
      _searchResults = [];
      _isSearching = false;
    });
    FocusScope.of(context).unfocus();
  }

  bool _isValidPhoneNumber(String phoneNumber) {
    return phoneNumber.length == 11;
  }

  Future<void> _registerStaff() async {
    if (!_formKey.currentState!.validate() || _selectedStore == null) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('로그인이 필요합니다.');
      }

      print('=== 직원 등록 시작 ===');
      print('사용자 UID: ${currentUser.uid}');

      final database = FirebaseDatabase.instance;
      final userRef = database.ref('users/${currentUser.uid}');

      // 입력 데이터 정리
      final name = _nameController.text.trim();
      final phoneNumber =
          _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final storeId = _selectedStore!['id'] as String;
      final storeName = _selectedStore!['name'] as String;

      print('이름: $name');
      print('전화번호: $phoneNumber');
      print('매장: $storeName ($storeId)');

      // Firebase Auth displayName 업데이트
      await currentUser.updateDisplayName(name);

      // 사용자 데이터 업데이트 (모든 필요한 정보를 한 번에)
      final userData = {
        'name': name,
        'phoneNumber': phoneNumber,
        'role': 'staff',
        'approvalStatus': 'pending',
        'storeId': storeId,
        'isRegistrationComplete': true,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };

      print('업데이트할 사용자 데이터: $userData');
      await userRef.update(userData);

      // pending_staffs에 직원 정보 추가
      final pendingStaffData = {
        'name': name,
        'phoneNumber': phoneNumber,
        'email': currentUser.email ?? '',
        'photoURL': currentUser.photoURL ?? '',
        'registeredAt': DateTime.now().millisecondsSinceEpoch,
      };

      final pendingStaffPath =
          'stores/$storeId/pending_staffs/${currentUser.uid}';
      print('pending_staffs 저장 경로: $pendingStaffPath');
      print('pending_staffs 데이터: $pendingStaffData');

      await database.ref(pendingStaffPath).set(pendingStaffData);

      // 등록 완료 검증
      final verifySnapshot = await userRef.get();
      if (verifySnapshot.exists) {
        final verifyData = verifySnapshot.value as Map<dynamic, dynamic>;
        print('등록 완료 검증:');
        print('- name: ${verifyData['name']}');
        print('- phoneNumber: ${verifyData['phoneNumber']}');
        print('- role: ${verifyData['role']}');
        print('- approvalStatus: ${verifyData['approvalStatus']}');
      }

      print('=== 직원 등록 완료 ===');

      if (mounted) {
        Fluttertoast.showToast(
          msg: '직원 등록이 완료되었습니다. 매장 승인을 기다려주세요.',
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: Colors.black,
          textColor: Colors.white,
          fontSize: 16.0,
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const CustomerMainView()),
          (route) => false,
        );
      }
    } catch (e) {
      print('직원 등록 오류: $e');

      if (mounted) {
        Fluttertoast.showToast(
          msg: '직원 등록 중 오류가 발생했습니다: $e',
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: Colors.red,
          textColor: Colors.white,
          fontSize: 16.0,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          resizeToAvoidBottomInset: false,
          appBar: AppBar(
            title: Text(
              '직원 등록',
              style: context.typo.headline3,
            ),
            leading: IconButton(
              icon: Transform.scale(
                scaleX: -1,
                child: SvgPicture.asset(
                  'assets/icons/chevron-right.svg',
                  colorFilter: ColorFilter.mode(
                    Colors.black,
                    BlendMode.srcIn,
                  ),
                  width: 32,
                  height: 32,
                ),
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_selectedStore == null) ...[
                        _buildSearchBar(),
                      ] else ...[
                        Row(
                          children: [
                            Text(
                              '선택한 매장',
                              style: context.typo.subtitle1.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _selectedStore = null;
                                });
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    color: context.color.primary,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '변경하기',
                                    style: context.typo.body1.copyWith(
                                      color: context.color.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.color.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: context.color.primary.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: context.color.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.store_rounded,
                                  color: context.color.primary,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _selectedStore!['name'],
                                      style: context.typo.subtitle1.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _selectedStore!['address'] ?? '주소 정보 없음',
                                      style: context.typo.body2.copyWith(
                                        color: context.color.subtext,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          '이름',
                          style: context.typo.subtitle1.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _nameController,
                          hintText: '이름을 입력해주세요',
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return '이름을 입력해주세요';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 32),
                        Text(
                          '휴대폰 번호',
                          style: context.typo.subtitle1.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: _phoneController,
                          hintText: '숫자만 입력해주세요',
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            PhoneNumberFormatter(),
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return '휴대폰 번호를 입력해주세요';
                            }
                            final digitsOnly =
                                value.replaceAll(RegExp(r'[^0-9]'), '');
                            if (digitsOnly.length != 11) {
                              return '올바른 휴대폰 번호를 입력해주세요';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: BottomButton(
            text: '등록하기',
            isEnabled: _nameController.text.isNotEmpty &&
                _phoneController.text.isNotEmpty &&
                _selectedStore != null,
            onPressed: _registerStaff,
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
    );
  }

  Widget _buildSearchBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '매장 검색',
          style: context.typo.subtitle1.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                offset: const Offset(0, 2),
                blurRadius: 5,
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: '매장 이름 또는 주소로 검색',
              prefixIcon: Icon(
                Icons.search,
                color: context.color.hint,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.clear,
                        color: context.color.hint,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchResults = [];
                          _isSearching = false;
                        });
                      },
                    )
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Colors.grey.withOpacity(0.3),
                  width: 1.0,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: context.color.primary.withOpacity(0.7),
                  width: 1.5,
                ),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 16,
              ),
            ),
            onSubmitted: (_) => _handleSearch(),
          ),
        ),
        const SizedBox(height: 16),
        _buildSearchResults(),
      ],
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_searchResults.isEmpty && _searchController.text.isNotEmpty) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.color.background.withOpacity(0.7),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.color.hint.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.store_outlined, color: context.color.subtext),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                '매장 검색결과가 없습니다.',
                style: context.typo.subtitle1.copyWith(
                  color: context.color.subtext,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _searchResults.map((store) {
        final isSelected =
            _selectedStore != null && _selectedStore!['id'] == store['id'];

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? context.color.primary.withOpacity(0.1)
                : Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                offset: const Offset(0, 2),
                blurRadius: 5,
              ),
            ],
            border: isSelected
                ? Border.all(color: context.color.primary, width: 2)
                : Border.all(color: Colors.grey.withOpacity(0.2)),
          ),
          child: InkWell(
            onTap: () {
              setState(() {
                _selectedStore = store;
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store['name'],
                          style: context.typo.subtitle1.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          store['address'] ?? '주소 정보 없음',
                          style: context.typo.body2.copyWith(
                            color: context.color.subtext,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: context.color.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
