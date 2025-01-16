const functions = require("firebase-functions");
const axios = require("axios");

// 카카오페이 결제 준비 API
exports.kakaoPayReady = functions.https.onRequest(async (req, res) => {
  console.log("수신된 요청 데이터:", req.body);

  const {totalAmount, orderId, userId, itemName} = req.body;

  // 데이터 유효성 검증
  if (!totalAmount || !orderId || !userId || !itemName) {
    console.error("필수 데이터가 누락되었습니다.", {totalAmount, orderId, userId, itemName});
    res.status(400).json({success: false, message: "필수 데이터가 누락되었습니다."});
    return;
  }

  const url = "https://kapi.kakao.com/v1/payment/ready";
  const headers = {
    "Authorization": `KakaoAK DEVDEF5D3347557F57D26323358EFE21B5926871`,
    "Content-Type": "application/x-www-form-urlencoded",
  };

  const params = new URLSearchParams();
  params.append("cid", "TC0ONETIME");
  params.append("partner_order_id", orderId);
  params.append("partner_user_id", userId);
  params.append("item_name", itemName);
  params.append("quantity", 1);
  params.append("total_amount", totalAmount);
  params.append("tax_free_amount", 0);
  params.append("approval_url", "https://example.com/success");
  params.append("cancel_url", "https://example.com/cancel");
  params.append("fail_url", "https://example.com/fail");

  try {
    const response = await axios.post(url, params, {headers});
    const {data} = response;

    console.log("카카오페이 응답 데이터:", data);

    res.status(200).json({
      success: true,
      next_redirect_url: data.next_redirect_pc_url,
      tid: data.tid,
    });
  } catch (error) {
    console.error("카카오페이 결제 준비 실패:", error.message);
    res.status(500).json({
      success: false,
      message: "카카오페이 결제 준비 중 오류가 발생했습니다.",
    });
  }
});
