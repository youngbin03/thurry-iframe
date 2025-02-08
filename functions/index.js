const functions = require("firebase-functions");
const axios = require("axios");
const admin = require("firebase-admin");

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
