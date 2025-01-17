import 'dart:async';
import 'package:Thurry/core/services/auth_service.dart';
import 'package:Thurry/features/auth/views/check_role_view.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';

import '../../../services/theme_service.dart';
import '../../../utils/phone_number_formatter.dart';
import '../../../widgets/bottom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../core/services/firebase_auth_service.dart';
import 'package:firebase_database/firebase_database.dart';

class CustomerRegisterView extends StatefulWidget {
  final String loginType;
  final User user; // 소셜 로그인으로 이미 생성된 User 객체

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

  // 입력 컨트롤러
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _verificationCodeController = TextEditingController();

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

  //==================== 타이머 관련 ====================
  void _startTimer() {
    _timer?.cancel();
    _timeLeft = 180;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        timer.cancel();
        setState(() => _isVerificationCodeSent = false);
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
    if (_isRequestingVerification) return;

    setState(() {
      _isRequestingVerification = true;
      _verificationError = null;
      _isVerificationCodeSent = false;
    });

    // 전화번호 정리
    final rawNumber = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawNumber.length != 11 || !rawNumber.startsWith('010')) {
      setState(() {
        _verificationError = '올바른 휴대폰 번호를 입력해주세요';
        _isRequestingVerification = false;
      });
      return;
    }
    final phoneNumber = '+82${rawNumber.substring(1)}';

    try {
      // 문자 전송
      await _authService.verifyPhoneNumber(
        phoneNumber,
        (String verificationId, int? resendToken) {
          // codeSent 콜백
          setState(() {
            _verificationId = verificationId;
            _isVerificationCodeSent = true;
            _isRequestingVerification = false;
          });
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
      setState(() {
        _verificationError = '인증번호 전송 중 오류: $e';
        _isRequestingVerification = false;
      });
    }
  }

  //==================== (2) 인증번호 검증 ====================
  Future<void> _verifyCode() async {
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

    try {
      final success = await _authService.verifyCode(_verificationId, code);
      if (success) {
        // linkWithCredential 성공
        _timer?.cancel();

        // 1) Firebase Auth displayName 업데이트 (선택)
        final firebaseAuthService =
            Provider.of<FirebaseAuthService>(context, listen: false);
        await firebaseAuthService.updateUserProfile(_nameController.text);

        // 2) DB에 사용자 정보 저장 (Realtime Database)
        final cleanPhoneNumber =
            _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
        final database = FirebaseDatabase.instance;
        final userRef = database.ref("users/${widget.user.uid}");

        await userRef.update({
          "name":
              _nameController.text.isEmpty ? "닉네임 미입력" : _nameController.text,
          "phoneNumber": cleanPhoneNumber,
          "loginType": widget.loginType,
          "updatedAt": DateTime.now().toIso8601String(),
        });

        // 3) 메인 화면으로 이동
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const CustomerMainView()),
        );
      } else {
        setState(() {
          _verificationError = '인증 실패. 이미 다른 계정에 연결된 번호일 수도 있습니다.';
        });
      }
    } catch (e) {
      setState(() {
        _verificationError = '인증 과정에서 오류가 발생했습니다: $e';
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
    return phoneNumber.length == 11 && phoneNumber.startsWith('010');
  }

  bool get _isVerificationCodeValid {
    return _verificationCodeController.text.length == 6;
  }

  @override
  Widget build(BuildContext context) {
    final typo = context.typo;
    final color = context.color;
    final theme = context.watch<ThemeService>().theme;

    return GestureDetector(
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
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 100),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 32),
                    Text('회원정보를\n입력해주세요', style: typo.headline1),
                    const SizedBox(height: 16),
                    Text(
                      '이름대신 닉네임 사용도 가능해요! 😎',
                      style:
                          typo.headline4.copyWith(color: color.onHintContainer),
                    ),
                    const SizedBox(height: 48),

                    // 이름(또는 닉네임) 입력
                    CustomTextField(
                      controller: _nameController,
                      hintText: '이름(닉네임)',
                    ),
                    const SizedBox(height: 24),

                    // 전화번호 입력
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
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 4,
                            child: Column(
                              children: [
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: !_isRequestingVerification &&
                                            _timeLeft == 0
                                        ? _handleVerificationRequest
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
                                          color: _timeLeft > 0
                                              ? color.primary
                                              : color.secondary,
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
                    const SizedBox(height: 24),

                    // 인증번호 입력
                    if (_isVerificationCodeSent) ...[
                      CustomTextField(
                        controller: _verificationCodeController,
                        hintText: '인증번호 6자리 입력',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        errorText: _verificationError,
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),

        // 하단 버튼
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: BottomButton(
          text: _isVerificationCodeSent ? '인증하기' : '인증번호 요청하기',
          onPressed: _isVerificationCodeSent
              ? _verifyCode
              : _handleVerificationRequest,
          isEnabled: _isVerificationCodeSent
              ? _isVerificationCodeValid
              : _isPhoneNumberValid,
        ),
      ),
    );
  }
}
