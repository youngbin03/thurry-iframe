// thurry-fcm/index.js

const functions = require('firebase-functions/v2');
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");

// 이미 초기화되었는지 확인
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.database();

/**
 * [A] 새 예약이 생성되면 => 사장님에게 FCM 알림 전송
 */
exports.fcmOnReservationCreated = functions.firestore
  .onDocumentCreated('reservations/{reservationId}', async (event) => {
    try {
      const reservation = event.data.data();
      const storeId = reservation.storeId;
      console.log('새 예약 데이터:', reservation);  // 디버깅

      // 1. 가게의 스태프 목록 조회
      const storeDoc = await admin.firestore()
        .collection('stores')
        .doc(storeId)
        .get();

      if (!storeDoc.exists) {
        console.log('가게 정보 없음:', storeId);
        return;
      }

      const store = storeDoc.data();
      const staffs = store.staffs || [];
      console.log('스태프 목록:', staffs);  // 디버깅

      // 2. 메뉴 정보 문자열 생성
      const menuInfo = reservation.items
        .map(item => `${item.productName} ${item.quantity}개`)
        .join(', ');

      // 3. 각 스태프의 FCM 토큰 조회 및 알림 전송
      for (const staffId of staffs) {
        const userDoc = await admin.firestore()
          .collection('users')
          .doc(staffId)
          .get();

        if (!userDoc.exists) continue;

        const userData = userDoc.data();
        const fcmTokens = userData.fcmTokens || {};
        const tokens = Object.keys(fcmTokens);
        
        console.log(`스태프 ${staffId}의 토큰:`, tokens);  // 디버깅

        if (tokens.length > 0) {
          const message = {
            notification: {
              title: '새로운 예약이 들어왔습니다',
              body: `메뉴: ${menuInfo}`
            },
            data: {
              type: 'new_reservation',
              reservationId: reservation.id
            }
          };

          // 각 토큰에 개별 전송
          for (const token of tokens) {
            try {
              await admin.messaging().send({
                ...message,
                token: token
              });
              console.log(`알림 전송 성공 - 스태프: ${staffId}, 토큰: ${token}`);
            } catch (error) {
              console.error(`알림 전송 실패 - 스태프: ${staffId}, 토큰: ${token}:`, error);
            }
          }
        }
      }
    } catch (error) {
      console.error('예약 알림 처리 중 오류:', error);
      console.error('스택 트레이스:', error.stack);
    }
  });

/**
 * [B] 사장님이 예약 상태를 "수락"으로 바꾸면 => 고객에게 FCM 푸시
 */
exports.fcmOnReservationStatusChanged = functions.firestore
  .onDocumentUpdated('reservations/{reservationId}', async (event) => {
    try {
      const beforeData = event.data.before.data();
      const afterData = event.data.after.data();

      // 상태가 변경되지 않았다면 종료
      if (beforeData.status === afterData.status) return;

      const userId = afterData.userId;
      const storeName = afterData.storeName;
      const reservationId = event.data.id;

      // 고객의 FCM 토큰 조회
      const userDoc = await admin.firestore()
        .collection('users')
        .doc(userId)
        .get();

      if (!userDoc.exists) {
        console.log('사용자 정보를 찾을 수 없습니다:', userId);
        return;
      }

      const userToken = userDoc.data().fcmToken;
      if (!userToken) {
        console.log('유효한 FCM 토큰이 없습니다.');
        return;
      }

      // 상태에 따른 메시지 구성
      let title, body;
      switch (afterData.status) {
        case 'accepted':
          title = '예약이 수락되었습니다';
          body = `${storeName}\n예약번호: ${afterData.reservationNum}`;
          break;
        case 'rejected':
          title = '예약이 취소되었습니다';
          body = `${storeName}\n죄송합니다. 다른 가게를 이용해주세요.`;
          break;
        default:
          return;
      }

      // 알림 메시지 구성
      const message = {
        notification: {
          title,
          body,
        },
        data: {
          reservationId,
          type: `reservation_${afterData.status}`,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
          sound: 'default',
        },
        android: {
          priority: 'high',
          notification: {
            channelId: 'reservation_channel',
            sound: 'default',
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
            },
          },
        },
      };

      // 알림 전송
      await admin.messaging().send({
        ...message,
        token: userToken,
      });

      console.log('고객 알림 전송 완료');
    } catch (error) {
      console.error('알림 전송 중 오류:', error);
    }
  });

/**
 * [테스트용] HTTP 호출 시 임의로 FCM 보내는 예시
 *    GET/POST https://<your-region>-<project-id>.cloudfunctions.net/testFcm?token=xxx
 */
exports.testFcm = functions.https.onRequest(async (req, res) => {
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