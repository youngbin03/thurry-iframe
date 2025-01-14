import 'dart:math';

import 'package:Thurry/services/theme_service.dart';
import 'package:flutter/material.dart';

class BottomButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isEnabled;

  const BottomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = context.color;
    final typo = context.typo;
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: TweenAnimationBuilder<double>(
        duration: Duration(
            milliseconds: bottomPadding > 0
                ? 30 // 키보드와 함께 올라갈 때
                : bottomPadding == 0
                    ? 300 // 키보드가 사라지고 32픽셀로 올라갈 때
                    : 300 // 키보드와 함께 내려갈 때
            ),
        curve: bottomPadding > 0
            ? Curves.easeOut
            : bottomPadding == 0
                ? Curves.easeOut
                : Curves.easeInOut,
        tween: Tween<double>(
          begin: max(24, bottomPadding > 0 ? bottomPadding - 16 : 12),
          end: max(24, bottomPadding > 0 ? bottomPadding - 16 : 32),
        ),
        builder: (context, value, child) => Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            bottom: value,
          ),
          child: SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: isEnabled ? onPressed : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: color.primary,
                foregroundColor: color.onPrimary,
                disabledBackgroundColor: color.hintContainer,
                disabledForegroundColor: color.subtext,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                text,
                style: typo.headline3.copyWith(
                  color: isEnabled ? color.onPrimary : color.subtext,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
