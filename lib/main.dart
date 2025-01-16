import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/features/customer/services/cart_service.dart';
import 'package:Thurry/features/customer/views/cart_veiw.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:Thurry/features/customer/views/store_home_view.dart';
import 'package:Thurry/features/manager/views/manager_main_view.dart';
import 'package:Thurry/services/manager_reservation_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/services/firebase_auth_service.dart';
import 'features/auth/views/login_view.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'services/theme_service.dart';
import 'features/customer/services/store_service.dart';
import 'package:firebase_database/firebase_database.dart';
import 'widgets/notification.dart';
import 'package:Thurry/features/manager/views/manager_setting_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificationService.initialize();

  KakaoSdk.init(
    nativeAppKey: '55222ace9e1d39f1e42c974e33c9d7c3',
    javaScriptAppKey: '3603235ce533a9b3b7a8192bf07c5908',
  );

  firebase_auth.User? user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    final database = FirebaseDatabase.instance;
    final userRef = database.ref("users/${user.uid}");
    final snapshot = await userRef.get();

    if (snapshot.exists) {
      final userData = snapshot.value as Map<dynamic, dynamic>;
      final userRole = userData['role'] as String?;

      print("자동 로그인: ${user.email} (${userRole ?? '역할 미지정'})");
      runApp(MyApp(loggedIn: true, userRole: userRole));
    } else {
      print("사용자 정보 없음");
      runApp(const MyApp(loggedIn: false));
    }
  } else {
    print("로그인 필요");
    runApp(const MyApp(loggedIn: false));
  }
}

class MyApp extends StatelessWidget {
  final bool loggedIn;
  final String? userRole;

  const MyApp({
    super.key,
    required this.loggedIn,
    this.userRole,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeService()),
        ChangeNotifierProvider(create: (_) => CartService()),
        ChangeNotifierProvider(create: (_) => StoreService()),

        // FirebaseAuthService를 ChangeNotifierProvider로 한 번만 등록
        ChangeNotifierProvider<FirebaseAuthService>(
          create: (_) => FirebaseAuthService(),
        ),

        // ManagerReservationService를 ChangeNotifierProxyProvider로 변경
        ChangeNotifierProxyProvider<FirebaseAuthService,
            ManagerReservationService>(
          create: (context) => ManagerReservationService(
            context.read<FirebaseAuthService>(),
          ),
          update: (context, authService, previous) =>
              previous ?? ManagerReservationService(authService),
        ),
      ],
      child: Builder(
        builder: (context) {
          // 스토어 서비스와 카트 서비스 초기화
          final storeService = context.read<StoreService>();
          final cartService = context.read<CartService>();
          cartService.initialize(storeService);
          storeService.initializeStores(cartService);

          // final appleProvider = AppleAuthProvider();
          // // audience 명시적 설정
          // appleProvider.setCustomParameters({'audience': 'com.thurry.app'});

          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: '마감할인 앱',
            // ThemeService의 themeData 사용
            theme: context.watch<ThemeService>().themeData,
            localizationsDelegates: [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('ko', 'KR'),
            ],
            initialRoute: loggedIn
                ? (userRole == 'manager' ? '/manager_main' : '/customer_main')
                : '/login',
            routes: {
              '/login': (context) => const LoginView(),
              '/cart_view': (context) => const CartView(),
              '/manager_main': (context) => const ManagerMainView(),
              '/customer_main': (context) => const CustomerMainView(),
              '/store_detail_view': (context) => StoreHomeView(
                    storeName:
                        (ModalRoute.of(context)?.settings.arguments as Store)
                            .name,
                  ),
              '/manager_setting': (context) => const ManagerSettingView(),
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
