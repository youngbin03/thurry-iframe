/**
 * Import function triggers from their respective submodules:
 *
 * import {onCall} from "firebase-functions/v2/https";
 * import {onDocumentWritten} from "firebase-functions/v2/firestore";
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

import {onRequest} from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import { onDocumentCreated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";

// Start writing functions
// https://firebase.google.com/docs/functions/typescript

// export const helloWorld = onRequest((request, response) => {
//   logger.info("Hello logs!", {structuredData: true});
//   response.send("Hello from Firebase!");
// });

// Firebase Admin SDK 초기화
admin.initializeApp();

/**
 * Firestore 컬렉션 "notifications/{notificationId}"에
 * 새 문서가 생성되면 푸시 알림을 전송하는 예시.
 */
export const sendPushNotification = onDocumentCreated(
  "notifications/{notificationId}",
  async (event) => {
    // 새로 생성된 문서 스냅샷
    const doc = event.data;
    if (!doc) {
      console.error("문서 정보가 없습니다 (event.data is undefined).");
      return;
    }

    // 도큐먼트 필드 가져오기
    const notification = doc.data();

    const message = {
      token: notification?.token,
      notification: {
        title: notification?.title,
        body: notification?.body,
      },
      data: {
        type: notification?.type,
        reservationId: notification?.reservationId,
      },
    };

    try {
      await admin.messaging().send(message);
      console.log("푸시 알림 전송 성공:", message);
    } catch (error) {
      console.error("푸시 알림 전송 에러:", error);
    }
  }
);