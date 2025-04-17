import 'dart:async';
import 'package:Thurry/core/services/auth_service.dart';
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
  final _verificationCodeController = TextEditingController();
  final _searchController = TextEditingController();

  bool _isSearching = false;
  bool _isVerificationCodeSent = false;
  bool _isVerified = false;
  String _verificationId = '';
  String? _verificationError;
  int _timeLeft = 180; // 3분
  Timer? _timer;
  Map<String, dynamic>? _selectedStore;

  List<Map<String, dynamic>> _searchResults = [];

  // 임시 매장 데이터
  final List<Map<String, dynamic>> _dummyStores = [
    {'id': '1', 'name': '떠리 강남점', 'address': '서울 강남구 테헤란로 123'},
    {'id': '2', 'name': '떠리 홍대점', 'address': '서울 마포구 와우산로 48'},
    {'id': '3', 'name': '떠리 신촌점', 'address': '서울 서대문구 연세로 12'},
    {'id': '4', 'name': '떠리 건대점', 'address': '서울 광진구 능동로 120'},
    {'id': '5', 'name': '떠리 명동점', 'address': '서울 중구 명동길 74'},
  ];

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
    _phoneController.addListener(() => setState(() {}));
    _verificationCodeController.addListener(() => setState(() {}));
    _searchController.addListener(_handleSearch);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _verificationCodeController.dispose();
    _searchController.dispose();
    _timer?.cancel();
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
      // Firebase Realtime Database에서 stores 경로 참조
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

      // 모든 매장 ID를 순회하며 검색
      storesSnapshot.children.forEach((storeSnapshot) {
        final storeData = storeSnapshot.value as Map<dynamic, dynamic>;
        final storeName = storeData['name']?.toString().toLowerCase() ?? '';
        final storeAddress =
            storeData['address']?.toString().toLowerCase() ?? '';

        // 이름 또는 주소에 검색어가 포함된 경우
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

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _timeLeft = 180;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_timeLeft > 0) {
          _timeLeft--;
        } else {
          _timer?.cancel();
        }
      });
    });
  }

  String formatTimeLeft() {
    final minutes = (_timeLeft / 60).floor();
    final seconds = _timeLeft % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _handleVerificationRequest() async {
    if (_phoneController.text.isEmpty) {
      Fluttertoast.showToast(msg: '휴대폰 번호를 입력해주세요.');
      return;
    }

    setState(() {
      _isVerificationCodeSent = true;
      _verificationError = null;
    });

    // 전화번호 인증 요청 시뮬레이션
    _startTimer();

    // 실제로는 여기서 Firebase Authentication을 사용하여 인증번호 전송
    // AuthService 사용 예시 (실제 구현은 요청대로 생략)
    // final authService = Provider.of<AuthService>(context, listen: false);
    // await authService.verifyPhoneNumber(...)

    Fluttertoast.showToast(msg: '인증번호가 전송되었습니다.');
  }

  Future<void> _verifyCode() async {
    setState(() {
      _verificationError = null;
    });

    if (_timeLeft <= 0) {
      setState(() {
        _verificationError = '인증번호가 만료되었습니다. 재발송해 주세요.';
      });
      return;
    }

    final code = _verificationCodeController.text.trim();
    if (code.length != 6) {
      setState(() {
        _verificationError = '인증번호 6자리를 입력해주세요.';
      });
      return;
    }

    // 인증 시뮬레이션 - 실제로는 Firebase Authentication 사용
    // 테스트를 위해 "123456"을 인증 코드로 사용
    if (code == "123456") {
      setState(() {
        _isVerified = true;
        _verificationError = null;
        _timer?.cancel();
      });
      Fluttertoast.showToast(msg: '인증이 완료되었습니다.');
    } else {
      setState(() {
        _verificationError = '인증번호가 올바르지 않습니다.';
      });
    }
  }

  Future<void> _completeRegistration() async {
    if (!_formKey.currentState!.validate() || _selectedStore == null) {
      Fluttertoast.showToast(msg: '모든 필수 정보를 입력해주세요.');
      return;
    }

    // 여기서 Firebase에 직원 정보 등록 (실제 구현은 요청대로 생략)

    Fluttertoast.showToast(msg: '${_selectedStore!['name']} 직원으로 등록이 완료되었습니다.');

    // 등록 완료 후 메인 화면으로 이동
    if (mounted) {
      Navigator.popUntil(context, (route) => route.isFirst);
      // 실제로는 직원 메인 화면으로 이동
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 매장이 선택되지 않았을 때만 검색 UI 표시
                    if (_selectedStore == null) ...[
                      _buildSearchBar(),
                    ] else ...[
                      // 선택된 매장 정보 표시
                      Row(
                        children: [
                          Text(
                            '선택한 매장',
                            style: context.typo.subtitle1.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          // 매장 재선택 버튼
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

                      const SizedBox(height: 24),
                      Text(
                        '휴대폰 번호',
                        style: context.typo.subtitle1.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: CustomTextField(
                              controller: _phoneController,
                              hintText: '숫자만 입력',
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                PhoneNumberFormatter(),
                              ],
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return '휴대폰 번호를 입력해주세요';
                                }
                                final numbers =
                                    value.replaceAll(RegExp(r'[^0-9]'), '');
                                if (numbers.length != 11) {
                                  return '휴대폰 번호가 올바른지 확인해주세요';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _isVerified
                                  ? null
                                  : _handleVerificationRequest,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isVerified
                                    ? context.color.hintContainer
                                    : context.color.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                              ),
                              child: Text(
                                _isVerified
                                    ? '인증완료'
                                    : (_isVerificationCodeSent
                                        ? '재요청'
                                        : '인증요청'),
                                style: context.typo.body1.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (_isVerificationCodeSent && !_isVerified) ...[
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CustomTextField(
                                    controller: _verificationCodeController,
                                    hintText: '인증번호 6자리',
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(6),
                                    ],
                                    suffixWidget: Text(
                                      formatTimeLeft(),
                                      style: TextStyle(
                                        color: context.color.tertiary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (_verificationError != null)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          top: 8.0, left: 4.0),
                                      child: Text(
                                        _verificationError!,
                                        style: TextStyle(
                                          color: context.color.tertiary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _verifyCode,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: context.color.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                child: Text(
                                  '인증하기',
                                  style: context.typo.body1.copyWith(
                                    color: context.color.onPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 32),
                      Text(
                        '확인사항',
                        style: context.typo.subtitle1.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.color.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: context.color.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '매장 직원 등록은 매장 관리자의 승인이 필요합니다.',
                                    style: context.typo.body2.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '등록 신청 후 매장 관리자가 승인하면 로그인이 가능합니다. 승인 결과는 입력하신 전화번호로 문자 메시지가 발송됩니다.',
                              style: context.typo.body2.copyWith(
                                color: context.color.subtext,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 100), // 하단 버튼 공간 확보
                  ],
                ),
              ),
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: BottomButton(
          text: '직원 등록 신청하기',
          onPressed: () {
            if (_isVerified) {
              _completeRegistration();
            }
          },
          isEnabled: _isVerified &&
              _nameController.text.isNotEmpty &&
              _selectedStore != null,
        ));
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
