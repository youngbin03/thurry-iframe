import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import 'core/services/firebase_auth_service.dart';
import 'features/auth/views/login_view.dart';
import 'features/auth/views/register_view.dart';
import 'features/owner/store_management/views/store_management_view.dart';
import 'features/owner/product_management/views/product_management_view.dart';
import 'features/owner/reservation_list/views/reservation_list_view.dart';
import 'features/customer/store_list/views/store_list_view.dart';
import 'features/customer/store_page/views/store_page_view.dart';
import 'features/customer/payment/views/payment_view.dart';
import 'features/customer/reservation/views/reservation_view.dart';

import 'package:Thurry/features/auth/services/kakao_login.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    name: 'rethurry',
    options: DefaultFirebaseOptions.currentPlatform,
  );

  KakaoSdk.init(
    nativeAppKey: '378b566f1b3108f667a1459fbee4d0f9',
    javaScriptAppKey: '60e09c6f0c783bd9b764111bdfff636b',
  );

  firebase_auth.User? user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    print("자동 로그인: ${user.email}");
    runApp(const MyApp(loggedIn: true));
  } else {
    print("로그인 필요");
    runApp(const MyApp(loggedIn: false));
  }
}

class MyApp extends StatelessWidget {
  final bool loggedIn;
  const MyApp({Key? key, required this.loggedIn}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Firebase Auth 상태 관리 Provider
        ChangeNotifierProvider(create: (_) => FirebaseAuthService()),
        // 필요한 ViewModel 추가 (예시)
        // ChangeNotifierProvider(create: (_) => StoreManagementViewModel()),
        // ChangeNotifierProvider(create: (_) => ProductManagementViewModel()),
      ],
      child: MaterialApp(
        title: '마감할인 앱',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        initialRoute: loggedIn ? 'customer/store_list' : '/login', // 앱 시작 라우트 설정
        routes: {
          '/login': (context) => const LoginView(),
          // '/register': (context) => const RegisterView(),
          // '/owner/store_management': (context) => const StoreManagementView(),
          // '/owner/product_management': (context) =>
          //     const ProductManagementView(),
          // '/owner/reservation_list': (context) => const ReservationListView(),
          // '/customer/store_list': (context) => const StoreListView(),
          // '/customer/store_page': (context) => const StorePageView(),
          // '/customer/payment': (context) => const PaymentView(),
          // '/customer/reservation': (context) => const ReservationView(),
        },
      ),
    );
  }
}
