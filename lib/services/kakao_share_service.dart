import 'package:kakao_flutter_sdk_share/kakao_flutter_sdk_share.dart';
import 'package:url_launcher/url_launcher.dart';

/// 카카오톡 공유 서비스
class KakaoShareService {
  /// 떠리 패스권 사전예약 공유하기 (사용자 정의 템플릿 사용)
  static Future<bool> shareThurryPassPreorder({
    required String userId,
    required String userName,
  }) async {
    try {
      // 카카오톡 설치 여부 확인
      bool isKakaoTalkAvailable =
          await ShareClient.instance.isKakaoTalkSharingAvailable();

      // 사용자 정의 템플릿 ID (카카오 개발자 콘솔에서 생성한 템플릿)
      int templateId = 123525;

      if (isKakaoTalkAvailable) {
        // 카카오톡으로 공유
        Uri uri = await ShareClient.instance.shareCustom(
          templateId: templateId,
          templateArgs: {
            'USER_NAME': userName,
            'USER_ID': userId,
            'DISCOUNT_PRICE': '5900',
            'ORIGINAL_PRICE': '무료',
            'REGION': '성동구',
          },
          serverCallbackArgs: {
            'user_id': userId,
            'action': 'thurry_pass_share',
            'template_id': templateId.toString(),
            'share_type': 'preorder',
          },
        );
        await ShareClient.instance.launchKakaoTalk(uri);
      } else {
        // 웹으로 공유
        Uri shareUrl = await WebSharerClient.instance.makeCustomUrl(
          templateId: templateId,
          templateArgs: {
            'USER_NAME': userName,
            'USER_ID': userId,
            'DISCOUNT_PRICE': '5900',
            'ORIGINAL_PRICE': '무료',
            'REGION': '성동구',
          },
          serverCallbackArgs: {
            'user_id': userId,
            'action': 'thurry_pass_share',
            'template_id': templateId.toString(),
            'share_type': 'preorder',
          },
        );
        await _launchBrowserTab(shareUrl, popupOpen: true);
      }

      return true;
    } catch (error) {
      print('카카오톡 공유 실패: $error');
      return false;
    }
  }

  /// 기본 템플릿으로 떠리 패스권 공유하기 (개발/테스트용)
  static Future<bool> shareThurryPassBasicTemplate({
    required String userId,
    required String userName,
  }) async {
    try {
      // 피드 템플릿 구성
      FeedTemplate template = FeedTemplate(
        content: Content(
          title: '🍞 떠리 패스권 사전예약 오픈!',
          description:
              '$userName님이 추천하는 떠리!\n성동구 거주자 한정 첫구매 5900원 → 무료\n매일 무료빵 1개씩 받아가세요!',
          imageUrl: Uri.parse('https://your-domain.com/thurry-pass-image.png'),
          link: Link(
            webUrl: Uri.parse('https://your-app.com/pass-preorder?ref=$userId'),
            mobileWebUrl:
                Uri.parse('https://your-app.com/pass-preorder?ref=$userId'),
          ),
        ),
        buttons: [
          Button(
            title: '무료 패스권 받기',
            link: Link(
              androidExecutionParams: {
                'ref': userId,
                'action': 'pass_preorder'
              },
              iosExecutionParams: {'ref': userId, 'action': 'pass_preorder'},
            ),
          ),
          Button(
            title: '떠리 앱 다운로드',
            link: Link(
              webUrl: Uri.parse('https://your-app.com/download?ref=$userId'),
              mobileWebUrl:
                  Uri.parse('https://your-app.com/download?ref=$userId'),
            ),
          ),
        ],
      );

      bool isKakaoTalkAvailable =
          await ShareClient.instance.isKakaoTalkSharingAvailable();

      if (isKakaoTalkAvailable) {
        Uri uri = await ShareClient.instance.shareDefault(
          template: template,
          serverCallbackArgs: {
            'user_id': userId,
            'action': 'thurry_pass_share',
            'share_type': 'preorder_basic',
          },
        );
        await ShareClient.instance.launchKakaoTalk(uri);
      } else {
        Uri shareUrl = await WebSharerClient.instance.makeDefaultUrl(
          template: template,
          serverCallbackArgs: {
            'user_id': userId,
            'action': 'thurry_pass_share',
            'share_type': 'preorder_basic',
          },
        );
        await _launchBrowserTab(shareUrl, popupOpen: true);
      }

      return true;
    } catch (error) {
      print('카카오톡 기본 템플릿 공유 실패: $error');
      return false;
    }
  }

  /// 상품 공유하기 (기존 상품 공유용)
  static Future<bool> shareProduct({
    required String userId,
    required String userName,
    required String productName,
    required String shopName,
    required String productImageUrl,
    required String productUrl,
  }) async {
    try {
      FeedTemplate template = FeedTemplate(
        content: Content(
          title: '🍞 $shopName - $productName',
          description: '$userName님이 추천하는 맛있는 빵!\n지금 주문하면 특별 할인!',
          imageUrl: Uri.parse(productImageUrl),
          link: Link(
            webUrl: Uri.parse('$productUrl?ref=$userId'),
            mobileWebUrl: Uri.parse('$productUrl?ref=$userId'),
          ),
        ),
        buttons: [
          Button(
            title: '주문하기',
            link: Link(
              androidExecutionParams: {'ref': userId, 'product': productName},
              iosExecutionParams: {'ref': userId, 'product': productName},
            ),
          ),
        ],
      );

      bool isKakaoTalkAvailable =
          await ShareClient.instance.isKakaoTalkSharingAvailable();

      if (isKakaoTalkAvailable) {
        Uri uri = await ShareClient.instance.shareDefault(
          template: template,
          serverCallbackArgs: {
            'user_id': userId,
            'action': 'product_share',
            'product_name': productName,
            'shop_name': shopName,
          },
        );
        await ShareClient.instance.launchKakaoTalk(uri);
      } else {
        Uri shareUrl = await WebSharerClient.instance.makeDefaultUrl(
          template: template,
          serverCallbackArgs: {
            'user_id': userId,
            'action': 'product_share',
            'product_name': productName,
            'shop_name': shopName,
          },
        );
        await _launchBrowserTab(shareUrl, popupOpen: true);
      }

      return true;
    } catch (error) {
      print('상품 공유 실패: $error');
      return false;
    }
  }

  /// 브라우저 탭 열기 (웹 공유용)
  static Future<void> _launchBrowserTab(Uri url,
      {bool popupOpen = false}) async {
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(
          url,
          mode: LaunchMode.externalApplication,
        );
      } else {
        throw Exception('URL을 열 수 없습니다: $url');
      }
    } catch (e) {
      print('브라우저 실행 실패: $e');
      throw e;
    }
  }
}

/// 카카오톡 공유 결과 모델
class ShareResult {
  final bool success;
  final String? error;
  final Map<String, dynamic>? data;

  ShareResult({
    required this.success,
    this.error,
    this.data,
  });

  factory ShareResult.success([Map<String, dynamic>? data]) {
    return ShareResult(success: true, data: data);
  }

  factory ShareResult.failure(String error) {
    return ShareResult(success: false, error: error);
  }
}
