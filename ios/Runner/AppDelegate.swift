import Flutter
import UIKit
import KakaoSDKCommon   // ✅ Kakao SDK 추가

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    
    KakaoSDK.initSDK(appKey: "55222ace9e1d39f1e42c974e33c9d7c3")  // ✅ 카카오 SDK 초기화 코드 추가
    //GMSServices.provideAPIKey("AIzaSyC6aTDiOqmKXzT7wI62uq1LnQ5A7TXmm3c")//구글 지도 api

    
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
