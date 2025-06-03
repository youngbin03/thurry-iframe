import 'package:flutter/material.dart';

void showLoadingDialog(BuildContext context, {String message = '처리 중입니다...'}) {
  showDialog(
    barrierDismissible: false, // 뒤로 가기 차단
    context: context,
    builder: (context) => WillPopScope(
      onWillPop: () async => false,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const CircularProgressIndicator.adaptive(), // 플랫폼 스타일 맞춤
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
}
