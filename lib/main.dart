import 'package:flutter/foundation.dart';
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
import 'package:firebase_app_check/firebase_app_check.dart';
//import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:provider/provider.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tosspayments_widget_sdk_flutter/payment_widget.dart';
import 'package:flutter/services.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';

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
import 'dart:async';
import 'package:Thurry/services/firebase_messaging_service.dart';
import 'package:Thurry/features/manager/services/manager_notification_service.dart';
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
    // 1. Firebase 코어 초기화 (가장 먼저)
    await Firebase.initializeApp(
      name: 'Thurry',
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("Firebase 초기화 완료");

    // 2. Kakao SDK 초기화
    KakaoSdk.init(nativeAppKey: '55222ace9e1d39f1e42c974e33c9d7c3');
    print("Kakao SDK 초기화 완료");

    // 3. 네이버 지도 SDK 초기화 (개선된 버전)
    try {
      await NaverMapSdk.instance.initialize(
        clientId: '5c2hkb6kjs', // 네이버 클라우드 플랫폼 Client ID
        onAuthFailed: (ex) {
          print("🔴 네이버 지도 인증 실패: $ex");
          // 인증 실패 시 재시도 로직
          Timer(const Duration(seconds: 3), () async {
            try {
              await NaverMapSdk.instance.initialize(
                clientId: '5c2hkb6kjs',
                onAuthFailed: (ex) => print("🔴 네이버 지도 재시도 인증 실패: $ex"),
              );
              print("✅ 네이버 지도 SDK 재시도 성공");
            } catch (retryError) {
              print("❌ 네이버 지도 SDK 재시도 실패: $retryError");
            }
          });
        },
      );
      print("✅ 네이버 지도 SDK 초기화 완료");
    } catch (e) {
      print("⚠️ 네이버 지도 SDK 초기화 실패 (계속 진행): $e");
      // 안드로이드에서 초기화 실패 시 지연 후 재시도
      if (Platform.isAndroid) {
        Timer(const Duration(seconds: 5), () async {
          try {
            await NaverMapSdk.instance.initialize(
              clientId: '5c2hkb6kjs',
              onAuthFailed: (ex) => print("🔴 안드로이드 지연 초기화 인증 실패: $ex"),
            );
            print("✅ 안드로이드 네이버 지도 지연 초기화 성공");
          } catch (delayedError) {
            print("❌ 안드로이드 네이버 지도 지연 초기화 실패: $delayedError");
          }
        });
      }
    }

    // Firebase App Check 초기화 (개발/프로덕션 환경 분리)
    try {
      if (kDebugMode) {
        // 개발 환경: Debug 토큰 사용 (SHA-1 해시 문제 우회)
        await FirebaseAppCheck.instance.activate(
          androidProvider: AndroidProvider.debug,
          appleProvider: AppleProvider.debug,
          webProvider:
              ReCaptchaV3Provider('6Lf8NjQqAAAAANFD_K-dW8Q3SfZqvK9k3pEHh7Y2'),
        );

        // Debug 토큰 강제 설정 (추가 보안)
        await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);

        print("✅ Firebase App Check 초기화 완료 (Debug 모드)");

        // Debug 토큰 정보 출력
        try {
          final token = await FirebaseAppCheck.instance.getToken();
          print("🔑 Debug Token 획득 성공: ${token?.substring(0, 20)}...");
        } catch (tokenError) {
          print("⚠️ Debug Token 획득 실패: $tokenError");
        }
      } else {
        // 프로덕션 환경: 실제 인증 사용
        await FirebaseAppCheck.instance.activate(
          androidProvider: AndroidProvider.playIntegrity,
          appleProvider: AppleProvider.appAttest,
          webProvider:
              ReCaptchaV3Provider('6Lf8NjQqAAAAANFD_K-dW8Q3SfZqvK9k3pEHh7Y2'),
        );
        print("✅ Firebase App Check 초기화 완료 (Production 모드)");
      }
    } catch (e) {
      print("⚠️ Firebase App Check 초기화 실패: $e");
      // App Check 실패해도 앱은 계속 동작하도록 함
      print("🔧 App Check 없이 계속 진행 (Firebase 서비스는 정상 작동)");
    }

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
        // 로그인된 사용자가 있으면 데이터 복구 시도
        final authService = AuthService();
        await authService.repairUserData();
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
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      print('### 로그인된 사용자 없음 - LoginView로 이동');
      return const LoginView();
    }

    print('### 로그인된 사용자 확인: ${firebaseUser.uid}');

    // 데이터 복구 시도
    final authService = AuthService();
    await authService.repairUserData();

    // Firebase에서 실제 저장된 데이터 직접 확인
    print('### Firebase 데이터베이스 직접 조회 시작');
    final database = FirebaseDatabase.instance;
    final userRef = database.ref('users/${firebaseUser.uid}');
    final rawSnapshot = await userRef.get();

    if (rawSnapshot.exists) {
      print('### 원본 Firebase 데이터: ${rawSnapshot.value}');

      // phoneNumber 필드만 별도로 확인
      final phoneSnapshot = await userRef.child('phoneNumber').get();
      print(
          '### phoneNumber 필드 직접 조회: "${phoneSnapshot.value}" (타입: ${phoneSnapshot.value.runtimeType})');

      // name 필드도 별도로 확인
      final nameSnapshot = await userRef.child('name').get();
      print(
          '### name 필드 직접 조회: "${nameSnapshot.value}" (타입: ${nameSnapshot.value.runtimeType})');
    } else {
      print('### Firebase에 사용자 데이터 없음');
    }

    final snapshot =
        await FirebaseDatabase.instance.ref('users/${firebaseUser.uid}').get();

    if (snapshot.exists) {
      final userData = Map<String, dynamic>.from(snapshot.value as Map);
      final role = userData['role'] as String?;

      print('### 사용자 역할 확인: "$role"');
      print('### 전체 사용자 데이터: $userData');

      if (role == 'manager') {
        print('### 매니저 역할 처리 시작');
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
        print('### 고객 역할 처리 시작');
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
        print('### 직원 역할 처리 시작');
        print('### 직원 계정 확인: ${firebaseUser.uid}');
        print('### 직원 전체 데이터: $userData');

        // 직원에게 필요한 필수 필드만 검사
        print('### 직원 필수 필드 검사 시작');
        final staffRequiredFields = [
          'name',
          'phoneNumber',
          'role',
          'storeId',
          'approvalStatus'
        ];
        final missingStaffFields = <String>[];

        for (final field in staffRequiredFields) {
          final value = userData[field];
          print('### 확인된 필드: $field = $value');

          if (value == null || value.toString().trim().isEmpty) {
            missingStaffFields.add(field);
          }
        }

        // 직원 데이터 완성도 확인
        if (missingStaffFields.isNotEmpty) {
          print('### 직원 필수 필드 누락: $missingStaffFields');
          print('### CheckRoleView로 이동 - 필수 정보 누락');
          return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
        }

        print('### 직원 필수 필드 모두 확인됨');

        // 등록 완료 상태 확인
        final isComplete = userData['isRegistrationComplete'];
        print('### 등록 완료 상태: $isComplete (타입: ${isComplete.runtimeType})');

        if (isComplete != true) {
          print('### 등록 미완료 - CheckRoleView로 이동');
          return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
        }

        // 승인 상태 확인
        final approvalStatus = userData['approvalStatus']?.toString();
        final storeId = userData['storeId']?.toString();

        print('### 직원 승인 상태: "$approvalStatus"');
        print('### 직원 소속 매장 ID: "$storeId"');

        if (storeId == null || storeId.isEmpty) {
          print('### 소속 매장 없음 - CheckRoleView로 이동');
          return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
        }

        // 매장 존재 및 직원 목록 확인
        try {
          final storeSnapshot =
              await FirebaseDatabase.instance.ref('stores/$storeId').get();

          if (!storeSnapshot.exists) {
            print('### 소속 매장이 존재하지 않음 - CheckRoleView로 이동');
            return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
          }

          final storeData = storeSnapshot.value as Map<dynamic, dynamic>;
          final storeName = storeData['name'] ?? '알 수 없는 매장';
          print('### 소속 매장 확인됨: $storeName');

          // 직원 목록에서 현재 사용자 확인
          final staffsSnapshot = await FirebaseDatabase.instance
              .ref('stores/$storeId/staffs')
              .get();

          bool isInStaffList = false;

          if (staffsSnapshot.exists) {
            final dynamic staffsData = staffsSnapshot.value;

            if (staffsData is List) {
              print('### 매장 직원 목록(배열): $staffsData');
              isInStaffList = staffsData.contains(firebaseUser.uid);
            } else if (staffsData is Map) {
              print('### 매장 직원 목록(맵): ${staffsData.keys.toList()}');
              isInStaffList = staffsData.containsKey(firebaseUser.uid);
            }
          }

          print('### 현재 사용자가 직원 목록에 있는지: $isInStaffList');

          // 승인 상태에 따른 라우팅
          if (approvalStatus == 'approved' && isInStaffList) {
            print('### 승인된 직원 - ManagerMainView로 이동');
            return const ManagerMainView();
          } else {
            print('### 미승인 직원 또는 직원 목록에 없음 - CustomerMainView로 이동');
            print('### 승인 상태: $approvalStatus, 직원 목록 포함: $isInStaffList');
            return const CustomerMainView();
          }
        } catch (e) {
          print('### 매장 정보 확인 중 오류: $e');
          print('### CheckRoleView로 이동');
          return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
        }
      } else {
        // 역할이 지정되지 않은 경우
        print('### 역할 미지정 (role="$role") - CheckRoleView로 이동');
        return CheckRoleView(loginType: userData['loginType'] ?? 'kakao');
      }
    }

    print('### 사용자 데이터 없음 - LoginView로 이동');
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
