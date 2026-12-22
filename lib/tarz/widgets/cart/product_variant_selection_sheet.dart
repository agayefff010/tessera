import 'package:flutter/material.dart';

import '../../models/tarz_product_detail.dart';
import '../../theme/tarz_colors.dart';
import '../../theme/tarz_spacing.dart';
import '../../utils/tarz_image_cache.dart';

class SelectedProductVariant {
  const SelectedProductVariant({
    required this.size,
    this.color,
  });

  final String size;
  final String? color;
}

/// Kombindən səbətə əlavə edərkən ölçü və ya rəng seçimi tələb olunan məhsullar üçün modal.
Future<SelectedProductVariant?> showProductVariantSelectionSheet(
  BuildContext context, {
  required TarzProductDetail detail,
}) {
  return showModalBottomSheet<SelectedProductVariant>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.tarzColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => _ProductVariantSelectionSheet(detail: detail),
  );
}

class _ProductVariantSelectionSheet extends StatefulWidget {
  const _ProductVariantSelectionSheet({required this.detail});

  final TarzProductDetail detail;

  @override
  State<_ProductVariantSelectionSheet> createState() =>
      _ProductVariantSelectionSheetState();
}

class _ProductVariantSelectionSheetState
    extends State<_ProductVariantSelectionSheet> {
  String? _selectedColor;
  String? _selectedSize;

  @override
  void initState() {
    super.initState();
    final colors = _validColors;
    if (colors.length == 1) {
      _selectedColor = colors.first;
    }

    final sizes = _availableSizesForCurrentColor;
    if (sizes.length == 1) {
      _selectedSize = sizes.first;
    }
  }

  List<String> get _validColors =>
      widget.detail.colors.where((c) => c.trim().isNotEmpty).toList();

  List<String> get _availableSizesForCurrentColor {
    return widget.detail.sizesForColor(_selectedColor);
  }

  bool get _hasSizeOptions => widget.detail.sizes.isNotEmpty;
  bool get _hasColorOptions => _validColors.isNotEmpty;

  bool get _canConfirm {
    if (_hasColorOptions && _selectedColor == null) return false;
    if (_hasSizeOptions) {
      if (_selectedSize == null) return false;
      if (!widget.detail.isSizeAvailable(_selectedSize!, color: _selectedColor)) {
        return false;
      }
    }
    return true;
  }

  void _onSelectColor(String color) {
    setState(() {
      _selectedColor = color;
      // Əgər seçilmiş ölçü bu rəngdə mövcud deyilsə, sıfırla
      if (_selectedSize != null &&
          !widget.detail.isSizeAvailable(_selectedSize!, color: color)) {
        final remainingSizes = widget.detail.sizesForColor(color);
        _selectedSize = remainingSizes.length == 1 ? remainingSizes.first : null;
      }
    });
  }

  void _onSelectSize(String size) {
    setState(() {
      _selectedSize = size;
    });
  }

  void _confirm() {
    final size = _selectedSize ??
        (widget.detail.sizes.isEmpty ? 'Standart' : widget.detail.availableSizes.firstOrNull ?? 'Standart');
    Navigator.of(context).pop(
      SelectedProductVariant(
        size: size,
        color: _selectedColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final detail = widget.detail;
    final colors = _validColors;
    final sizes = _hasSizeOptions
        ? widget.detail.sizes.map((s) => s.size).toSet().toList()
        : const <String>[];
    final imageUrl = detail.imageUrls.isNotEmpty ? detail.imageUrls.first : detail.preview.imageUrl;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: TarzSpacing.md,
          right: TarzSpacing.md,
          top: 12,
          bottom: bottomInset > 0 ? bottomInset + 8 : 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Variant seçin',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(null),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.fieldBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: c.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Məhsul məlumat kartı
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          cacheWidth: TarzImageCache.px(context, 54),
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: c.fieldBg,
                            child: const SizedBox(width: 54, height: 54),
                          ),
                        )
                      : ColoredBox(
                          color: c.fieldBg,
                          child: SizedBox(
                            width: 54,
                            height: 54,
                            child: Icon(Icons.checkroom_outlined, size: 24, color: c.inkMuted),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (detail.brand != null && detail.brand!.isNotEmpty)
                        Text(
                          detail.brand!,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.inkMuted.withValues(alpha: 0.9),
                          ),
                        ),
                      Text(
                        detail.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail.priceLabel,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Rəng seçimi
                    if (_hasColorOptions) ...[
                      Text(
                        'Rəng',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: colors.map((color) {
                          final isSelected = _selectedColor == color;
                          final hasStockInColor = widget.detail.sizesForColor(color).isNotEmpty;

                          return ChoiceChip(
                            label: Text(color),
                            selected: isSelected,
                            onSelected: hasStockInColor ? (_) => _onSelectColor(color) : null,
                            labelStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: !hasStockInColor
                                  ? c.inkMuted.withValues(alpha: 0.4)
                                  : (isSelected ? c.primaryButtonFg : c.ink),
                            ),
                            selectedColor: c.primaryButtonBg,
                            backgroundColor: c.fieldBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: isSelected
                                    ? c.primaryButtonBg
                                    : c.border,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                    ],
                    // Ölçü seçimi
                    if (_hasSizeOptions) ...[
                      Text(
                        'Ölçü',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: sizes.map((size) {
                          final isSelected = _selectedSize == size;
                          final isAvailable = widget.detail.isSizeAvailable(
                            size,
                            color: _selectedColor,
                          );

                          return ChoiceChip(
                            label: Text(size),
                            selected: isSelected,
                            onSelected: isAvailable ? (_) => _onSelectSize(size) : null,
                            labelStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: !isAvailable
                                  ? c.inkMuted.withValues(alpha: 0.4)
                                  : (isSelected ? c.primaryButtonFg : c.ink),
                            ),
                            selectedColor: c.primaryButtonBg,
                            backgroundColor: c.fieldBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: isSelected
                                    ? c.primaryButtonBg
                                    : c.border,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _canConfirm ? _confirm : null,
                style: FilledButton.styleFrom(
                  backgroundColor: c.primaryButtonBg,
                  foregroundColor: c.primaryButtonFg,
                  disabledBackgroundColor: c.border,
                  disabledForegroundColor: c.inkMuted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Təsdiq et',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

