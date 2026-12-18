import 'package:flutter/material.dart';

import '../theme/shape.dart';
import '../theme/typography.dart';

/// 文本输入：独立在页面上用描边形态，分组卡片内用裸行形态。
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.hint,
    this.bare = false,
    this.obscure = false,
    this.enabled = true,
    this.monospace = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final String? hint;
  final bool bare;
  final bool obscure;
  final bool enabled;
  final bool monospace;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = (monospace ? AppTextStyle.mono : AppTextStyle.subheadline)
        .copyWith(color: enabled ? scheme.onSurface : scheme.onSurfaceVariant);

    return TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      cursorColor: scheme.primary,
      style: style,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: suffix,
        isDense: bare,
        filled: !bare,
        contentPadding: bare
            ? const EdgeInsets.symmetric(horizontal: 2, vertical: 8)
            : null,
        border: bare ? InputBorder.none : null,
        enabledBorder: bare ? InputBorder.none : null,
        disabledBorder: bare ? InputBorder.none : null,
        focusedBorder:
            bare ? AppShape.input(color: scheme.primary, width: 2) : null,
      ),
    );
  }
}
