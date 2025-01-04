import 'package:flutter/material.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:provider/provider.dart';
import 'package:rethurry/model/kakao_login.dart';
import 'package:rethurry/screens/login_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
  );
  // 카카오 로그인 초기화
  KakaoSdk.init(
    nativeAppKey: '378b566f1b3108f667a1459fbee4d0f9',
    javaScriptAppKey: '60e09c6f0c783bd9b764111bdfff636b',
  );
  runApp(const MyApp());
}

class UserController with ChangeNotifier {
  User? _user; //카카오에서 제공한 객체인듯
  KakaoLoginApi kakaoLoginApi;
  User? get user => _user;
  bool _isLoggedin = false;
  bool get isLoggedin => _isLoggedin;

  UserController({required this.kakaoLoginApi});

  Future<bool> kakaoLogin() async {
    try {
      final user = await kakaoLoginApi.signWithKakao(); // 로그인 완료될 때까지 대기
      if (user != null) {
        _user = user;
        _isLoggedin = true; // 로그인 성공 시 true로 변경
        notifyListeners(); // 상태 변경 알림
        return true; // 성공 시 true 반환
      } else {
        _isLoggedin = false;
        notifyListeners();
        return false; // 실패 시 false 반환
      }
    } catch (e) {
      print("카카오 로그인 에러: $e");
      _isLoggedin = false;
      notifyListeners(); // 에러 시 상태 false로 변경
      return false; // 실패 시 false 반환
    }
  }

  Future<void> kakaoLogout() async {
    await kakaoLoginApi.kakaologout();
    _user = null;
    _isLoggedin = false;
    notifyListeners(); // 로그아웃 후 상태 변경 알림
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UserController(kakaoLoginApi: KakaoLoginApi()),
      child: const MaterialApp(
        home: LoginPage(), // 초기 화면으로 KakaoProfilePage 설정
      ),
    );
  }
}
