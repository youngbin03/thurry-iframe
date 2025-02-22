// thurry-fcm/index.js

const { onValueCreated, onValueUpdated } = require('firebase-functions/v2/database');
const { onRequest } = require('firebase-functions/v2/https');
const { logger } = require("firebase-functions");
const admin = require("firebase-admin");
const functions = require("firebase-functions");

// 초기화 시점 로깅 추가
console.log('[초기화] Cloud Functions 시작');

// 이미 초기화되었는지 확인
if (!admin.apps.length) {
  const databaseURL = "https://thurry-a244e-default-rtdb.asia-southeast1.firebasedatabase.app";
  admin.initializeApp({
    databaseURL: databaseURL
  });
  console.log('[초기화] Admin SDK 초기화 완료', databaseURL);
}

const db = admin.database();

/**
 * [A] 새 예약이 생성되면 => 사장님에게 FCM 알림 전송
 */
exports.fcmOnReservationCreated = onValueCreated(
  {
    ref: "/reservations/{reservationId}",
    region: 'asia-southeast1'
  },
  async (event) => {
    try {
      // 1. 예약 데이터 확인
      const reservationData = event.data.val();
      
      // 2. 메뉴 정보 구성
      const items = reservationData.items || [];
      const firstItem = items[0]?.productName || '메뉴';
      const remainingCount = items.length > 1 ? ` 외 ${items.length - 1}개` : '';
      
      // 3. storeId 확인
      const storeId = reservationData.storeId;
      if (!storeId) {
        console.error('[예약생성-오류] storeId가 없음', reservationData);
        return null;
      }

      // 4. DB 참조 생성
      const db = admin.database();
      
      // 5. 매장 스태프 목록 조회
      const staffsRef = db.ref(`/stores/${storeId}/staffs`);
      const staffsSnapshot = await staffsRef.get();
      
      if (!staffsSnapshot.exists()) {
        console.warn('[예약생성-종료] 스태프 정보 없음');
        return null;
      }

      const staffIds = staffsSnapshot.val();
      console.log('[예약생성-스태프] 조회됨:', staffIds);

      // 6. 각 스태프별 FCM 토큰 조회 및 메시지 전송
      for (const staffId of staffIds) {
        try {
          const tokensRef = db.ref(`users/${staffId}/fcmTokens`);
          const tokensSnapshot = await tokensRef.get();
          
          if (!tokensSnapshot.exists()) {
            console.warn('[예약생성-토큰] 토큰 없음:', staffId);
            continue;
          }

          const tokens = Object.keys(tokensSnapshot.val());
          console.log('[예약생성-토큰] 발견:', { staffId, tokenCount: tokens.length });

          // 7. 각 토큰별 메시지 전송
          for (const token of tokens) {
            try {
              await admin.messaging().send({
                token: token,  // 토큰을 명시적으로 지정
                notification: {
                  title: "떠리 주문",
                  body: `${firstItem}${remainingCount} 예약요청`
                },
                data: {
                  type: "new_reservation",
                  reservationId: event.params.reservationId
                }
              });
              console.log('[예약생성-FCM] 전송 성공:', { staffId, token });
            } catch (fcmError) {
              console.error('[예약생성-FCM] 전송 실패:', { 
                staffId, 
                token, 
                error: fcmError.message 
              });

              // 8. 무효한 토큰 자동 삭제
              if (fcmError.code === 'messaging/registration-token-not-registered') {
                await tokensRef.child(token).remove();
                console.log('[예약생성-FCM] 무효 토큰 삭제:', { staffId, token });
              }
            }
          }
        } catch (staffError) {
          console.error('[예약생성-스태프처리] 오류:', { 
            staffId, 
            error: staffError.message 
          });
        }
      }

      console.log('[예약생성-완료] 처리 완료:', event.params.reservationId);
      return null;
    } catch (error) {
      console.error('[예약생성-치명적오류]', error);
      return null;
    }
  }
);

/**
 * [B] 사장님이 예약 상태를 "수락"으로 바꾸면 => 고객에게 FCM 푸시
 */
exports.fcmOnReservationStatusChanged = onValueUpdated(
  {
    ref: "/reservations/{reservationId}",
    region: 'asia-southeast1'
  },
  async (event) => {
    console.log('[상태변경-시작] 함수 트리거됨', {
      reservationId: event.params.reservationId,
      timestamp: new Date().toISOString()
    });

    try {
      const beforeData = event.data.before.val() || {};
      const afterData = event.data.after.val() || {};
      
      console.log('[상태변경-데이터]', {
        reservationId: event.params.reservationId,
        beforeStatus: beforeData.status,
        afterStatus: afterData.status,
        beforeData,
        afterData
      });

      // 상태 변경 확인
      if (beforeData.status === afterData.status) {
        console.log('[상태변경-스킵] 상태 동일', {
          status: afterData.status
        });
        return null;
      }

      console.log('예약 상태 변경:', beforeData.status, '->', afterData.status);

      // 상태별 알림 메시지 설정
      let title = '', body = '';
      switch (afterData.status) {
        case 'ready':
          title = '주문하신 메뉴가 준비되었어요!';
          body = `${afterData.storeName}에서 픽업해주세요`;
          break;
        case 'rejected':
          title = '주문이 거절되었어요';
          body = `${afterData.storeName} 요청으로 거절되었어요`;
          break;
        default:
          return null; // 다른 상태는 알림 발송하지 않음
      }

      // userId 확인 및 FCM 토큰 조회
      const userId = afterData.userId;
      if (!userId) return null;

      const db = admin.database();
      const tokenSnapshot = await db.ref(`users/${userId}/fcmTokens`).once('value');
      if (!tokenSnapshot.exists()) return null;

      const tokens = Object.keys(tokenSnapshot.val());
      
      // 각 토큰에 메시지 전송
      for (const token of tokens) {
        try {
          await admin.messaging().send({
            token: token,
            notification: { title, body },
            data: {
              type: 'reservation_status',
              reservationId: event.params.reservationId,
              status: afterData.status
            }
          });
          console.log('[상태변경-FCM] 전송 성공:', { userId, token });
        } catch (error) {
          console.error('[상태변경-FCM오류]', { 
            userId,
            token, 
            errorCode: error.code,
            errorMessage: error.message 
          });

          // messaging/registration-token-not-registered 에러 처리
          if (error.code === 'messaging/registration-token-not-registered') {
            try {
              await db.ref(`users/${userId}/fcmTokens/${token}`).remove();
              console.log('[상태변경-FCM] 무효한 토큰 삭제 완료:', {
                userId,
                token
              });
            } catch (removeError) {
              console.error('[상태변경-FCM] 토큰 삭제 실패:', {
                userId,
                token,
                error: removeError.message
              });
            }
          }
        }
      }

      return null;
    } catch (error) {
      console.error("[상태변경-치명적오류]", {
        errorMessage: error.message,
        stack: error.stack,
        fullError: error
      });
      return null;
    }
  }
);

/**
 * [테스트용] HTTPS 호출 시 임의로 FCM 보내는 예시
 *    GET/POST https://<your-region>-<project-id>.cloudfunctions.net/testFcm?token=xxx
 */
exports.testFcm = onRequest({ region: 'us-central1' }, async (req, res) => {
  try {
    const testToken = req.query.token;
    if (!testToken) {
      res.status(400).send("token 쿼리 필요");
      return;
    }

    const payload = {
      notification: {
        title: "Cloud Functions 테스트",
        body: "이것은 Admin SDK를 통한 FCM 메시지입니다!",
      },
    };

    const responseData = await admin.messaging().sendToDevice(testToken.toString(), payload);
    logger.info("testFcm FCM 전송:", responseData);

    res.status(200).send("푸시 전송 성공: " + JSON.stringify(responseData));
  } catch (error) {
    logger.error("testFcm Error:", error);
    res.status(500).send(error);
  }
});