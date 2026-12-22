import 'package:flutter/material.dart';

import '../tarz_cart_icon_button.dart';
import '../../theme/tarz_colors.dart';

/// Kataloq üst sətri — axtarış pill + səbət düyməsi.
class CatalogueSearchBar extends StatelessWidget {
  const CatalogueSearchBar({
    super.key,
    required this.onSearchTap,
    required this.onCartTap,
  });

  final VoidCallback onSearchTap;
  final VoidCallback onCartTap;

  static const double _size = 46;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    debugPrint('[rebuild] CatalogueSearchBar');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: c.fieldBg,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: onSearchTap,
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: _size,
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      Icon(
                        Icons.search_rounded,
                        size: 22,
                        color: c.inkMuted.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Məhsul və ya brend',
                        style: TextStyle(
                          fontSize: 14,
                          color: c.inkMuted.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: c.fieldBg,
            shape: const CircleBorder(),
            child: SizedBox(
              width: _size,
              height: _size,
              child: TarzCartIconButton(onPressed: onCartTap),
            ),
          ),
        ],
      ),
    );
  }
}
