import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/features/customer/services/cart_service.dart';
import 'package:Thurry/features/customer/services/payment_service.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/features/customer/views/cart_veiw.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:Thurry/features/customer/views/customer_recipt_view.dart';
import 'package:Thurry/features/customer/views/store_home_view.dart';
import 'package:Thurry/features/manager/views/manager_main_view.dart';
import 'package:Thurry/services/manager_reservation_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tosspayments_widget_sdk_flutter/payment_widget.dart';

import 'core/services/firebase_auth_service.dart';
import 'features/auth/views/login_view.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'services/theme_service.dart';
import 'features/customer/services/store_service.dart';
import 'package:firebase_database/firebase_database.dart';
import 'widgets/notification.dart';
import 'package:Thurry/features/manager/views/manager_setting_view.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:io';
import 'package:Thurry/features/auth/models/kakao_login.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // KakaoSdk 초기화
    await KakaoFirebaseAuth.initialize();
    await NotificationService.initialize();

    // Firebase가 이미 초기화되었는지 확인
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    await NotificationService.initialize();

    // iOS에서만 권한 요청
    if (Platform.isIOS) {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
    }

    // 플랫폼 체크 후 토큰 가져오기
    String? fcmToken;
    if (Platform.isAndroid) {
      fcmToken = await FirebaseMessaging.instance.getToken();
    } else if (Platform.isIOS) {
      fcmToken = await FirebaseMessaging.instance.getAPNSToken();
    }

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
        final userIdentifier = user.email ?? user.uid;

        print("자동 로그인: $userIdentifier (${userRole ?? '역할 미지정'})");
        runApp(MyApp(loggedIn: true, userRole: userRole));
      } else {
        print("사용자 정보 없음");
        runApp(const MyApp(loggedIn: false));
      }
    } else {
      print("로그인 필요");
      runApp(const MyApp(loggedIn: false));
    }
  } catch (e) {
    print('초기화 오류: $e');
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
        ChangeNotifierProvider(create: (_) => FirebaseAuthService()),

        // ✅ 추가된 부분: ReservationService를 ChangeNotifierProxyProvider로 등록
        ChangeNotifierProxyProvider<FirebaseAuthService, ReservationService>(
          create: (context) => ReservationService(
            context.read<FirebaseAuthService>(),
            context.read<StoreService>(),
          ),
          update: (context, authService, previous) =>
              previous ??
              ReservationService(authService, context.read<StoreService>()),
        ),

        // ✅ 기존 ManagerReservationService도 ChangeNotifierProxyProvider 적용
        ChangeNotifierProxyProvider<FirebaseAuthService,
            ManagerReservationService>(
          create: (context) => ManagerReservationService(
            context.read<FirebaseAuthService>(),
          ),
          update: (context, authService, previous) =>
              previous ?? ManagerReservationService(authService),
        ),

        // ✅ 추가된 부분: 토스페이먼츠 프로바이더
        Provider<PaymentWidget>(
          create: (_) => PaymentWidget(
            clientKey: 'test_ck_D5GePWvyJnrK9PKLqZVQgLzN97Eo',
            customerKey: FirebaseAuth.instance.currentUser?.uid ?? 'GUEST_USER',
          ),
        ),

        ChangeNotifierProvider(create: (_) => PaymentService()),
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
                ? (userRole == 'manager' ? '/customer_main' : '/customer_main')
                : '/login',
            routes: {
              '/login': (context) => const LoginView(),
              '/cart_view': (context) => const CartView(),
              '/manager_main': (context) => const ManagerMainView(),
              '/customer_main': (context) => const CustomerMainView(),
              '/reservation': (context) => const CustomerReciptView(),
              '/store_detail_view': (context) => StoreHomeView(
                    storeName:
                        (ModalRoute.of(context)?.settings.arguments as Store)
                            .name,
                  ),
              '/manager_setting': (context) => FutureBuilder(
                    future: Future.wait([
                      FirebaseDatabase.instance
                          .ref(
                              'users/${FirebaseAuth.instance.currentUser?.uid}')
                          .get(),
                      FirebaseAuth.instance.currentUser?.getIdToken() ??
                          Future.value(null),
                    ]),
                    builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasData &&
                          snapshot.data?[0]?.value != null) {
                        final userData =
                            snapshot.data![0].value as Map<dynamic, dynamic>;
                        final storeId = userData['storeId'] as String;

                        return ManagerSettingView(
                          storeId: storeId,
                        );
                      }
                      return const Center(
                        child: Text('매장 정보를 찾을 수 없습니다.'),
                      );
                    },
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
