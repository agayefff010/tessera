import 'package:flutter/material.dart';

import '../../cart/tarz_price_utils.dart';
import '../../models/tarz_cart_item.dart';
import '../../theme/tarz_colors.dart';
import '../../utils/tarz_image_cache.dart';

/// Səbət məhsul sətri — Figma Cart layout.
class TarzCartItemTile extends StatelessWidget {
  const TarzCartItemTile({
    super.key,
    required this.item,
    this.onFavorite,
    this.onRemove,
    this.onIncrement,
    this.onDecrement,
  });

  final TarzCartItem item;
  final VoidCallback? onFavorite;
  final VoidCallback? onRemove;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  static const double _imageWidth = 96;
  static const double _imageHeight = 118;
  static const Color _discountRed = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] TarzCartItemTile(${item.id})');
    final c = context.tarzColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                ? Image.network(
                    item.imageUrl!,
                    width: _imageWidth,
                    height: _imageHeight,
                    fit: BoxFit.cover,
                    cacheWidth: TarzImageCache.px(context, _imageWidth),
                    cacheHeight: TarzImageCache.px(context, _imageHeight),
                    errorBuilder: (_, __, ___) => _imagePlaceholder(c),
                  )
                : item.imageAsset.isNotEmpty
                    ? Image.asset(
                        item.imageAsset,
                        width: _imageWidth,
                        height: _imageHeight,
                        fit: BoxFit.cover,
                        cacheWidth: TarzImageCache.px(context, _imageWidth),
                        cacheHeight: TarzImageCache.px(context, _imageHeight),
                        errorBuilder: (_, __, ___) => _imagePlaceholder(c),
                      )
                    : _imagePlaceholder(c),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: c.ink,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.brand,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.inkSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                _priceRow(c),
                const SizedBox(height: 12),
                _actionRow(c),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _priceRow(TarzThemeColors c) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        if (item.originalPriceLabel != null)
          Text(
            TarzPriceUtils.formatManatSpaced(
              item.originalPriceManat ?? item.priceManat,
            ),
            style: TextStyle(
              fontSize: 13,
              color: c.inkMuted.withValues(alpha: 0.85),
              decoration: TextDecoration.lineThrough,
            ),
          ),
        Text(
          TarzPriceUtils.formatManatSpaced(item.priceManat),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        if (item.badgeLabel != null)
          DecoratedBox(
            decoration: BoxDecoration(
              color: _discountRed,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              child: Text(
                item.badgeLabel!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _actionRow(TarzThemeColors c) {
    return Row(
      children: [
        _iconButton(
          icon: Icons.favorite_border_rounded,
          onTap: onFavorite,
          color: c.inkMuted,
        ),
        const SizedBox(width: 16),
        _iconButton(
          icon: Icons.delete_outline_rounded,
          onTap: onRemove,
          color: c.inkMuted,
        ),
        const Spacer(),
        _quantityStepper(c),
      ],
    );
  }

  Widget _quantityStepper(TarzThemeColors c) {
    final canDecrement = item.quantity > 1 && onDecrement != null;
    final canIncrement = onIncrement != null;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepperButton(
            icon: Icons.remove_rounded,
            enabled: canDecrement,
            semanticLabel: 'Sayını azalt',
            onTap: canDecrement ? onDecrement : null,
            c: c,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '${item.quantity}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            ),
          ),
          _stepperButton(
            icon: Icons.add_rounded,
            enabled: canIncrement,
            semanticLabel: 'Sayını artır',
            onTap: canIncrement ? onIncrement : null,
            c: c,
          ),
        ],
      ),
    );
  }

  Widget _stepperButton({
    required IconData icon,
    required bool enabled,
    required String semanticLabel,
    required TarzThemeColors c,
    VoidCallback? onTap,
  }) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(
            icon,
            size: 16,
            color: enabled
                ? c.ink
                : c.inkMuted.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Icon(
          icon,
          size: 22,
          color: color,
        ),
      ),
    );
  }

  Widget _imagePlaceholder(TarzThemeColors c) {
    return SizedBox(
      width: _imageWidth,
      height: _imageHeight,
      child: ColoredBox(color: c.fieldBg),
    );
  }
}
