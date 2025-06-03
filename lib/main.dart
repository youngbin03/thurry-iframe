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

  //FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  try {
    // 1. KakaoFirebaseAuth 초기화
    await KakaoFirebaseAuth.initialize();

    print("KakaoFirebaseAuth 초기화 완료");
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
      //print('FCM 토큰: $fcmToken');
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
    //ManagerNotificationService.startListening();

    await FirebaseMessagingService.initialize();

    // 6. 카카오 SDK 초기화
    KakaoSdk.init(
      nativeAppKey: '55222ace9e1d39f1e42c974e33c9d7c3',
      javaScriptAppKey: '3603235ce533a9b3b7a8192bf07c5908',
    );

    // 사용자 인증 상태 확인하여 데이터 복구
    FirebaseAuth.instance
        .authStateChanges()
        .listen((firebase_auth.User? user) async {
      if (user != null) {
        // 로그인된 사용자가 있으면 데이터 복구 시도
        final authService = AuthService();
        await authService.repairUserData();
      }
    });

    // 자동 로그인 처리 수정
    firebase_auth.User? user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user != null) {
      print('=========================================================');
      print('로그인 성공! 사용자 UID: ${user.uid}');
      print('사용자 이메일: ${user.email}');
      print('사용자 전화번호: ${user.phoneNumber}');
      print('=========================================================');

      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${user.uid}");
      final snapshot = await userRef.get();

      if (snapshot.exists) {
        final userData = snapshot.value as Map<dynamic, dynamic>;
        final userRole = userData['role'] as String?;
        final isRegistrationComplete =
            userData['isRegistrationComplete'] ?? false;

        if (userRole == 'manager') {
          // 매니저 처리 로직
          final storesRef = database.ref().child('stores');
          final storesSnapshot = await storesRef.get();
          String? foundStoreId;

          if (storesSnapshot.exists) {
            final stores = storesSnapshot.value as Map;
            await Future.forEach(stores.entries, (entry) async {
              final storeData = entry.value as Map;
              final storeId = entry.key as String;

              // 1. 직접 매장 소유자인 경우
              if (storeData['ownerId'] == user.uid) {
                foundStoreId = storeId;
                return;
              }

              // 2. staff 멤버인 경우
              if (storeData['staffs'] is List) {
                final staffs = List<String>.from(storeData['staffs']);
                if (staffs.contains(user.uid)) {
                  foundStoreId = storeId;
                  return;
                }
              }
            });
          }

          // 이미 등록 완료된 매니저는 foundStoreId가 없어도 메인으로 이동
          if (isRegistrationComplete) {
            runApp(MyApp(
              loggedIn: true,
              userRole: userRole,
              navigatorKey: navigatorKey,
              storeId: foundStoreId, // null이어도 메인으로 이동
            ));
          } else {
            // 미완료 회원가입인 경우에만 등록 화면으로
            runApp(MyApp(
              loggedIn: false,
              navigatorKey: navigatorKey,
              initialRoute: '/manager_register',
              userData: userData,
              user: user,
            ));
          }
        } else if (userRole == 'customer') {
          runApp(MyApp(
              loggedIn: true, userRole: userRole, navigatorKey: navigatorKey));
        } else {
          print("역할 미지정");
          runApp(MyApp(loggedIn: false, navigatorKey: navigatorKey));
        }
      } else {
        print("사용자 정보 없음");
        runApp(MyApp(loggedIn: false, navigatorKey: navigatorKey));
      }
    } else {
      print("로그인 필요");
      runApp(MyApp(loggedIn: false, navigatorKey: navigatorKey));
    }

    // // 7. 포그라운드에서 푸시 수신 시 로컬 알림 표시
    // FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    //   final title = message.notification?.title ?? '제목 없음';
    //   final body = message.notification?.body ?? '내용 없음';
    //   NotificationService.showLocalNotification(
    //     title: title,
    //     body: body,
    //   );
    // });

    // // 8. 백그라운드 상태에서 푸시 알림 클릭 시
    // FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    //   //print('[main] 백그라운드 푸시 클릭: ${message.data}');
    //   // 예) 특정 화면 이동 로직 ...
    // });

    // 9. 토큰 갱신 시 DB에 반영
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      //print('[main] 새 FCM 토큰 갱신: $newToken');
      final updatedUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (updatedUser != null) {
        await _updateFcmTokenArray(updatedUser.uid, newToken);
      }
    });
    //FlutterNativeSplash.remove();
  } catch (e) {
    print("초기화 중 오류 발생: $e");
    runApp(MyApp(loggedIn: false, navigatorKey: navigatorKey));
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
  final bool loggedIn;
  final String? userRole;
  final GlobalKey<NavigatorState> navigatorKey;
  final String? storeId;
  final Map<dynamic, dynamic>? userData;
  final firebase_auth.User? user;
  final String? initialRoute;

  const MyApp({
    super.key,
    required this.loggedIn,
    this.userRole,
    required this.navigatorKey,
    this.storeId,
    this.userData,
    this.user,
    this.initialRoute,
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
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      return const LoginView();
    }

    final userSnapshot =
        await FirebaseDatabase.instance.ref('users/${firebaseUser.uid}').get();

    if (userSnapshot.exists) {
      final userData = Map<String, dynamic>.from(userSnapshot.value as Map);
      final role = userData['role'] ?? '';

      print('사용자 역할: $role');

      if (role == 'manager') {
        // 1. 사용자 필수 필드 검사
        final List<String> userRequiredFields = [
          'name',
          'phoneNumber',
          'loginType',
          'createdAt',
          'storeName',
          'storeAddress',
          'storeId',
          'businessNumber',
          'bankName',
          'accountNumber',
          'email'
        ];

        bool isUserDataComplete = true;
        for (final field in userRequiredFields) {
          if (!userData.containsKey(field) || userData[field] == null) {
            isUserDataComplete = false;
            break;
          }
        }

        // 사용자 데이터가 불완전하면 ManagerRegisterView로 이동
        if (!isUserDataComplete) {
          print('사용자 데이터가 불완전합니다.');
          return ManagerRegisterView(
            loginType: userData['loginType'] ?? 'kakao',
            user: firebaseUser,
            userData: userData,
          );
        }

        // isRegistrationComplete 확인 추가
        if (!userData.containsKey('isRegistrationComplete') ||
            userData['isRegistrationComplete'] != true) {
          print('등록이 완료되지 않았습니다.');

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
          final storeSnapshot =
              await FirebaseDatabase.instance.ref('stores/$storeId').get();

          if (storeSnapshot.exists) {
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

            bool isStoreDataComplete = true;
            for (final field in storeRequiredFields) {
              if (!storeData.containsKey(field) || storeData[field] == null) {
                isStoreDataComplete = false;
                break;
              }
            }

            // 매장 데이터가 불완전하면 StoreRegisterView로 이동
            if (!isStoreDataComplete) {
              return StoreRegisterView(
                user: firebaseUser,
                storeName: userData['storeName'] ?? '',
                storeAddress: userData['storeAddress'] ?? '',
              );
            }

            // 모든 데이터가 완전하면 메인 화면으로 이동
            return const ManagerMainView();
          }
        }

        // storeId가 없거나 매장 데이터가 없으면 StoreRegisterView로 이동
        return StoreRegisterView(
          user: firebaseUser,
          storeName: userData['storeName'] ?? '',
          storeAddress: userData['storeAddress'] ?? '',
        );
      } else if (role == 'customer') {
        // 기존 customer 검증 로직
        final List<String> requiredFields = [
          'name',
          'phoneNumber',
          'loginType',
          'createdAt',
          'isRegistrationComplete'
        ];
        bool isComplete = true;
        for (final field in requiredFields) {
          if (!userData.containsKey(field) || userData[field] == null) {
            isComplete = false;
            break;
          }
          if (field == 'isRegistrationComplete' && userData[field] != true) {
            isComplete = false;
            break;
          }
        }
        return isComplete
            ? const CustomerMainView()
            : CustomerRegisterView(
                loginType: userData['loginType'] ?? 'kakao',
                user: firebaseUser,
                userData: userData,
              );
      } else if (role == 'staff') {
        // 직원 역할 처리 추가
        print('직원 계정 확인: ${firebaseUser.uid}');

        final storeId = userData['storeId'] as String?;
        if (storeId == null) {
          print('매장 정보 없는 직원 - 고객 화면으로 이동');
          return const CustomerMainView();
        }

        // 매장 데이터에서 승인된 직원인지 확인
        final storeSnapshot =
            await FirebaseDatabase.instance.ref('stores/$storeId').get();
        if (storeSnapshot.exists) {
          final storeData =
              Map<String, dynamic>.from(storeSnapshot.value as Map);
          bool isApprovedStaff = false;

          // staffs 필드 확인
          if (storeData.containsKey('staffs')) {
            final staffsData = storeData['staffs'];

            // 배열 형태 처리
            if (staffsData is List) {
              for (int i = 0; i < staffsData.length; i++) {
                if (staffsData[i] == firebaseUser.uid) {
                  isApprovedStaff = true;
                  break;
                }
              }
              print('직원 승인 상태(배열): $isApprovedStaff');
            }
            // 맵 형태 처리
            else if (staffsData is Map) {
              isApprovedStaff = staffsData.containsKey(firebaseUser.uid);
              print('직원 승인 상태(맵): $isApprovedStaff');
            }
          }

          if (isApprovedStaff) {
            print('승인된 직원 - 매니저 화면으로 이동');
            return const ManagerMainView();
          } else {
            print('미승인 직원 - 고객 화면으로 이동');
            return const CustomerMainView();
          }
        } else {
          print('매장 데이터 없음 - 고객 화면으로 이동');
          return const CustomerMainView();
        }
      } else {
        // 역할이 지정되지 않은 경우
        print('역할 미지정: CheckRoleView로 이동');
        return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
      }
    }
    return const LoginView();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _getInitialScreen(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        return snapshot.data ?? const LoginView();
      },
    );
  }
}
