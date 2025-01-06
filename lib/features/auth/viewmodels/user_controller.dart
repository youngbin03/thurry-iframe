import 'package:flutter/material.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:rethurry/features/auth/services/kakao_login_api.dart';

class UserController with ChangeNotifier {
  User? _user;
  final KakaoLoginApi kakaoLoginApi;
  bool _isLoggedin = false;

  User? get user => _user;
  bool get isLoggedin => _isLoggedin;

  UserController({required this.kakaoLoginApi});

  Future<bool> kakaoLogin() async {
    try {
      final user = await kakaoLoginApi.signWithKakao();
      if (user != null) {
        _user = user;
        _isLoggedin = true;
        notifyListeners();
        return true;
      } else {
        _isLoggedin = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      print("카카오 로그인 에러: $e");
      _isLoggedin = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> kakaoLogout() async {
    await kakaoLoginApi.kakaologout();
    _user = null;
    _isLoggedin = false;
    notifyListeners();
  }
}
