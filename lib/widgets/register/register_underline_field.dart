import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../tarz/theme/tarz_colors.dart';

/// Figma üslubunda: label + alt xətt ilə mətn sahəsi.
class RegisterUnderlineField extends StatelessWidget {
  const RegisterUnderlineField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.obscureText = false,
    this.textInputAction,
    this.onSubmitted,
  });

  final String label;
  final String hint;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] RegisterUnderlineField($label)');
    final c = context.tarzColors;
    final lineColor = c.isDark ? c.border : const Color(0xFFC9C9C9);
    final softKeyboard = keyboardType == TextInputType.emailAddress ||
        keyboardType == TextInputType.phone ||
        obscureText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          obscureText: obscureText,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          autocorrect: !softKeyboard,
          enableSuggestions: !softKeyboard,
          style: TextStyle(fontSize: 16, color: c.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: c.inkMuted, fontSize: 15),
            isDense: true,
            contentPadding: const EdgeInsets.only(bottom: 10),
            border: InputBorder.none,
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: lineColor, width: 1),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: c.ink, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
