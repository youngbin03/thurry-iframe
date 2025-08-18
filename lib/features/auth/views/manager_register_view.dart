import 'package:Thurry/core/services/auth_service.dart';
import 'package:Thurry/features/auth/views/check_role_view.dart';
import 'package:Thurry/features/auth/views/staff_register_view.dart';
import 'package:Thurry/features/manager/models/kakao_address_search_screen.dart';
import 'package:Thurry/features/manager/views/store_register_view.dart';
import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:Thurry/widgets/bank_selection_sheet.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../utils/phone_number_formatter.dart';
import '../../../widgets/bottom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../core/services/firebase_auth_service.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:url_launcher/url_launcher.dart';

class ManagerRegisterView extends StatefulWidget {
  final String loginType;
  final User user;
  final Map<String, dynamic>? userData;

  const ManagerRegisterView({
    super.key,
    required this.loginType,
    required this.user,
    this.userData,
  });

  @override
  State<ManagerRegisterView> createState() => _ManagerRegisterViewState();
}

class _ManagerRegisterViewState extends State<ManagerRegisterView> {
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _storeNameController = TextEditingController();
  final _storeAddressController = TextEditingController();
  final _businessNumberController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _storeDetailAddressController = TextEditingController();

  String? selectedBank;
  bool allAgreementsChecked = false;
  bool serviceAgreementChecked = true; // 필수 항목 미리 체크
  bool personalInfoChecked = true; // 필수 항목 미리 체크
  bool thirdPartyInfoChecked = true; // 필수 항목 미리 체크
  bool optionalMarketingChecked = false;
  bool _isLoading = false;

  // 이용약관 동의 url
  List<String> stringUrl = [
    "https://warp-chokeberry-e8a.notion.site/820ab1bef3b24096afb6ff834c42bdd4?pvs=4",
    "https://warp-chokeberry-e8a.notion.site/ec00f1e0ff5d49da8a7a7acfbdd664c3?pvs=4",
    "https://warp-chokeberry-e8a.notion.site/3-8692736e0ec7411b9e4867f79ba665f6?pvs=4",
    "https://warp-chokeberry-e8a.notion.site/05ab17b345294697bef55cd5ee66a05a?pvs=4"
  ];
  // 이용약관 한번만 열리게
  List<int> urlCheck = [0, 0, 0, 0];

  final List<String> bankList = [
    "KDB산업은행",
    "IBK기업은행",
    "KB국민은행",
    "하나은행",
    "수협중앙회",
    "NH농협은행",
    "우리은행",
    "SC제일은행",
    "신한은행",
    "한국씨티은행",
    "부산은행",
    "광주은행",
    "새마을금고",
    "케이뱅크",
    "카카오뱅크",
    "토스뱅크",
  ];

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
    _phoneController.addListener(() => setState(() {}));
    _emailController.addListener(() => setState(() {}));
    _storeNameController.addListener(() => setState(() {}));
    _storeAddressController.addListener(() => setState(() {}));
    _businessNumberController.addListener(() => setState(() {}));
    _accountNumberController.addListener(() => setState(() {}));
    _loadTemporaryData();
  }

  @override
  void dispose() {
    // 사용자가 이미 직원으로 등록된 경우 임시 데이터 저장하지 않음
    _checkUserRoleAndSaveTemporaryData();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _storeNameController.dispose();
    _storeAddressController.dispose();
    _businessNumberController.dispose();
    _accountNumberController.dispose();
    super.dispose();
  }

  Future<void> _checkUserRoleAndSaveTemporaryData() async {
    try {
      final database = FirebaseDatabase.instance;
      final userRef = database.ref('users/${widget.user.uid}');
      final snapshot = await userRef.get();

      if (snapshot.exists) {
        final userData = snapshot.value as Map<dynamic, dynamic>;
        final role = userData['role']?.toString() ?? '';

        // 직원으로 등록된 경우 임시 데이터 저장하지 않음
        if (role == 'staff') {
          print('사용자가 이미 직원으로 등록됨 - 임시 데이터 저장 건너뜀');
          return;
        }
      }

      // 매니저 등록 중인 경우에만 임시 데이터 저장
      await _saveTemporaryData();
    } catch (e) {
      print('사용자 역할 확인 중 오류: $e');
      // 오류 발생 시 임시 데이터 저장하지 않음 (안전한 방향으로)
    }
  }

  String? _validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return '휴대폰 번호를 입력해주세요';
    }
    final numbers = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (numbers.length != 11) {
      return '휴대폰 번호가 올바른지 확인해주세요';
    }
    if (!numbers.startsWith('010')) {
      return '010으로 시작하는 번호만 입력 가능합니다';
    }
    return null;
  }

  String? _validateBusinessNumber(String? value) {
    if (value == null || value.isEmpty) {
      return '사업자 등록번호를 입력해주세요';
    }
    final numbers = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (numbers.length != 10) {
      return '사업자 등록번호 10자리를 입력해주세요';
    }
    return null;
  }

  String? _validateAccountNumber(String? value) {
    if (value == null || value.isEmpty) {
      return '계좌번호를 입력해주세요';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
      return '숫자만 입력 가능합니다';
    }
    if (value.length < 10 || value.length > 14) {
      return '올바른 계좌번호를 입력해주세요';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return '이메일을 입력해주세요';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return '올바른 이메일 형식이 아닙니다';
    }
    return null;
  }

  void _toggleAllAgreements(bool? value) {
    setState(() {
      allAgreementsChecked = value ?? false;
      serviceAgreementChecked = allAgreementsChecked;
      personalInfoChecked = allAgreementsChecked;
      thirdPartyInfoChecked = allAgreementsChecked;
      optionalMarketingChecked = allAgreementsChecked;
    });
  }

  void _updateAllAgreementsStatus() {
    // 모든 항목이 체크되어 있으면 전체 동의 체크
    allAgreementsChecked = serviceAgreementChecked &&
        personalInfoChecked &&
        thirdPartyInfoChecked &&
        optionalMarketingChecked;
  }

  Future<void> _handleRegistration() async {
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _formKey = GlobalKey<FormState>();
      });
      Fluttertoast.showToast(msg: '필수 항목을 모두 입력해주세요.');
      return;
    }

    if (selectedBank == null ||
        !serviceAgreementChecked ||
        !personalInfoChecked ||
        !thirdPartyInfoChecked) {
      Fluttertoast.showToast(msg: '필수 항목을 모두 입력해주세요.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final firebaseAuth =
          Provider.of<FirebaseAuthService>(context, listen: false);
      await firebaseAuth.updateUserProfile(_nameController.text);

      final cleanPhoneNumber =
          _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final cleanBusinessNumber =
          _businessNumberController.text.replaceAll(RegExp(r'[^0-9]'), '');
      //final fullAddress = _storeAddressController.text.trim() + " " + _storeDetailAddressController.text.trim();

      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${widget.user.uid}");
      await userRef.update({
        "name": _nameController.text,
        "phoneNumber": cleanPhoneNumber,
        "email": _emailController.text,
        "storeName": _storeNameController.text,
        "storeAddress": _storeAddressController
            .text, //구글은 상세 주소가 잘 안받아와져서 일단 지번으로 위치 추적하기로함
        "businessNumber": cleanBusinessNumber,
        "bankName": selectedBank,
        "accountNumber": _accountNumberController.text,
        "marketingAgreed": optionalMarketingChecked,
        "role": "manager",
        "loginType": widget.loginType,
        "isRegistrationComplete": false,
        "registrationStep": "store_register",
        "createdAt": ServerValue.timestamp,
        "updatedAt": ServerValue.timestamp,
      });

      await _saveStoreRegistrationProgress();

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StoreRegisterView(
              user: widget.user,
              storeName: _storeNameController.text,
              storeAddress: _storeAddressController.text,
            ),
          ),
        );
      }
    } catch (e) {
      print('회원가입 에러: $e');
      Fluttertoast.showToast(msg: '회원가입에 실패했습니다.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // 이용약관 url
  void _openLink(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch $url';
    }
  }

  Widget _buildAgreementTile(
    BuildContext context,
    String title,
    int idx,
    bool value,
    Function(bool?) onChanged, {
    bool isRequired = false,
  }) {
    final typo = context.typo;
    final color = context.color;

    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      title: Row(
        children: [
          if (isRequired)
            Text(
              '(필수) ',
              style: typo.body2.copyWith(color: color.primary),
            ),
          GestureDetector(
            onTap: () {
              String url = stringUrl[idx];
              if (urlCheck[idx] == 0) {
                urlCheck[idx] = 1;
                _openLink(url);
              }
            },
            child: Text(
              title,
              style: typo.body1.copyWith(
                color: color.text,
              ),
            ),
          ),
        ],
      ),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      activeColor: color.primary,
      side: BorderSide(
        color: color.onHintContainer,
        width: 1.5,
      ),
      checkboxShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
      ),
      dense: true,
      visualDensity: const VisualDensity(vertical: -2),
    );
  }

  Widget _buildBankSelection(AppColor color, AppTypo typo) {
    return InkWell(
      onTap: () async {
        final selected = await showModalBottomSheet<String>(
          context: context,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          builder: (context) => BankSelectionSheet(
            bankList: bankList,
            selectedBank: selectedBank,
          ),
        );
        if (selected != null) {
          setState(() => selectedBank = selected);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selectedBank != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 0),
              child: Text(
                '은행 선택',
                style: typo.body2.copyWith(
                  color: color.onHintContainer,
                ),
              ),
            ),
          Container(
            height: 56,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: selectedBank != null ? color.primary : color.hint,
                  width: selectedBank != null ? 2.5 : 1.0,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  selectedBank ?? '은행 선택',
                  style: typo.headline4.copyWith(
                    color: selectedBank != null ? color.text : color.hint,
                    fontWeight: selectedBank != null ? typo.semiBold : null,
                  ),
                ),
                Icon(Icons.arrow_drop_down, color: color.hint),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveStoreRegistrationProgress() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseDatabase.instance
          .ref('storeRegistrationProgress/${user.uid}')
          .set({
        'businessInfo': {
          'businessNumber': _businessNumberController.text,
          'accountNumber': _accountNumberController.text,
          'bankName': selectedBank,
        },
        'storeInfo': {
          'name': _storeNameController.text,
          'address': _storeAddressController.text,
        },
        'agreements': {
          'service': serviceAgreementChecked,
          'personal': personalInfoChecked,
          'thirdParty': thirdPartyInfoChecked,
        },
        'timestamp': ServerValue.timestamp,
      });
    }
  }

  Future<void> _saveTemporaryData() async {
    final user = widget.user;
    final database = FirebaseDatabase.instance;
    final userRef = database.ref('users/${user.uid}');

    await userRef.update({
      'name': _nameController.text,
      'phoneNumber': _phoneController.text,
      'businessNumber': _businessNumberController.text,
      'bankName': selectedBank,
      'accountNumber': _accountNumberController.text,
      'email': _emailController.text,
      'isTemporary': true, // 임시 저장 표시
    });
  }

  Future<void> _loadTemporaryData() async {
    if (widget.userData != null) {
      setState(() {
        _nameController.text = widget.userData!['name'] ?? '';
        _phoneController.text = widget.userData!['phoneNumber'] ?? '';
        _businessNumberController.text =
            widget.userData!['businessNumber'] ?? '';
        selectedBank = widget.userData!['bankName'];
        _accountNumberController.text = widget.userData!['accountNumber'] ?? '';
        _emailController.text = widget.userData!['email'] ?? '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final typo = context.typo;
    final color = context.color;

    return Stack(
      children: [
        GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            appBar: AppBar(
              leading: IconButton(
                icon: Transform.scale(
                  scaleX: -1,
                  child: SvgPicture.asset(
                    'assets/icons/chevron-right.svg',
                    colorFilter: ColorFilter.mode(
                      color.subtext,
                      BlendMode.srcIn,
                    ),
                    width: 32,
                    height: 32,
                  ),
                ),
                onPressed: () => Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        CheckRoleView(
                      loginType: widget.loginType,
                    ),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                      const begin = Offset(-1.0, 0.0);
                      const end = Offset.zero;
                      const curve = Curves.easeInOut;
                      var tween = Tween(begin: begin, end: end)
                          .chain(CurveTween(curve: curve));
                      var offsetAnimation = animation.drive(tween);
                      return SlideTransition(
                          position: offsetAnimation, child: child);
                    },
                    transitionDuration: const Duration(milliseconds: 200),
                  ),
                ),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      Text('사장님 정보를\n입력해주세요', style: typo.headline1),
                      const SizedBox(height: 16),
                      Text(
                        '가게 정보는 나중에 수정할 수 있어요 👍',
                        style: typo.headline4
                            .copyWith(color: color.onHintContainer),
                      ),
                      const SizedBox(height: 16),

                      // 직원 가입 정보를 여기로 이동 (한 줄로 배치)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: color.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '매장 직원이신가요?',
                              style: typo.subtitle1.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => StaffRegisterView(
                                      loginType: widget.loginType,
                                      user: widget.user,
                                    ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: color.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                              ),
                              child: Text(
                                '직원으로 가입하기',
                                style: typo.body1.copyWith(
                                  color: color.onPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // 개인 정보 섹션
                      Text('사장님 정보', style: typo.headline4),
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: _nameController,
                        hintText: '이름',
                      ),
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: _phoneController,
                        hintText: '휴대폰 번호',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                          PhoneNumberFormatter(),
                        ],
                        validator: _validatePhoneNumber,
                      ),
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: _emailController,
                        hintText: '이메일',
                        keyboardType: TextInputType.emailAddress,
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: 40),

                      // 가게 정보 섹션
                      Text('매장 정보', style: typo.headline4),
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: _storeNameController,
                        hintText: '상호명',
                      ),
                      const SizedBox(height: 24),
                      // 기존의 매장 주소 입력 위젯을 아래와 같이 수정합니다.
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: _storeAddressController,
                        hintText: '매장 주소 검색',
                        readOnly: true,
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => KakaoAddressSearchScreen(),
                            ),
                          );
                          if (result != null && result is String) {
                            setState(() {
                              _storeAddressController.text = result;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      // 추가: 상세주소 입력 필드
                      CustomTextField(
                        controller: _storeDetailAddressController,
                        hintText: '상세주소 입력',
                      ),
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: _businessNumberController,
                        hintText: '사업자 등록번호',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        validator: _validateBusinessNumber,
                      ),
                      const SizedBox(height: 40),
                      Text('계좌 정보', style: typo.subtitle1),
                      const SizedBox(height: 24),
                      _buildBankSelection(color, typo),
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: _accountNumberController,
                        hintText: '계좌번호',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        validator: _validateAccountNumber,
                      ),

                      const SizedBox(height: 40),

                      // 약관 동의 섹션 개선
                      Container(
                        decoration: BoxDecoration(
                          color: color.inactiveContainer.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            // 약관 전체 동의
                            CheckboxListTile(
                              value: allAgreementsChecked,
                              onChanged: _toggleAllAgreements,
                              title: Text(
                                '약관 전체 동의',
                                style: typo.headline4
                                    .copyWith(fontWeight: typo.semiBold),
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              activeColor: color.primary,
                              side: BorderSide(
                                color: color.onHintContainer,
                                width: 2,
                              ),
                              checkboxShape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            Divider(
                                color: color.hint.withOpacity(0.5), height: 1),

                            // 필수 약관들
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                children: [
                                  _buildAgreementTile(
                                    context,
                                    '서비스 이용약관 동의',
                                    0,
                                    serviceAgreementChecked,
                                    (value) {
                                      setState(() {
                                        serviceAgreementChecked =
                                            value ?? false;
                                        if (!value!)
                                          allAgreementsChecked = false;
                                        _updateAllAgreementsStatus();
                                      });
                                    },
                                    isRequired: true,
                                  ),
                                  _buildAgreementTile(
                                    context,
                                    '개인정보 수집 및 이용 동의',
                                    1,
                                    personalInfoChecked,
                                    (value) {
                                      setState(() {
                                        personalInfoChecked = value ?? false;
                                        if (!value!)
                                          allAgreementsChecked = false;
                                        _updateAllAgreementsStatus();
                                      });
                                    },
                                    isRequired: true,
                                  ),
                                  _buildAgreementTile(
                                    context,
                                    '개인정보 제3자 제공 동의',
                                    2,
                                    thirdPartyInfoChecked,
                                    (value) {
                                      setState(() {
                                        thirdPartyInfoChecked = value ?? false;
                                        if (!value!)
                                          allAgreementsChecked = false;
                                        _updateAllAgreementsStatus();
                                      });
                                    },
                                    isRequired: true,
                                  ),
                                  _buildAgreementTile(
                                    context,
                                    '마케팅 정보 수신 동의',
                                    3,
                                    optionalMarketingChecked,
                                    (value) {
                                      setState(() {
                                        optionalMarketingChecked =
                                            value ?? false;
                                        if (!value!)
                                          allAgreementsChecked = false;
                                        _updateAllAgreementsStatus();
                                      });
                                    },
                                    isRequired: false,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 하단 여백 추가 - 플로팅 버튼이 콘텐츠를 가리지 않도록
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerDocked,
            floatingActionButton: BottomButton(
              text: '등록하기',
              onPressed: _handleRegistration,
              isEnabled: _nameController.text.isNotEmpty &&
                  _phoneController.text.isNotEmpty &&
                  _emailController.text.isNotEmpty &&
                  _storeNameController.text.isNotEmpty &&
                  _storeAddressController.text.isNotEmpty &&
                  _businessNumberController.text.isNotEmpty &&
                  _accountNumberController.text.isNotEmpty &&
                  selectedBank != null &&
                  serviceAgreementChecked &&
                  personalInfoChecked &&
                  thirdPartyInfoChecked,
            ),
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
}
