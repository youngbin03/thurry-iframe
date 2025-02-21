const functions = require("firebase-functions");
const axios = require("axios");
const admin = require("firebase-admin");

admin.initializeApp();

// 카카오페이 결제 준비
exports.kakaoPayReady = functions.https.onRequest(async (req, res) => {
  console.log("수신된 요청 데이터:", req.body);

  const {totalAmount, orderId, userId, itemName} = req.body.data || {};

  // 데이터 유효성 검증
  if (!totalAmount || !orderId || !userId || !itemName) {
    console.error("필수 데이터가 누락되었습니다.", {totalAmount, orderId, userId, itemName});
    res.status(400).json({
      data: {
        success: false,
        message: "필수 데이터가 누락되었습니다.",
      },
    });
    return;
  }

  const url = "https://open-api.kakaopay.com/online/v1/payment/ready";
  const headers = {
    "Authorization": "SECRET_KEY DEV45AE7954CB4802FE127F72962BFC93EAD2B7D",
    "Content-Type": "application/json",
  };

  const requestData = {
    cid: "TC0ONETIME",
    partner_order_id: orderId,
    partner_user_id: userId,
    item_name: itemName,
    quantity: 1,
    total_amount: totalAmount,
    tax_free_amount: 0,
    approval_url: "https://us-central1-thurry-a244e.cloudfunctions.net/kakaoPaySuccess",
    cancel_url: "https://us-central1-thurry-a244e.cloudfunctions.net/kakaoPayCancel",
    fail_url: "https://us-central1-thurry-a244e.cloudfunctions.net/kakaoPayFail",
  };

  console.log("카카오 API 요청 데이터:", {
    headers,
    body: requestData,
  });

  try {
    const response = await axios.post(url, requestData, {headers});
    const {data} = response;

    console.log("카카오페이 응답 데이터:", data);

    res.status(200).json({
      data: {
        success: true,
        next_redirect_url: data.next_redirect_mobile_url,
        tid: data.tid,
      },
    });
  } catch (error) {
    console.error("카카오페이 결제 준비 실패:", error.message);
    if (error.response) {
      console.error("응답 데이터:", error.response.data);
      console.error("응답 상태 코드:", error.response.status);
    }
    res.status(500).json({
      data: {
        success: false,
        message: "카카오페이 결제 준비 중 오류가 발생했습니다.",
      },
    });
  }
});

// 결제 성공 핸들러
exports.kakaoPaySuccess = functions.https.onRequest((req, res) => {
  const query = req.query;
  console.log("결제 성공 데이터:", query);

  // 성공 처리 로직
  res.status(200).json({
    data: {
      success: true,
      message: "결제가 성공적으로 완료되었습니다.",
    },
  });
});

// 결제 취소 핸들러
exports.kakaoPayCancel = functions.https.onRequest((req, res) => {
  const query = req.query;
  console.log("결제 취소 데이터:", query);

  // 취소 처리 로직
  res.status(200).json({
    data: {
      success: false,
      message: "결제가 취소되었습니다.",
    },
  });
});

// 결제 실패 핸들러
exports.kakaoPayFail = functions.https.onRequest((req, res) => {
  const query = req.query;
  console.log("결제 실패 데이터:", query);

  // 실패 처리 로직
  res.status(200).json({
    data: {
      success: false,
      message: "결제가 실패하였습니다.",
    },
  });
});

// FCM 알림 전송 함수 추가
exports.sendFCMNotification = functions.firestore
  .document('notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    const notification = snap.data();
    
    try {
      await admin.messaging().send({
        token: notification.token,
        notification: {
          title: notification.title,
          body: notification.body,
        },
        android: {
          priority: 'high',
        },
        apns: {
          payload: {
            aps: {
              contentAvailable: true,
              priority: '5',
            },
          },
        },
      });
    } catch (error) {
      console.error('FCM 전송 실패:', error);
    }
  });

/**
 * [1] 새 예약이 생성되면 => "모든 스태프"에게 FCM 알림
 */
exports.onReservationCreated = functions.database
  .ref('/reservations/{reservationId}')
  .onCreate(async (snapshot, context) => {
    try {
      const reservation = snapshot.val();
      const storeId = reservation.storeId;

      // 1. 해당 가게의 스태프 목록 조회
      const storeSnapshot = await admin
        .database()
        .ref(`stores/${storeId}/staffs`)
        .once("value");
      
      const staffUids = storeSnapshot.val() || [];

      // 2. 메뉴 정보 문자열 생성
      const menuInfo = reservation.items
        .map(item => `${item.productName} ${item.quantity}개`)
        .join(', ');

      // 3. 각 스태프의 FCM 토큰 조회 및 알림 전송
      const staffTokensPromises = staffUids.map(async (staffUid) => {
        const tokenSnapshot = await admin
          .database()
          .ref(`users/${staffUid}/fcmTokens`)
          .once("value");
        
        const tokens = tokenSnapshot.val() || {};
        return Object.keys(tokens); // fcmTokens 객체의 키들을 토큰으로 사용
      });

      const allTokens = (await Promise.all(staffTokensPromises)).flat();

      if (allTokens.length > 0) {
        // 4. FCM 메시지 구성
        const message = {
          notification: {
            title: '새로운 예약이 들어왔습니다',
            body: `메뉴: ${menuInfo}\n픽업 예정: ${new Date(reservation.pickupTime).toLocaleTimeString()}`
          },
          data: {
            type: 'new_reservation',
            reservationId: reservation.id,
            storeId: storeId
          }
        };

        // 5. 알림 전송
        const response = await admin.messaging().sendToDevice(allTokens, message);
        console.log('FCM 전송 결과:', response);

        // 6. 실패한 토큰 처리
        const failedTokens = [];
        response.results.forEach((result, index) => {
          if (result.error) {
            failedTokens.push(allTokens[index]);
            console.error('토큰 전송 실패:', result.error.message);
          }
        });
      }
    } catch (error) {
      console.error('예약 알림 처리 중 오류:', error);
    }
  });

/**
 * [2] 예약이 "수락(accepted)" 상태로 바뀌면 => "고객"에게 FCM 알림
 * (이 부분은 이전과 동일)
 */
exports.onReservationStatusChanged = functions.database
  .ref("/reservations/{reservationId}/status")
  .onUpdate(async (change, context) => {
    // ... 이전 코드와 동일 ...
  });
