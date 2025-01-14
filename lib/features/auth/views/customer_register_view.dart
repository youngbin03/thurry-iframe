import 'dart:async';

import 'package:Thurry/core/services/auth_service.dart';
import 'package:Thurry/features/auth/views/check_role_view.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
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

class CustomerRegisterView extends StatefulWidget {
  final String loginType;
  final User user;

  const CustomerRegisterView({
    super.key,
    required this.loginType,
    required this.user,
  });

  @override
  State<CustomerRegisterView> createState() => _CustomerRegisterViewState();
}

class _CustomerRegisterViewState extends State<CustomerRegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _verificationCodeController = TextEditingController();

  // 인증 관련 상태 변수 추가
  bool _isPhoneVerified = false;
  bool _isRequestingVerification = false;
  bool _isVerificationCodeSent = false;
  String? _verificationError;
  final AuthService _authService = AuthService();
  String _verificationId = '';
  Timer? _timer;
  int _timeLeft = 180; // 3분

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
    _phoneController.addListener(() => setState(() {}));
    _verificationCodeController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _verificationCodeController.dispose();
    super.dispose();
  }

  // 타이머 시작 메서드 추가
  void _startTimer() {
    _timer?.cancel();
    _timeLeft = 180;
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        timer.cancel();
        setState(() => _isVerificationCodeSent = false);
      }
    });
  }

  // 인증 요청 처리 함수 수정
  Future<void> _handleVerificationRequest() async {
    setState(() {
      _isVerificationCodeSent = true;
      _verificationId = 'dummy-id';
      _isPhoneVerified = false;
      _verificationError = null;
    });
    _startTimer();
  }

  // 인증번호 검증 처리 수정
  Future<void> _verifyCode() async {
    setState(() {
      _isPhoneVerified = true;
      _verificationError = null;
    });
    _timer?.cancel();
  }

  // Form 유효성 검사 수정
  bool get _isFormValid {
    if (!_formKey.currentState!.validate()) return false;
    final phoneNumber = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    return _nameController.text.isNotEmpty &&
        phoneNumber.length == 11 &&
        (_isPhoneVerified || !_isVerificationCodeSent);
  }

  // 전화번호 유효성 검사 수정
  bool get _isPhoneNumberValid {
    final phoneNumber = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final isValid = phoneNumber.length == 11 && phoneNumber.startsWith('010');
    return isValid;
  }

  bool get _isVerificationCodeValid {
    return _verificationCodeController.text.length == 6;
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

  // 회이머 표시 식을 위한 헬퍼 메서드 추가
  String _formatTimeLeft() {
    final minutes = (_timeLeft / 60).floor();
    final seconds = _timeLeft % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  // 회원가입 처리 함수 수정
  Future<void> _handleRegistration() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Firebase Auth 사용자 이름 업데이트
        final firebaseAuth =
            Provider.of<FirebaseAuthService>(context, listen: false);
        await firebaseAuth.updateUserProfile(_nameController.text);

        // 전화번호 정리 (하이픈 제거)
        final cleanPhoneNumber =
            _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');

        // Realtime Database에 사용자 정보 업데이트
        final database = FirebaseDatabase.instance;
        final userRef = database.ref("users/${widget.user.uid}");
        await userRef.update({
          "name": _nameController.text,
          "phoneNumber": cleanPhoneNumber, // 하나의 일관된 형식으로 저장
          "loginType": widget.loginType,
          "updatedAt": DateTime.now().toIso8601String(),
        });

        // 디버깅 정보 출력
        print('=== 사용자 등록 완료 ===');
        print('Firebase Auth UID: ${widget.user.uid}');
        print('이름: ${_nameController.text}');
        print('전화번호: $cleanPhoneNumber');
        print('로그인 타입: ${widget.loginType}');
        print('=====================');

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const CustomerMainView()),
        );
      } catch (e) {
        print('회원가입 에러: $e');
        Fluttertoast.showToast(msg: '회원가입에 실패했습니다.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final typo = context.typo;
    final color = context.color;
    final theme = context.watch<ThemeService>().theme;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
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
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 32),
                  Text('회원정보를\n입력해주세요', style: typo.headline1),
                  SizedBox(height: 16),
                  Text(
                    '이름대신 닉네임 사용도 가능해요! 😎',
                    style:
                        typo.headline4.copyWith(color: color.onHintContainer),
                  ),
                  SizedBox(height: 48),

                  // 이름 입력 필드
                  CustomTextField(
                    controller: _nameController,
                    hintText: '이름',
                  ),
                  SizedBox(height: 24),

                  // 전화번호 입력 필드
                  Row(
                    children: [
                      Expanded(
                        flex: 7,
                        child: CustomTextField(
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
                      ),
                      if (_isVerificationCodeSent) ...[
                        SizedBox(width: 12),
                        Expanded(
                          flex: 4,
                          child: Column(
                            children: [
                              SizedBox(height: 8),
                              Container(
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: !_isRequestingVerification &&
                                          _timeLeft == 0
                                      ? _handleVerificationRequest
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 4),
                                    backgroundColor: Colors.transparent,
                                    disabledBackgroundColor: color.background,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side: BorderSide(
                                        color: _timeLeft > 0
                                            ? color.primary
                                            : color.secondary,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '인증번호 재발송',
                                        style: typo.body2.copyWith(
                                          color: _timeLeft > 0
                                              ? color.primary
                                              : color.secondary,
                                        ),
                                      ),
                                      if (_timeLeft > 0)
                                        Text(
                                          _formatTimeLeft(),
                                          style: typo.body1.copyWith(
                                            color: color.primary,
                                          ),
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
                  SizedBox(height: 24),

                  // 인증번호 입력 필드
                  if (_isVerificationCodeSent && !_isPhoneVerified) ...[
                    CustomTextField(
                      controller: _verificationCodeController,
                      hintText: '인증번호 6자리 입력',
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      errorText: _verificationError,
                      suffixWidget: TextButton(
                        onPressed: !_isRequestingVerification
                            ? _handleVerificationRequest
                            : null,
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: color.primary),
                          ),
                        ),
                        child: Text(
                          '재요청',
                          style: typo.body2.copyWith(
                            color: !_isRequestingVerification
                                ? color.primary
                                : color.onHintContainer,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: BottomButton(
          text: _isVerificationCodeSent
              ? (_isPhoneVerified ? '등록하기' : '인증하기')
              : '인증번호 요청하기',
          onPressed: _isVerificationCodeSent
              ? (_isPhoneVerified ? _handleRegistration : _verifyCode)
              : _handleVerificationRequest,
          isEnabled: _isVerificationCodeSent
              ? _isVerificationCodeValid
              : _isPhoneNumberValid,
        ),
      ),
    );
  }
}
