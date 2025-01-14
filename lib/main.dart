import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/features/customer/services/cart_service.dart';
import 'package:Thurry/features/customer/views/cart_veiw.dart';
import 'package:Thurry/features/customer/views/store_home_view.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import 'core/services/firebase_auth_service.dart';
import 'features/auth/views/login_view.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'services/theme_service.dart';
import 'features/customer/services/store_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  KakaoSdk.init(
    nativeAppKey: '55222ace9e1d39f1e42c974e33c9d7c3',
    javaScriptAppKey: '3603235ce533a9b3b7a8192bf07c5908',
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
  const MyApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeService()),
        ChangeNotifierProvider(create: (_) => CartService()),
        ChangeNotifierProvider(create: (_) => FirebaseAuthService()),
        ChangeNotifierProvider(create: (_) => StoreService()),
        // 필요한 ViewModel 추가 (예시)
        // ChangeNotifierProvider(create: (_) => StoreManagementViewModel()),
        // ChangeNotifierProvider(create: (_) => ProductManagementViewModel()),
      ],
      child: Builder(
        builder: (context) {
          // 스토어 서비스와 카트 서비스 초기화
          final storeService = context.read<StoreService>();
          final cartService = context.read<CartService>();
          cartService.initialize(storeService);
          storeService.initializeStores(cartService);

          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: '마감할인 앱',
            // ThemeService의 themeData 사용
            theme: context.watch<ThemeService>().themeData,
            initialRoute: loggedIn ? '/login' : '/login', // 앱 시작 라우트 설정
            routes: {
              '/login': (context) => const LoginView(),
              '/cart_view': (context) => const CartView(),
              '/store_detail_view': (context) => StoreHomeView(
                    storeName:
                        (ModalRoute.of(context)?.settings.arguments as Store)
                            .name,
                  ),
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
          );
        },
      ),
    );
  }
}
