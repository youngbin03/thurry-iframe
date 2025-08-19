import 'dart:async';
import 'dart:io';
import 'package:Thurry/core/services/auth_service.dart';
import 'package:Thurry/features/auth/views/check_role_view.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../services/theme_service.dart';
import '../../../utils/phone_number_formatter.dart';
import '../../../widgets/bottom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/signup_success_dialog.dart';
import '../../../core/services/firebase_auth_service.dart';
import 'package:firebase_database/firebase_database.dart';

class CustomerRegisterView extends StatefulWidget {
  final String loginType;
  final User user; // 소셜 로그인으로 이미 생성된 User 객체
  final Map<String, dynamic>? userData;

  const CustomerRegisterView({
    super.key,
    required this.loginType,
    required this.user,
    this.userData,
  });

  @override
  State<CustomerRegisterView> createState() => _CustomerRegisterViewState();
}

class _CustomerRegisterViewState extends State<CustomerRegisterView>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();

  // 입력 컨트롤러
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _verificationCodeController = TextEditingController();

  // 포커스 노드
  final _nameFocusNode = FocusNode();

  // 인증 관련 상태
  bool _isVerificationCodeSent = false;
  String? _verificationError;
  String _verificationId = '';
  bool _isRequestingVerification = false;

  // 타이머
  Timer? _timer;
  int _timeLeft = 180; // 3분

  // AuthService
  final AuthService _authService = AuthService();

  // 약관 동의 상태
  bool allAgreementsChecked = false;
  bool serviceAgreementChecked = true; // 필수 항목 미리 체크
  bool personalInfoChecked = true; // 필수 항목 미리 체크
  bool thirdPartyInfoChecked = true; // 필수 항목 미리 체크
  bool optionalMarketingChecked = false;
  bool _isVerified = false;
  bool _isCompletingRegistration = false; // 가입 완료 처리 중 상태

  // 이용약관 동의 url
  List<String> stringUrl = [
    "https://warp-chokeberry-e8a.notion.site/820ab1bef3b24096afb6ff834c42bdd4?pvs=4",
    "https://warp-chokeberry-e8a.notion.site/ec00f1e0ff5d49da8a7a7acfbdd664c3?pvs=4",
    "https://warp-chokeberry-e8a.notion.site/3-8692736e0ec7411b9e4867f79ba665f6?pvs=4",
    "https://warp-chokeberry-e8a.notion.site/05ab17b345294697bef55cd5ee66a05a?pvs=4"
  ];

  // 이용약관 한번만 열리게
  List<int> urlCheck = [0, 0, 0, 0];

  final _scrollController = ScrollController();
  double? _lastKeyboardHeight;

  // 테스트용 상수 추가
  static const String TEST_PHONE_NUMBER = "01081143128"; // 현재 테스트하는 번호로 변경
  static const String TEST_VERIFICATION_CODE = "030610";

  @override
  void initState() {
    super.initState();
    _loadExistingData();
    WidgetsBinding.instance.addObserver(this);
    _nameController.addListener(() => setState(() {}));
    _phoneController.addListener(() {
      setState(() {});
      // Android에서는 전화번호 입력 시 자동으로 인증 완료 처리
      if (Platform.isAndroid && _phoneController.text.isNotEmpty) {
        _isVerified = true;
      }
    });
    _verificationCodeController.addListener(() => setState(() {}));

    // 화면이 완전히 로드된 후 이름 필드에 포커스
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _nameFocusNode.requestFocus();
    });

    // Android에서는 전화번호 인증을 건너뛰고 바로 약관 동의로 이동
    if (Platform.isAndroid) {
      _isVerified = true;
    }
  }

  @override
  void dispose() {
    // 임시 데이터 저장
    _saveRegistrationProgress();
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _verificationCodeController.dispose();
    _nameFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    //print('Keyboard height: $bottomInset');
    //print('Scroll position: ${_scrollController.position.pixels}');
    //print('Max scroll extent: ${_scrollController.position.maxScrollExtent}');

    if (bottomInset != _lastKeyboardHeight) {
      _lastKeyboardHeight = bottomInset;
      if (bottomInset > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scrollController.hasClients) {
            final newPosition =
                _scrollController.position.pixels + bottomInset + 16;
            print('New scroll position: $newPosition');

            _scrollController.jumpTo(
              newPosition.clamp(
                  0.0, _scrollController.position.maxScrollExtent),
            );
          }
        });
      }
    }
  }

//재전송 알림창
  void _showResendVerificationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('인증번호 재전송'),
        content: Text('인증번호를 다시 전송하겠습니다. 계속하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('취소'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _handleVerificationRequest();
            },
            child: Text('확인'),
          ),
        ],
      ),
    );
  }

  //==================== 타이머 관련 ====================
  void _startTimer() {
    _timer?.cancel();
    _timeLeft = 180;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        timer.cancel();
        //setState(() => _isVerificationCodeSent = false);
      }
    });
  }

  String _formatTimeLeft() {
    final minutes = (_timeLeft / 60).floor();
    final seconds = _timeLeft % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  //==================== (1) 인증번호 요청 ====================
  Future<void> _handleVerificationRequest() async {
    print('🔍 [CustomerRegister] _handleVerificationRequest 시작');
    print(
        '🔍 [CustomerRegister] _isRequestingVerification: $_isRequestingVerification');
    if (_isRequestingVerification) {
      print('🔍 [CustomerRegister] 이미 인증번호 요청 중이므로 리턴');
      return;
    }

    setState(() {
      _isRequestingVerification = true;
      _verificationError = null;
      // 인증번호 요청 즉시 인증번호 입력 필드 초기화
      _verificationCodeController.clear();
    });
    print(
        '🟡 [CustomerRegister] setState 완료 - _isRequestingVerification: $_isRequestingVerification');

    // 전화번호 정리
    final rawNumber = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    print('🟡 [CustomerRegister] 전화번호 정리: "$rawNumber"');
    if (rawNumber.length != 11 || !rawNumber.startsWith('010')) {
      print('🔴 [CustomerRegister] 잘못된 전화번호 형식');
      setState(() {
        _verificationError = '올바른 휴대폰 번호를 입력해주세요';
        _isRequestingVerification = false;
      });
      return;
    }

    // 테스트 전화번호 확인
    if (rawNumber == TEST_PHONE_NUMBER) {
      // 테스트 전화번호일 경우 실제 인증 요청 없이 UI만 변경
      print('🟢 [CustomerRegister] 테스트 전화번호 사용 - UI 상태만 변경');
      setState(() {
        _verificationId = 'test-verification-id';
        _isVerificationCodeSent = true;
        _isRequestingVerification = false;
      });
      print(
          '🟢 [CustomerRegister] 테스트 상태 업데이트: _isVerificationCodeSent=true, _isRequestingVerification=false');
      _startTimer();
      return;
    }

    final phoneNumber = '+82${rawNumber.substring(1)}';
    print('🟡 [CustomerRegister] Firebase 인증 시작: $phoneNumber');

    try {
      // 문자 전송
      print('🟡 [CustomerRegister] _authService.verifyPhoneNumber 호출');
      await _authService.verifyPhoneNumber(
        phoneNumber,
        (String verificationId, int? resendToken) {
          // codeSent 콜백
          print(
              '🟢 [CustomerRegister] 인증번호 전송 성공 - verificationId: $verificationId');
          setState(() {
            _verificationId = verificationId;
            _isVerificationCodeSent = true;
            _isRequestingVerification = false;
          });
          print(
              '🟢 [CustomerRegister] 상태 업데이트: _isVerificationCodeSent=true, _isRequestingVerification=false');
          _startTimer();
        },
        (String verificationId) {
          // codeAutoRetrievalTimeout 콜백
          setState(() {
            _verificationId = verificationId;
            _isRequestingVerification = false;
          });
        },
      );
    } catch (e) {
      print('🔴 [CustomerRegister] 인증번호 전송 오류: $e');
      setState(() {
        _verificationError = '인증번호 전송 중 오류: $e';
        _isRequestingVerification = false;
      });
      print(
          '🔴 [CustomerRegister] 오류 처리 완료 - _isRequestingVerification: $_isRequestingVerification');
    }
  }

  //==================== (2) 인증번호 검증 ====================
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

    if (_verificationId.isEmpty) {
      setState(() {
        _verificationError = '인증 요청이 필요합니다.';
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

    // 테스트 코드 검증
    final rawNumber = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawNumber == TEST_PHONE_NUMBER && code == TEST_VERIFICATION_CODE) {
      setState(() {
        _isVerified = true;
        _verificationError = null;
      });
      return;
    }

    try {
      // 인증 번호 검증 및 기존 계정 ID 확인
      final existingUserId =
          await _authService.verifyCode(_verificationId, code);

      if (existingUserId != null) {
        // 기존 사용자 ID가 있으면 해당 계정으로 전환
        await _handleExistingAccount(existingUserId, widget.userData!);
      } else {
        // 인증 성공, 신규 사용자
        setState(() {
          _isVerified = true;
          _verificationError = null;
        });
      }
    } catch (e) {
      setState(() {
        _verificationError = '인증 과정에서 오류가 발생했습니다: $e';
      });
    }
  }

  // 기존 계정으로 전환하는 처리
  Future<void> _handleExistingAccount(
      String existingUserId, Map<dynamic, dynamic> userData) async {
    try {
      // 1. 인증 credential 생성
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: _verificationCodeController.text.trim(),
      );

      // 2. 현재 사용자 로그아웃
      await FirebaseAuth.instance.signOut();

      // 3. 인증된 전화번호로 바로 로그인 (소셜 로그인 과정 없이)
      await FirebaseAuth.instance.signInWithCredential(credential);

      // 4. 메인 화면으로 이동
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const CustomerMainView()),
          (route) => false,
        );
      }
    } catch (e) {
      setState(() {
        _verificationError = '계정 전환 중 오류가 발생했습니다: $e';
      });
    }
  }

  //==================== 유효성 검사 ====================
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

  bool get _isPhoneNumberValid {
    final phoneNumber = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final isValid = phoneNumber.length == 11 && phoneNumber.startsWith('010');
    print('🔍 [CustomerRegister] 전화번호 유효성 검사: "$phoneNumber" -> $isValid');
    return isValid;
  }

  bool get _isVerificationCodeValid {
    // 인증번호 요청 중이거나, 인증번호가 전송되지 않았거나, 인증번호가 6자리가 아니면 비활성화
    final isValid = !_isRequestingVerification &&
        _isVerificationCodeSent &&
        _verificationCodeController.text.length == 6;
    print(
        '🔍 [CustomerRegister] 인증번호 유효성: 요청중($_isRequestingVerification), 전송됨($_isVerificationCodeSent), 코드길이(${_verificationCodeController.text.length}) -> $isValid');
    return isValid;
  }

  // 이용약관 url 열기
  void _openLink(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch $url';
    }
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

  Future<void> _handleInitialRegistration() async {
    try {
      final userRef = FirebaseDatabase.instance.ref('users/${widget.user.uid}');
      await userRef.set({
        'role': 'customer',
        'registrationStep': 'phone_verification',
        'isRegistrationComplete': false,
        'loginType': widget.loginType,
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });
    } catch (e) {
      print('초기 회원가입 데이터 생성 실패: $e');
    }
  }

  Future<void> _completeRegistration() async {
    // 이미 처리 중이면 리턴
    if (_isCompletingRegistration) {
      print('🔄 [CustomerRegister] 이미 가입 완료 처리 중입니다.');
      return;
    }

    setState(() {
      _isCompletingRegistration = true;
    });

    try {
      final user = widget.user;
      final database = FirebaseDatabase.instance;
      final userRef = database.ref('users/${user.uid}');

      // 전화번호 정리 (Android에서도 입력받은 전화번호 저장)
      final phoneNumber =
          _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');

      print('🚀 [CustomerRegister] 가입 완료 처리 시작');

      // 사용자 정보 업데이트
      await userRef.update({
        'name': _nameController.text, // 이름 추가
        'phoneNumber': phoneNumber,
        'isRegistrationComplete': true,
        'role': 'customer',
        'loginType': widget.loginType,
        'marketingAgreed': optionalMarketingChecked,
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });

      // FirebaseAuth의 displayName도 업데이트
      await user.updateDisplayName(_nameController.text);

      // FCM 토큰 업데이트
      final authService =
          Provider.of<FirebaseAuthService>(context, listen: false);
      await authService.updateFcmToken();

      print('✅ [CustomerRegister] 가입 완료 처리 성공');

      // 축하 화면 표시
      if (mounted) {
        await showSignupSuccessDialog(context);
      }
    } catch (e) {
      print('❌ [CustomerRegister] 회원가입 완료 중 오류 발생: $e');
      if (mounted) {
        setState(() {
          _isCompletingRegistration = false; // 오류 시 상태 초기화
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('회원가입 처리 중 오류가 발생했습니다.')),
        );
      }
    }
  }

  Future<void> _loadExistingData() async {
    if (widget.userData != null) {
      setState(() {
        _nameController.text = widget.userData!['name'] ?? '';
        _phoneController.text = widget.userData!['phoneNumber'] ?? '';

        final agreements = widget.userData!['agreements'];
        if (agreements != null) {
          serviceAgreementChecked = agreements['service'] ?? false;
          personalInfoChecked = agreements['privacy'] ?? false;
          thirdPartyInfoChecked = agreements['thirdParty'] ?? false;
          optionalMarketingChecked = agreements['marketing'] ?? false;
        }
      });
    }
  }

  Future<void> _saveRegistrationProgress() async {
    if (!_isVerified) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseDatabase.instance
            .ref('registrationProgress/${user.uid}')
            .set({
          'phoneNumber': _phoneController.text,
          'isVerified': _isVerified,
          'agreements': {
            'service': serviceAgreementChecked,
            'personal': personalInfoChecked,
            'thirdParty': thirdPartyInfoChecked,
            'marketing': optionalMarketingChecked,
          },
          'timestamp': ServerValue.timestamp,
        });
      }
    }
  }

  Future<void> _restoreRegistrationProgress() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final snapshot = await FirebaseDatabase.instance
          .ref('registrationProgress/${user.uid}')
          .get();

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        setState(() {
          _phoneController.text = data['phoneNumber'] ?? '';
          _isVerified = data['isVerified'] ?? false;
          final agreements = data['agreements'] as Map<dynamic, dynamic>;
          serviceAgreementChecked = agreements['service'] ?? false;
          personalInfoChecked = agreements['personal'] ?? false;
          thirdPartyInfoChecked = agreements['thirdParty'] ?? false;
          optionalMarketingChecked = agreements['marketing'] ?? false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;
    final typo = context.typo;
    final color = context.color;
    final theme = context.watch<ThemeService>().theme;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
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
            onPressed: () => Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (ctx, animation, secondaryAnimation) =>
                    CheckRoleView(loginType: widget.loginType),
                transitionsBuilder:
                    (ctx, animation, secondaryAnimation, child) {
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
        ),
        resizeToAvoidBottomInset: false,
        body: SingleChildScrollView(
          controller: _scrollController,
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: bottomPadding + 160,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Text('회원정보를\n입력해주세요', style: typo.headline1),
                const SizedBox(height: 16),
                Text(
                  '이름대신 닉네임 사용도 가능해요! 😎',
                  style: typo.headline4.copyWith(color: color.onHintContainer),
                ),
                const SizedBox(height: 48),

                // 이름(또는 닉네임) 입력
                CustomTextField(
                  controller: _nameController,
                  focusNode: _nameFocusNode,
                  hintText: '이름(닉네임)',
                ),
                const SizedBox(height: 24),

                // 전화번호 입력 (필수 항목 명시)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 전화번호 라벨
                    Row(
                      children: [
                        Text(
                          '휴대폰 번호',
                          style: typo.body1.copyWith(
                            color: color.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '필수',
                            style: typo.body2.copyWith(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // 수집 목적 설명
                    Text(
                      '서비스 이용 및 고객 지원, 주문 알림 목적으로 수집됩니다.',
                      style: typo.body2.copyWith(
                        color: color.onHintContainer,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 전화번호 입력 필드
                    Row(
                      children: [
                        Expanded(
                          flex: 7,
                          child: CustomTextField(
                            controller: _phoneController,
                            hintText: '010-0000-0000',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(11),
                              PhoneNumberFormatter(),
                            ],
                            validator: _validatePhoneNumber,
                          ),
                        ),
                        // Android가 아니고 인증번호가 전송된 경우에만 재발송 버튼 표시
                        if (!Platform.isAndroid && _isVerificationCodeSent) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 4,
                            child: Column(
                              children: [
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: !_isRequestingVerification
                                        ? () => _showResendVerificationDialog(
                                            context)
                                        : null,
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 4),
                                      backgroundColor: Colors.transparent,
                                      disabledBackgroundColor: color.background,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        side: BorderSide(
                                          color: color.primary,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '인증번호 재발송',
                                          style: typo.body2
                                              .copyWith(color: color.primary),
                                        ),
                                        // 남은 시간이 있으면 표시 (타이머는 계속 진행될 수 있음)
                                        if (_timeLeft > 0)
                                          Text(
                                            _formatTimeLeft(),
                                            style: typo.body1
                                                .copyWith(color: color.primary),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Android가 아니고 인증번호가 전송된 경우에만 인증번호 입력 필드 표시
                if (!Platform.isAndroid && _isVerificationCodeSent) ...[
                  CustomTextField(
                    controller: _verificationCodeController,
                    hintText: '인증번호 6자리 입력',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      _VerificationCodeFormatter(),
                    ],
                    errorText: _verificationError,
                  ),
                  const SizedBox(height: 16),
                ],

                if (_isVerified) ...[
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: color.inactiveContainer.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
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
                        Divider(color: color.hint.withOpacity(0.5), height: 1),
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
                                    serviceAgreementChecked = value ?? false;
                                    if (!value!) allAgreementsChecked = false;
                                    // 필수 항목이 모두 체크되고 선택 항목도 체크되면 전체 동의 체크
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
                                    if (!value!) allAgreementsChecked = false;
                                    // 필수 항목이 모두 체크되고 선택 항목도 체크되면 전체 동의 체크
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
                                    if (!value!) allAgreementsChecked = false;
                                    // 필수 항목이 모두 체크되고 선택 항목도 체크되면 전체 동의 체크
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
                                    optionalMarketingChecked = value ?? false;
                                    if (!value!) allAgreementsChecked = false;
                                    // 필수 항목이 모두 체크되고 선택 항목도 체크되면 전체 동의 체크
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
                ],
              ],
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: BottomButton(
          text: _isVerified
              ? '가입 완료하기'
              : (Platform.isAndroid
                  ? '가입 완료하기'
                  : (_isVerificationCodeSent ? '인증하기' : '인증번호 요청하기')),
          onPressed: _isVerified
              ? (serviceAgreementChecked &&
                      personalInfoChecked &&
                      thirdPartyInfoChecked
                  ? () async {
                      FocusScope.of(context).unfocus();
                      await _completeRegistration();
                    }
                  : () {})
              : (Platform.isAndroid
                  ? () {
                      // Android에서는 전화번호 입력 시 바로 약관 동의로 이동
                      if (_isPhoneNumberValid) {
                        setState(() {
                          _isVerified = true;
                        });
                      }
                    }
                  : (_isVerificationCodeSent
                      ? () async {
                          FocusScope.of(context).unfocus();
                          await _verifyCode();
                        }
                      : () async {
                          print('🔍 [CustomerRegister] 인증번호 요청하기 버튼 클릭됨');
                          FocusScope.of(context).unfocus();
                          await _handleVerificationRequest();
                        })),
          isEnabled: () {
            // 가입 완료 처리 중이면 비활성화
            if (_isCompletingRegistration) {
              return false;
            }

            // 기본 활성화 조건
            if (_isVerified) {
              return serviceAgreementChecked &&
                  personalInfoChecked &&
                  thirdPartyInfoChecked;
            } else {
              if (Platform.isAndroid) {
                return _isPhoneNumberValid;
              } else {
                return _isVerificationCodeSent
                    ? _isVerificationCodeValid
                    : _isPhoneNumberValid;
              }
            }
          }(),
          isLoading: () {
            // 가입 완료 처리 중이면 로딩 표시
            if (_isCompletingRegistration) {
              print('🔄 [CustomerRegister] 가입 완료 처리 중 - 로딩 표시');
              return true;
            }

            // 기본 로딩 조건 (인증번호 요청 중)
            final loading = !_isVerified &&
                !Platform.isAndroid &&
                !_isVerificationCodeSent &&
                _isRequestingVerification;
            if (loading) {
              print('🔄 [CustomerRegister] 인증번호 요청 중 - 로딩 표시');
            }
            return loading;
          }(),
        ),
      ),
    );
  }
}

/// 인증번호 입력을 위한 커스텀 포매터
/// 붙여넣기를 지원하면서 6자리 숫자만 허용
class _VerificationCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 숫자만 추출
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    // 6자리로 제한
    final limitedText =
        digitsOnly.length > 6 ? digitsOnly.substring(0, 6) : digitsOnly;

    print(
        '🔍 [VerificationCodeFormatter] 입력: "${newValue.text}" -> 결과: "$limitedText"');

    return TextEditingValue(
      text: limitedText,
      selection: TextSelection.collapsed(offset: limitedText.length),
    );
  }
}
