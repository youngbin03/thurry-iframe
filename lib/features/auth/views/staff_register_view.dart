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

  Future<void> _completeRegistration() async {
    try {
      // 폼 검증
      if (!_formKey.currentState!.validate()) {
        print('### 디버깅: 폼 검증 실패');
        Fluttertoast.showToast(msg: '입력 정보를 확인해주세요.');
        return;
      }

      if (_selectedStore == null) {
        print('### 디버깅: 매장 선택 안됨');
        Fluttertoast.showToast(msg: '매장을 선택해주세요.');
        return;
      }

      setState(() => _isLoading = true);

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('로그인된 사용자가 없습니다.');
      }

      final trimmedName = _nameController.text.trim();
      final originalPhone = _phoneController.text.trim();
      final cleanPhone = originalPhone.replaceAll(RegExp(r'[^0-9]'), '');

      print(
          '### 디버깅: 저장할 이름(trim 후): "$trimmedName", 길이: ${trimmedName.length}');
      print('### 디버깅: 전화번호 (원본): $originalPhone');
      print('### 디버깅: 전화번호 (숫자만): $cleanPhone');
      print('### 디버깅: 최종 전화번호: $cleanPhone');

      // Firebase Auth displayName 업데이트
      await currentUser.updateDisplayName(trimmedName);
      print('### 디버깅: Firebase Auth displayName 업데이트 성공: $trimmedName');

      final database = FirebaseDatabase.instance;
      final userRef = database.ref('users/${currentUser.uid}');

      // 기존 사용자 데이터 확인
      final existingSnapshot = await userRef.get();
      Map<String, dynamic> existingData = {};

      if (existingSnapshot.exists) {
        existingData = Map<String, dynamic>.from(existingSnapshot.value as Map);
        print('### 디버깅: 기존 사용자 데이터: $existingData');

        // 기존 역할이 다른 경우 경고 및 덮어쓰기 진행
        if (existingData['role'] != null && existingData['role'] != 'staff') {
          print('### 디버깅: 기존 역할(${existingData['role']})에서 직원으로 변경');
        }
      }

      // 등록 진행 중 플래그 설정 (데이터 복원 방지)
      await userRef.update({'registrationInProgress': true});

      print('### 디버깅: 핵심 필드 개별 업데이트 시작');

      // 직원 등록을 위한 완전한 데이터 세트 (기존 데이터 완전 덮어쓰기)
      final completeUserData = {
        'name': trimmedName,
        'displayName': trimmedName,
        'phoneNumber': cleanPhone,
        'role': 'staff',
        'approvalStatus': 'pending',
        'storeId': _selectedStore!['id'],
        'isRegistrationComplete': true,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
        'loginType': existingData['loginType'] ?? 'kakao',
        'createdAt':
            existingData['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
        // 매니저 관련 필드들은 제거하거나 초기화
        'businessNumber': '',
        'accountNumber': '',
        'bankName': '',
        // FCM 토큰은 유지
        if (existingData['fcmTokens'] != null)
          'fcmTokens': existingData['fcmTokens'],
      };

      print('### 디버깅: 업데이트할 데이터: $completeUserData');

      // 전체 데이터를 한 번에 설정 (덮어쓰기)
      await userRef.set(completeUserData);
      print('### 디버깅: 모든 필드 완전 덮어쓰기 완료');

      // 검증 (최대 3회 시도)
      bool verificationSuccess = false;
      for (int attempt = 1; attempt <= 3; attempt++) {
        print('### 디버깅: 검증 시도 $attempt/3');

        await Future.delayed(const Duration(milliseconds: 500));

        final verifySnapshot = await userRef.get();
        if (verifySnapshot.exists) {
          final verifyData =
              Map<String, dynamic>.from(verifySnapshot.value as Map);

          final verifyName = verifyData['name']?.toString() ?? '';
          final verifyPhone = verifyData['phoneNumber']?.toString() ?? '';
          final verifyRole = verifyData['role']?.toString() ?? '';

          print('### 디버깅: 검증 $attempt - name: "$verifyName"');
          print('### 디버깅: 검증 $attempt - phoneNumber: "$verifyPhone"');
          print('### 디버깅: 검증 $attempt - role: "$verifyRole"');

          if (verifyName == trimmedName &&
              verifyPhone == cleanPhone &&
              verifyRole == 'staff') {
            print('### 디버깅: 검증 성공 - 데이터가 올바르게 저장됨');
            verificationSuccess = true;
            break;
          } else {
            print('### 디버깅: 검증 실패 - 재시도 필요');
            if (attempt < 3) {
              // 재시도
              await userRef.set(completeUserData);
            }
          }
        }
      }

      if (!verificationSuccess) {
        throw Exception('데이터 저장 검증에 실패했습니다.');
      }

      // 매장의 pending_staffs에 추가
      final storeRef = database.ref('stores/${_selectedStore!['id']}');
      final storeSnapshot = await storeRef.get();

      if (!storeSnapshot.exists) {
        throw Exception('선택한 매장을 찾을 수 없습니다.');
      }

      print('### 디버깅: 매장 존재 확인 완료: ${_selectedStore!['id']}');

      final pendingStaffData = {
        'name': trimmedName,
        'phoneNumber': cleanPhone,
        'email': currentUser.email ?? '',
        'photoURL': currentUser.photoURL ?? '',
        'registeredAt': DateTime.now().millisecondsSinceEpoch,
      };

      print('### 디버깅: pending_staffs에 저장할 데이터: $pendingStaffData');

      final pendingStaffsRef =
          storeRef.child('pending_staffs').child(currentUser.uid);
      print(
          '### 디버깅: 저장 경로: stores/${_selectedStore!['id']}/pending_staffs/${currentUser.uid}');

      await pendingStaffsRef.set(pendingStaffData);
      print('### 디버깅: pending_staffs 저장 완료');

      // pending_staffs 저장 검증
      final pendingVerifySnapshot = await pendingStaffsRef.get();
      if (pendingVerifySnapshot.exists) {
        print(
            '### 디버깅: pending_staffs 저장 검증 성공: ${pendingVerifySnapshot.value}');
      } else {
        print('### 디버깅: pending_staffs 저장 검증 실패');
      }

      // 등록 진행 플래그 제거
      await userRef.child('registrationInProgress').remove();
      print('### 디버깅: 등록 진행 플래그 제거 완료');

      // 최종 검증 (플래그 제거 후)
      await Future.delayed(const Duration(milliseconds: 500));
      final finalSnapshot = await userRef.get();
      if (finalSnapshot.exists) {
        final finalData = finalSnapshot.value as Map<dynamic, dynamic>;
        print('### 디버깅: 최종 검증 - name: "${finalData['name']}"');
        print('### 디버깅: 최종 검증 - phoneNumber: "${finalData['phoneNumber']}"');
        print('### 디버깅: 최종 검증 - role: "${finalData['role']}"');
        print(
            '### 디버깅: 최종 검증 - approvalStatus: "${finalData['approvalStatus']}"');
        print(
            '### 디버깅: 최종 검증 - registrationInProgress: "${finalData['registrationInProgress']}"');

        // 최종 검증에서도 데이터가 손실된 경우 경고
        if (finalData['name'] != trimmedName ||
            finalData['phoneNumber'] != cleanPhone) {
          print('### 경고: 최종 검증에서 데이터 손실 감지!');
          print('### 경고: 예상 name: "$trimmedName", 실제: "${finalData['name']}"');
          print(
              '### 경고: 예상 phone: "$cleanPhone", 실제: "${finalData['phoneNumber']}"');

          // 마지막 복구 시도
          await userRef.update({
            'name': trimmedName,
            'phoneNumber': cleanPhone,
            'displayName': trimmedName,
          });
          print('### 디버깅: 마지막 복구 시도 완료');
        }
      }

      if (mounted) {
        Fluttertoast.showToast(msg: '직원 등록 신청이 완료되었습니다.\n매니저의 승인을 기다려주세요.');

        // 고객 메인 화면으로 이동
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const CustomerMainView(),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      print('직원 등록 중 오류: $e');

      // 오류 발생 시에도 등록 진행 플래그 제거
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          await FirebaseDatabase.instance
              .ref('users/${currentUser.uid}/registrationInProgress')
              .remove();
        }
      } catch (cleanupError) {
        print('플래그 정리 중 오류: $cleanupError');
      }

      if (mounted) {
        Fluttertoast.showToast(msg: '직원 등록 중 오류가 발생했습니다: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
            onPressed: _completeRegistration,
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
