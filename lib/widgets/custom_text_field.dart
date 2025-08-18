import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/theme_service.dart';

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;
  final Widget? suffixWidget;
  final String? errorText;
  final bool readOnly;
  final VoidCallback? onTap;
  final FocusNode? focusNode;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.suffixWidget,
    this.errorText,
    this.readOnly = false,
    this.onTap,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final typo = context.typo;
    final color = context.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (controller.text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 0),
            child: Text(
              hintText,
              style: typo.body2.copyWith(
                color: color.onHintContainer,
              ),
            ),
          ),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          readOnly: readOnly, // 읽기 전용 여부 적용
          onTap: onTap, // 탭 이벤트 콜백 적용
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: typo.headline4.copyWith(
              color: color.hint,
            ),
            errorStyle: const TextStyle(
              height: 0,
              color: Colors.transparent,
            ),
            border: UnderlineInputBorder(
              borderSide: BorderSide(
                color: color.hint,
                width: 1.0,
              ),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: color.hint,
                width: 1.0,
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: color.primary,
                width: 2.5,
              ),
            ),
            errorBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Colors.red,
                width: 2.5,
              ),
            ),
            focusedErrorBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Colors.red,
                width: 2.5,
              ),
            ),
            suffixIcon: suffixWidget,
          ),
          style: typo.headline4.copyWith(
            color: color.text,
            fontWeight: typo.semiBold,
          ),
          validator:
              validator ?? (value) => value?.isEmpty ?? true ? hintText : null,
          autovalidateMode: AutovalidateMode.onUserInteraction,
        ),
        Builder(
          builder: (context) {
            final error = errorText ?? (validator?.call(controller.text));
            if (!controller.text.isNotEmpty || error == null) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: EdgeInsets.only(top: errorText != null ? 8 : 0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  error,
                  style: typo.body1.copyWith(color: Colors.red),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
