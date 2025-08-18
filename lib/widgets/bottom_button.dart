import 'dart:math';

import 'package:Thurry/services/theme_service.dart';
import 'package:flutter/material.dart';

class BottomButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isEnabled;
  final bool isLoading;
  final double? bottomPadding;

  const BottomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isEnabled = true,
    this.isLoading = false,
    this.bottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    final color = context.color;
    final typo = context.typo;
    final keyboardPadding = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: TweenAnimationBuilder<double>(
        duration: Duration(
            milliseconds: keyboardPadding > 0
                ? 30
                : keyboardPadding == 0
                    ? 300
                    : 300),
        curve: keyboardPadding > 0
            ? Curves.easeOut
            : keyboardPadding == 0
                ? Curves.easeOut
                : Curves.easeInOut,
        tween: Tween<double>(
          begin: max(24,
              keyboardPadding > 0 ? keyboardPadding - 16 : bottomPadding ?? 12),
          end: max(
              24, keyboardPadding > 0 ? keyboardPadding : bottomPadding ?? 16),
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
              onPressed: (isEnabled && !isLoading) ? onPressed : null,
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
              child: isLoading
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isEnabled ? color.onPrimary : color.subtext,
                        ),
                      ),
                    )
                  : Text(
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
