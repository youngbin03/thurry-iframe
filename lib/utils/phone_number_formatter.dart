import 'package:flutter/services.dart';

class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;

    // 숫자만 추출
    text = text.replaceAll(RegExp(r'[^0-9]'), '');

    // 11자리를 초과하는 입력 방지
    if (text.length > 11) {
      text = text.substring(0, 11);
    }

    // 전화번호 형식에 맞게 하이픈 추가
    final formatted = <String>[];
    if (text.length >= 3) {
      formatted.add(text.substring(0, 3));
      if (text.length >= 7) {
        formatted.add(text.substring(3, 7));
        if (text.length >= 8) {
          formatted.add(text.substring(7));
        }
      } else if (text.length > 3) {
        formatted.add(text.substring(3));
      }
    } else {
      formatted.add(text);
    }

    final newText = formatted.join('-');

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}
