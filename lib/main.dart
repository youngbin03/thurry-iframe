import 'package:Thurry/features/auth/views/customer_register_view.dart';
import 'package:Thurry/features/auth/views/manager_register_view.dart';
import 'package:Thurry/features/customer/models/store.dart';
import 'package:Thurry/features/customer/services/cart_service.dart';
import 'package:Thurry/features/customer/services/payment_service.dart';
import 'package:Thurry/features/customer/services/reservation_service.dart';
import 'package:Thurry/features/customer/views/cart_veiw.dart';
import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:Thurry/features/customer/views/customer_recipt_view.dart';
import 'package:Thurry/features/customer/views/store_home_view.dart';
import 'package:Thurry/features/manager/views/manager_main_view.dart';
import 'package:Thurry/features/manager/views/store_register_view.dart';
import 'package:Thurry/services/manager_reservation_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
//import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:provider/provider.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tosspayments_widget_sdk_flutter/payment_widget.dart';
import 'package:flutter/services.dart';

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
import 'package:Thurry/services/firebase_messaging_service.dart';
import 'package:Thurry/features/manager/services/manager_notification_service.dart';
import 'package:Thurry/features/auth/views/staff_register_view.dart';
import 'package:Thurry/features/auth/views/check_role_view.dart';
import 'core/services/auth_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 세로 방향으로 고정
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    // 1. 카카오 SDK 초기화 (먼저 실행)
    KakaoSdk.init(
      nativeAppKey: '55222ace9e1d39f1e42c974e33c9d7c3',
      javaScriptAppKey: '3603235ce533a9b3b7a8192bf07c5908',
    );
    print("카카오 SDK 초기화 완료");

    // 2. Firebase 코어 초기화
    await Firebase.initializeApp(
      name: 'Thurry',
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("Firebase 초기화 완료");

    // 3. FCM 초기화 및 권한 설정
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 4. FCM 토큰 가져오기 및 저장
    String? fcmToken = await FirebaseMessaging.instance.getToken();
    if (fcmToken != null) {
      if (FirebaseAuth.instance.currentUser != null) {
        await FirebaseDatabase.instance
            .ref()
            .child('users')
            .child(FirebaseAuth.instance.currentUser!.uid)
            .child('fcmTokens')
            .update({fcmToken: true});
      }
    }

    // 5. 알림 서비스 초기화
    await NotificationService.initialize();
    await ManagerNotificationService.initialize();
    await FirebaseMessagingService.initialize();

    // 6. 사용자 인증 상태 확인하여 데이터 복구
    FirebaseAuth.instance
        .authStateChanges()
        .listen((firebase_auth.User? user) async {
      if (user != null) {
        final userRef = FirebaseDatabase.instance.ref('users/${user.uid}');
        final snapshot = await userRef.get();

        if (snapshot.exists) {
          final userData = snapshot.value as Map<dynamic, dynamic>;
          final isRegistrationInProgress =
              userData['registrationInProgress'] == true;

          // staff 역할인 경우 데이터 복구하지 않음
          final userRole = userData['role']?.toString() ?? '';

          if (!isRegistrationInProgress && userRole != 'staff') {
            // 등록 진행 중이 아니고 직원이 아닐 때만 데이터 복구 시도
            final authService = AuthService();
            await authService.repairUserData();
          } else {
            if (isRegistrationInProgress) {
              print('### authStateChanges: 등록 진행 중이므로 데이터 복구 건너뜀');
            }
            if (userRole == 'staff') {
              print('### authStateChanges: 직원 계정이므로 데이터 복구 건너뜀');
            }
          }
        }
      }
    });

    // 9. 토큰 갱신 시 DB에 반영
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      final updatedUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (updatedUser != null) {
        await _updateFcmTokenArray(updatedUser.uid, newToken);
      }
    });

    // 앱 실행 - 모든 역할 체크는 AppInitializer에서 처리
    runApp(MyApp(navigatorKey: navigatorKey));
  } catch (e) {
    print("초기화 중 오류 발생: $e");
    runApp(MyApp(navigatorKey: navigatorKey));
  }
}

/// [유저 uid]의 fcmTokens 배열에 새 토큰을 추가하는 헬퍼
Future<void> _updateFcmTokenArray(String uid, String? newToken) async {
  if (newToken == null) return;
  final userRef = FirebaseDatabase.instance.ref('users/$uid');
  final snapshot = await userRef.child('fcmTokens').get();

  List<dynamic> tokenList = [];
  if (snapshot.exists) {
    tokenList = List.from(snapshot.value as List<dynamic>);
  }
  if (!tokenList.contains(newToken)) {
    tokenList.add(newToken);
  }
  await userRef.update({'fcmTokens': tokenList});
}

class MyApp extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;

  const MyApp({
    super.key,
    required this.navigatorKey,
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
            theme: context.watch<ThemeService>().themeData,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('ko', 'KR')],
            navigatorKey: navigatorKey,
            home: const AppInitializer(),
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

class AppInitializer extends StatelessWidget {
  const AppInitializer({Key? key}) : super(key: key);

  Future<Widget> _getInitialScreen() async {
    print('🚀 === AppInitializer._getInitialScreen 시작 ===');
    final firebaseUser = FirebaseAuth.instance.currentUser;

    print('🔍 FirebaseAuth.currentUser 확인: ${firebaseUser?.uid}');

    if (firebaseUser == null) {
      print('❌ 로그인된 사용자 없음 - LoginView로 이동');
      return const LoginView();
    }

    print('✅ 로그인된 사용자 확인: ${firebaseUser.uid}');

    print('📖 사용자 데이터 조회 시작...');
    final snapshot =
        await FirebaseDatabase.instance.ref('users/${firebaseUser.uid}').get();

    print('📊 snapshot.exists: ${snapshot.exists}');

    if (snapshot.exists) {
      print('✅ 사용자 데이터 존재함');
      final userData = Map<String, dynamic>.from(snapshot.value as Map);
      final role = userData['role'] as String?;

      print('👤 사용자 역할 확인: "$role"');
      print('📋 전체 사용자 데이터: $userData');

      // 직원인 경우 승인 상태에 따라 다르게 처리
      print('🔍 role == "staff" 체크: ${role == 'staff'}');
      if (role == 'staff') {
        print('=== 직원 계정 처리 시작 ===');
        final approvalStatus = userData['approvalStatus'] as String?;
        final storeId = userData['storeId'] as String?;
        final isRegistrationComplete =
            userData['isRegistrationComplete'] as bool?;

        print('승인 상태: "$approvalStatus" (타입: ${approvalStatus.runtimeType})');
        print('매장 ID: "$storeId"');
        print('등록 완료 여부: $isRegistrationComplete');
        print('승인 상태 비교 결과: ${approvalStatus == 'approved'}');

        print(
            '🔍 approvalStatus == "approved" 체크: ${approvalStatus == 'approved'}');
        if (approvalStatus == 'approved') {
          print('✅ 승인된 직원 - ManagerMainView로 이동');
          return const ManagerMainView();
        } else {
          print('❌ 미승인 직원 - CustomerMainView로 이동');
          print('승인 상태가 "approved"가 아님: "$approvalStatus"');
          return const CustomerMainView();
        }
      }

      // 매니저인 경우에만 매니저 관련 로직 실행
      print('🔍 role == "manager" 체크: ${role == 'manager'}');
      if (role == 'manager') {
        print('=== 매니저 역할 처리 시작 ===');

        // 매니저 등록이 완료되지 않은 경우
        final isRegistrationComplete = userData['isRegistrationComplete'];
        print(
            '🔍 isRegistrationComplete != true 체크: ${isRegistrationComplete != true}');
        if (userData['isRegistrationComplete'] != true) {
          print('❌ 매니저 등록 미완료 - ManagerRegisterView로 이동');
          return ManagerRegisterView(
            loginType: userData['loginType'] ?? 'kakao',
            user: firebaseUser,
            userData: userData,
          );
        }

        // isRegistrationComplete 확인 추가
        if (!userData.containsKey('isRegistrationComplete') ||
            userData['isRegistrationComplete'] != true) {
          // 등록 단계 확인
          final registrationStep = userData['registrationStep'] as String?;

          if (registrationStep == 'store_register') {
            // 매니저 정보는 입력했지만 매장 정보가 미완료인 경우
            print('매장 등록 단계로 이동');
            return StoreRegisterView(
              user: firebaseUser,
              storeName: userData['storeName'] ?? '',
              storeAddress: userData['storeAddress'] ?? '',
            );
          } else {
            // 역할 선택부터 다시 시작
            print('역할 선택 단계로 이동');
            return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
          }
        }

        // 2. 매장 데이터 검사
        final storeId = userData['storeId'];
        if (storeId != null) {
          print('📖 매장 데이터 조회 시작...');
          final storeSnapshot =
              await FirebaseDatabase.instance.ref('stores/$storeId').get();

          print('🔍 storeSnapshot.exists 체크: ${storeSnapshot.exists}');
          if (storeSnapshot.exists) {
            print('✅ 매장 데이터 존재함');
            final storeData =
                Map<String, dynamic>.from(storeSnapshot.value as Map);

            // 매장 필수 필드 검사
            final List<String> storeRequiredFields = [
              'name',
              'address',
              'openingTime',
              'closingTime',
              'imageUrls',
              'createdAt',
              'updatedAt'
            ];

            print('🔍 매장 필수 필드 검사 시작...');
            bool isStoreDataComplete = true;
            for (final field in storeRequiredFields) {
              final fieldExists =
                  storeData.containsKey(field) && storeData[field] != null;
              print('🔍 필드 "$field" 존재: $fieldExists');
              if (!fieldExists) {
                isStoreDataComplete = false;
                break;
              }
            }

            print('🔍 isStoreDataComplete 체크: $isStoreDataComplete');
            // 매장 데이터가 완전하면 매니저 메인으로 이동
            if (isStoreDataComplete) {
              print('✅ 매니저 등록 완료 - ManagerMainView로 이동');
              return const ManagerMainView();
            } else {
              print('❌ 매장 데이터 불완전 - StoreRegisterView로 이동');
              return StoreRegisterView(
                user: firebaseUser,
                storeName: userData['storeName'] ?? '',
                storeAddress: userData['storeAddress'] ?? '',
              );
            }
          } else {
            print('❌ 매장 데이터 없음 - StoreRegisterView로 이동');
            return StoreRegisterView(
              user: firebaseUser,
              storeName: userData['storeName'] ?? '',
              storeAddress: userData['storeAddress'] ?? '',
            );
          }
        } else {
          print('❌ storeId 없음 - StoreRegisterView로 이동');
          return StoreRegisterView(
            user: firebaseUser,
            storeName: userData['storeName'] ?? '',
            storeAddress: userData['storeAddress'] ?? '',
          );
        }
      }

      // 고객인 경우
      print('🔍 role == "customer" 체크: ${role == 'customer'}');
      if (role == 'customer') {
        print('✅ 고객 사용자 - CustomerMainView로 이동');
        return const CustomerMainView();
      }

      // 역할이 지정되지 않은 경우
      print('❌ 역할 미지정 - CheckRoleView로 이동 (role: "$role")');
      return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
    }

    print('❌ 사용자 데이터 없음 - LoginView로 이동');
    return const LoginView();
  }

  @override
  Widget build(BuildContext context) {
    print('📱 === AppInitializer.build 호출됨 ===');
    return FutureBuilder<Widget>(
      future: _getInitialScreen(),
      builder: (context, snapshot) {
        print('🔄 FutureBuilder 상태: ${snapshot.connectionState}');
        if (snapshot.connectionState == ConnectionState.waiting) {
          print('⏳ 로딩 중...');
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        print('✅ 화면 결정 완료: ${snapshot.data}');
        return snapshot.data ?? const LoginView();
      },
    );
  }
}
