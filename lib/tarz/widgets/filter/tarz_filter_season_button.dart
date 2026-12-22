import 'package:flutter/material.dart';

import '../../theme/tarz_colors.dart';

/// Fəsil düyməsi — Figma: 32px hündürlük, incə kontur, sol ikon.
class TarzFilterSeasonButton extends StatelessWidget {
  const TarzFilterSeasonButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  static const double height = 32;
  static const double radius = 2;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            color: selected ? c.surface : c.fieldBg,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: selected ? c.ink : c.border,
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: selected ? c.ink : c.inkMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                      color: selected ? c.ink : c.inkMuted,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
