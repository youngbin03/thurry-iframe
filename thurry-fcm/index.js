// thurry-fcm/index.js

const { onValueCreated, onValueUpdated } = require('firebase-functions/v2/database');
const { onRequest } = require('firebase-functions/v2/https');
const { onSchedule } = require('firebase-functions/v2/scheduler');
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
 * [새기능] 할인 메뉴 관리에서 메뉴를 처음 등록할 때 => 알림 설정한 고객들에게 FCM 알림 전송
 */
exports.sendMenuNotification = onValueCreated(
  {
    ref: "/dailyDiscounts/{storeId}/{today}",
    region: 'asia-southeast1'
  },
  async (event) => {
    const storeId = event.params.storeId;
    const today = event.params.today;
    
    console.log('[할인메뉴등록-시작] 할인 메뉴 등록 감지:', {
      storeId,
      today,
      timestamp: new Date().toISOString()
    });
    
    try {
      // 매장 정보 가져오기
      const storeSnapshot = await db.ref(`/stores/${storeId}`).once('value');
      
      if (!storeSnapshot.exists()) {
        console.log('[할인메뉴등록-오류] 매장 정보를 찾을 수 없습니다:', storeId);
        return null;
      }
      
      const storeData = storeSnapshot.val();
      const storeName = storeData.name || '매장';
      
      console.log('[할인메뉴등록-매장정보] 조회 완료:', {
        storeId,
        storeName
      });
      
      // 해당 매장을 알림 설정한 사용자들 찾기
      const usersSnapshot = await db.ref('/users').once('value');
      
      if (!usersSnapshot.exists()) {
        console.log('[할인메뉴등록-종료] 사용자 정보 없음');
        return null;
      }
      
      const users = usersSnapshot.val();
      let notificationCount = 0;
      
      // 각 사용자별로 알림 설정 확인
      for (const [userId, userData] of Object.entries(users)) {
        try {
          const notificationStores = userData.notificationStores || [];
          
          // 현재 매장을 알림 설정한 사용자인지 확인
          if (!notificationStores.includes(storeId)) {
            continue; // 이 매장에 대한 알림 설정이 없음
          }
          
          console.log('[할인메뉴등록-알림대상] 발견:', {
            userId,
            userName: userData.name || '사용자',
            storeId
          });
          
          // 사용자의 FCM 토큰 가져오기
          const fcmTokens = userData.fcmTokens || {};
          const tokens = Object.keys(fcmTokens);
          
          if (tokens.length === 0) {
            console.log('[할인메뉴등록-토큰없음] FCM 토큰이 없는 사용자:', userId);
            continue;
          }
          
          // FCM 메시지 구성
          const message = {
            notification: {
              title: `${storeName}이 오픈했어요!`,
              body: `할인 메뉴를 확인해보세요`
            },
            data: {
              type: 'store_open',
              storeId: storeId,
              storeName: storeName
            }
          };
          
          // 각 토큰으로 메시지 전송
          for (const token of tokens) {
            try {
              await admin.messaging().send({
                ...message,
                token: token
              });
              
              console.log('[할인메뉴등록-FCM] 전송 성공:', {
                userId,
                token: token.substring(0, 20) + '...',
                storeName
              });
              
              notificationCount++;
            } catch (fcmError) {
              console.error('[할인메뉴등록-FCM] 전송 실패:', {
                userId,
                token: token.substring(0, 20) + '...',
                error: fcmError.message
              });
              
              // 무효한 토큰 자동 정리
              if (fcmError.code === 'messaging/registration-token-not-registered') {
                await db.ref(`users/${userId}/fcmTokens/${token}`).remove();
                console.log('[할인메뉴등록-FCM] 무효 토큰 삭제:', {
                  userId,
                  token: token.substring(0, 20) + '...'
                });
              }
            }
          }
        } catch (userError) {
          console.error('[할인메뉴등록-사용자처리] 오류:', {
            userId,
            error: userError.message
          });
        }
      }
      
      console.log('[할인메뉴등록-완료] 알림 발송 완료:', {
        storeId,
        storeName,
        notificationCount,
        timestamp: new Date().toISOString()
      });
      
      return null;
    } catch (error) {
      console.error('[할인메뉴등록-치명적오류]', {
        storeId,
        today,
        error: error.message,
        stack: error.stack
      });
      return null;
    }
  }
);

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

/**
 * [미처리 예약 알림] 30초마다 실행되어 미처리 예약에 대해 사장님에게 리마인더 알림 발송
 */
exports.sendPendingReservationReminders = onSchedule(
  {
    schedule: 'every 1 minutes',
    region: 'asia-southeast1',
    timeZone: 'Asia/Seoul'
  },
  async (event) => {
    console.log('[리마인더-시작] 미처리 예약 체크 시작:', {
      timestamp: new Date().toISOString()
    });

    try {
      const now = Date.now();
      const oneMinuteAgo = now - (60 * 1000); // 1분 전
      
      // 모든 예약 조회
      const reservationsSnapshot = await db.ref('/reservations').once('value');
      
      if (!reservationsSnapshot.exists()) {
        console.log('[리마인더-종료] 예약 데이터 없음');
        return null;
      }

      const reservations = reservationsSnapshot.val();
      let reminderCount = 0;

      // 각 예약을 체크
      for (const [reservationId, reservationData] of Object.entries(reservations)) {
        try {
          // 예약 상태가 pending이 아니면 스�ip
          if (reservationData.status && reservationData.status !== 'pending') {
            continue;
          }

          // createdAt이 없거나 1분 이내라면 skip
          const createdAt = reservationData.createdAt;
          if (!createdAt || createdAt > oneMinuteAgo) {
            continue;
          }

          // 마지막 리마인더 알림이 1분 이내라면 skip (중복 방지)
          const lastReminderAt = reservationData.lastReminderAt || 0;
          if (lastReminderAt > oneMinuteAgo) {
            continue;
          }

          console.log('[리마인더-대상] 미처리 예약 발견:', {
            reservationId,
            createdAt: new Date(createdAt).toISOString(),
            agingSeconds: Math.floor((now - createdAt) / 1000),
            reminderCount: (reservationData.reminderCount || 0) + 1
          });

          // 매장 정보 확인
          const storeId = reservationData.storeId;
          if (!storeId) {
            console.warn('[리마인더-스킵] storeId 없음:', reservationId);
            continue;
          }

          // 메뉴 정보 구성
          const items = reservationData.items || [];
          const firstItem = items[0]?.productName || '메뉴';
          const remainingCount = items.length > 1 ? ` 외 ${items.length - 1}개` : '';
          const reminderNumber = (reservationData.reminderCount || 0) + 1;

          // 매장 스태프 목록 조회
          const staffsSnapshot = await db.ref(`/stores/${storeId}/staffs`).once('value');
          
          if (!staffsSnapshot.exists()) {
            console.warn('[리마인더-스킵] 스태프 정보 없음:', storeId);
            continue;
          }

          const staffIds = staffsSnapshot.val();
          let notificationSent = false;

          // 각 스태프에게 리마인더 알림 발송
          for (const staffId of staffIds) {
            try {
              const tokensSnapshot = await db.ref(`users/${staffId}/fcmTokens`).once('value');
              
              if (!tokensSnapshot.exists()) {
                continue;
              }

              const tokens = Object.keys(tokensSnapshot.val());

              // 각 토큰으로 리마인더 메시지 전송
              for (const token of tokens) {
                try {
                  await admin.messaging().send({
                    token: token,
                    notification: {
                      title: `🔔 주문 확인 필요 (${reminderNumber}번째 알림)`,
                      body: `${firstItem}${remainingCount} 예약을 확인해주세요!`
                    },
                    data: {
                      type: 'pending_reservation_reminder',
                      reservationId: reservationId,
                      reminderNumber: reminderNumber.toString(),
                      agingMinutes: Math.floor((now - createdAt) / (60 * 1000)).toString()
                    },
                    android: {
                      priority: 'high',
                      notification: {
                        channelId: 'urgent_notifications',
                        priority: 'high',
                        defaultSound: true,
                        defaultVibrateTimings: true
                      }
                    },
                    apns: {
                      payload: {
                        aps: {
                          sound: 'default',
                          badge: 1
                        }
                      }
                    }
                  });

                  console.log('[리마인더-FCM] 전송 성공:', {
                    reservationId,
                    staffId,
                    token: token.substring(0, 20) + '...',
                    reminderNumber
                  });

                  notificationSent = true;
                } catch (fcmError) {
                  console.error('[리마인더-FCM] 전송 실패:', {
                    reservationId,
                    staffId,
                    token: token.substring(0, 20) + '...',
                    error: fcmError.message
                  });

                  // 무효한 토큰 자동 삭제
                  if (fcmError.code === 'messaging/registration-token-not-registered') {
                    await db.ref(`users/${staffId}/fcmTokens/${token}`).remove();
                    console.log('[리마인더-FCM] 무효 토큰 삭제:', {
                      staffId,
                      token: token.substring(0, 20) + '...'
                    });
                  }
                }
              }
            } catch (staffError) {
              console.error('[리마인더-스태프처리] 오류:', {
                reservationId,
                staffId,
                error: staffError.message
              });
            }
          }

          // 리마인더 알림이 성공적으로 발송된 경우만 기록 업데이트
          if (notificationSent) {
            await db.ref(`/reservations/${reservationId}`).update({
              lastReminderAt: now,
              reminderCount: reminderNumber
            });

            reminderCount++;
            console.log('[리마인더-업데이트] 예약 리마인더 기록 업데이트:', {
              reservationId,
              reminderNumber,
              lastReminderAt: new Date(now).toISOString()
            });
          }

        } catch (reservationError) {
          console.error('[리마인더-예약처리] 오류:', {
            reservationId,
            error: reservationError.message
          });
        }
      }

      console.log('[리마인더-완료] 리마인더 알림 발송 완료:', {
        totalReminders: reminderCount,
        timestamp: new Date().toISOString()
      });

      return null;
    } catch (error) {
      console.error('[리마인더-치명적오류]', {
        error: error.message,
        stack: error.stack,
        timestamp: new Date().toISOString()
      });
      return null;
    }
  }
);

/**
 * 카카오톡 공유 웹훅 핸들러
 * 사용자가 카카오톡 공유를 성공하면 떠리 패스권을 지급
 */
exports.kakaoShareWebhook = onRequest({ region: 'us-central1' }, async (req, res) => {
  try {
    console.log('카카오톡 공유 웹훅 수신:', req.body, req.query);
    
    // 카카오에서 보낸 요청인지 검증
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('KakaoAK ')) {
      console.error('인증 헤더 없음 또는 잘못된 형식');
      return res.status(401).send('Unauthorized');
    }

    // GET 방식과 POST 방식 모두 지원
    const data = req.method === 'GET' ? req.query : req.body;
    const { 
      CHAT_TYPE, 
      HASH_CHAT_ID, 
      TEMPLATE_ID,
      user_id, 
      action, 
      share_type 
    } = data;

    console.log('웹훅 데이터 파싱:', { 
      CHAT_TYPE, 
      HASH_CHAT_ID, 
      TEMPLATE_ID,
      user_id, 
      action, 
      share_type 
    });

    // 떠리 패스권 공유인지 확인
    if (action === 'thurry_pass_share' && user_id) {
      console.log(`사용자 ${user_id}의 떠리 패스권 공유 성공`);
      
      try {
        // Firestore에서 기존 활성 패스권 확인
        const existingPassQuery = await admin.firestore()
          .collection('thurry-pass')
          .where('userId', '==', user_id)
          .where('status', '==', 'active')
          .limit(1)
          .get();

        if (!existingPassQuery.empty) {
          console.log(`사용자 ${user_id}는 이미 활성 패스권 보유`);
          return res.status(200).send('Already has active pass');
        }

        // 패스권 시작일 계산 (9월 1일 기준)
        const now = new Date();
        const targetDate = new Date(2024, 8, 1); // 9월 1일 (월은 0부터 시작)
        
        let startDate;
        if (now < targetDate) {
          startDate = targetDate; // 9월 1일 이전이면 9월 1일부터
        } else {
          startDate = new Date(now.getFullYear(), now.getMonth(), now.getDate()); // 당일부터
        }

        // 일주일 패스권 종료일 계산
        const endDate = new Date(startDate);
        endDate.setDate(endDate.getDate() + 7);

        // 떠리 패스권 생성
        const passData = {
          userId: user_id,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          startDate: admin.firestore.Timestamp.fromDate(startDate),
          endDate: admin.firestore.Timestamp.fromDate(endDate),
          passType: 'weekly',
          isEventPass: true, // 카카오톡 공유로 받은 이벤트 패스권
          status: 'active',
        };

        // Firestore에 패스권 저장
        const passRef = await admin.firestore()
          .collection('thurry-pass')
          .add(passData);

        console.log(`떠리 패스권 생성 완료: ${passRef.id}`);

        // 공유 성공 히스토리 기록
        await admin.firestore()
          .collection('share-history')
          .add({
            userId: user_id,
            action: action,
            shareType: share_type || 'preorder',
            chatType: CHAT_TYPE,
            hashChatId: HASH_CHAT_ID,
            templateId: TEMPLATE_ID,
            passId: passRef.id,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });

        // 사용자에게 FCM 알림 전송 (선택사항)
        try {
          const userDoc = await admin.firestore()
            .collection('users')
            .doc(user_id)
            .get();

          if (userDoc.exists) {
            const userData = userDoc.data();
            const fcmTokens = userData.fcmTokens || {};
            const tokens = Object.keys(fcmTokens);

            if (tokens.length > 0) {
              const message = {
                notification: {
                  title: '🎉 떠리 패스권 발급 완료!',
                  body: '카카오톡 공유 완료! 이제 매일 무료빵 1개씩 받아가세요.',
                },
                data: {
                  type: 'pass_issued',
                  passId: passRef.id,
                },
              };

              await admin.messaging().sendToDevice(tokens, message);
              console.log(`FCM 알림 전송 완료: ${user_id}`);
            }
          }
        } catch (fcmError) {
          console.error('FCM 알림 전송 실패:', fcmError);
          // FCM 실패는 전체 프로세스를 중단하지 않음
        }

      } catch (firestoreError) {
        console.error('패스권 생성 실패:', firestoreError);
        return res.status(500).send('Pass creation failed');
      }
    }

    // 다른 공유 액션 처리 (상품 공유 등)
    else if (action === 'product_share' && user_id) {
      console.log(`사용자 ${user_id}의 상품 공유 성공`);
      
      // 상품 공유 리워드 지급
      await admin.firestore()
        .collection('users')
        .doc(user_id)
        .update({
          shareRewardCount: admin.firestore.FieldValue.increment(1),
          totalRewardPoints: admin.firestore.FieldValue.increment(100), // 100포인트 지급
          lastShareDate: admin.firestore.FieldValue.serverTimestamp(),
        });

      // 리워드 히스토리 기록
      await admin.firestore()
        .collection('reward-history')
        .add({
          userId: user_id,
          type: 'product_share',
          points: 100,
          description: '상품 카카오톡 공유 리워드',
          chatType: CHAT_TYPE,
          hashChatId: HASH_CHAT_ID,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    }

    res.status(200).send('OK');
  } catch (error) {
    console.error('카카오톡 공유 웹훅 처리 실패:', error);
    res.status(500).send('Internal Server Error');
  }
});

/**
 * 만료된 패스권 일괄 업데이트 (매일 자정 실행)
 */
exports.updateExpiredPasses = onSchedule(
  {
    schedule: '0 0 * * *', // 매일 자정 실행
    timeZone: 'Asia/Seoul',
    region: 'asia-southeast1'
  },
  async (event) => {
    try {
      console.log('만료된 패스권 일괄 업데이트 시작');
      
      const now = new Date();
      const expiredPassesQuery = await admin.firestore()
        .collection('thurry-pass')
        .where('status', '==', 'active')
        .where('endDate', '<', admin.firestore.Timestamp.fromDate(now))
        .get();

      if (expiredPassesQuery.empty) {
        console.log('만료된 패스권 없음');
        return null;
      }

      const batch = admin.firestore().batch();
      
      expiredPassesQuery.docs.forEach((doc) => {
        batch.update(doc.ref, { status: 'expired' });
      });

      await batch.commit();
      console.log(`만료된 패스권 ${expiredPassesQuery.docs.length}개 업데이트 완료`);
      
      return null;
    } catch (error) {
      console.error('만료된 패스권 업데이트 실패:', error);
      return null;
    }
  });