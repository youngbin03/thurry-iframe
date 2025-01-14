import 'package:Thurry/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class InputField extends StatefulWidget {
  const InputField({
    super.key,
    this.hint,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.focusNode,
    this.autofocus = false,
  });

  final String? hint;
  final TextEditingController? controller;
  final void Function(String text)? onChanged;
  final void Function(String text)? onSubmitted;
  final void Function()? onClear;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<InputField> createState() => _InputFieldState();
}

class _InputFieldState extends State<InputField> {
  late final TextEditingController controller =
      widget.controller ?? TextEditingController();

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,

      /// 텍스트 변경시
      onChanged: (value) {
        setState(() {});
        widget.onChanged?.call(value);
      },

      /// 엔터 누를 때
      onSubmitted: widget.onSubmitted,

      /// 텍스트 스타일
      style: context.typo.headline5.copyWith(
        color: context.color.text,
      ),

      /// 커서 색상
      cursorColor: context.color.primary,
      decoration: InputDecoration(
        border: OutlineInputBorder(
          borderSide: BorderSide(
            width: 1,
            color: context.color.hintContainer,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        // 포커스 됐을 때의 테두리 스타일
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            width: 1,
            color: context.color.hintContainer,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        // 기본 테두리 스타일
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            width: 1,
            color: context.color.hintContainer,
          ),
          borderRadius: BorderRadius.circular(16),
        ),

        /// 배경 색상
        filled: true,
        fillColor: context.color.hintContainer,

        /// 힌트 스타일
        hintStyle: context.typo.headline5.copyWith(
          fontWeight: context.typo.light,
          color: context.color.subtext,
        ),
        hintText: widget.hint,

        /// padding
        contentPadding: const EdgeInsets.symmetric(
          vertical: 11.5,
          horizontal: 16,
        ),

        /// 삭제 버튼
        suffixIcon: controller.text.isEmpty
            ? null
            : GestureDetector(
                onTap: () {
                  setState(() {
                    controller.clear();
                    widget.onClear?.call();
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SvgPicture.asset(
                    'assets/icons/close.svg',
                    colorFilter: ColorFilter.mode(
                      context.color.subtext,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
