import 'package:flutter/material.dart';

import '../../tarz/theme/tarz_colors.dart';

/// Ağ (qaranlıqda surface) fon, tünd incə çərçivə, pill formalı sosial giriş düyməsi.
class RegisterSocialButton extends StatelessWidget {
  const RegisterSocialButton({
    super.key,
    required this.label,
    required this.leading,
    this.onPressed,
  });

  final String label;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] RegisterSocialButton($label)');
    final c = context.tarzColors;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.ink,
          side: BorderSide(
            color: c.isDark ? c.border : const Color(0xFF2D2D2D).withValues(alpha: 0.35),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            leading,
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: c.ink,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
