import 'package:flutter/material.dart';

import '../../models/plp_category_option.dart';
import '../../models/tarz_children_catalogue_block.dart';

/// Uşaq kataloqu vizual bloku — 50/50 mətn/şəkil, pastel fon.
class ChildrenCatalogueBlock extends StatelessWidget {
  const ChildrenCatalogueBlock({
    super.key,
    required this.data,
    required this.onBlockTap,
    this.onSubcategoryTap,
  });

  final TarzChildrenCatalogueBlock data;
  final VoidCallback onBlockTap;
  final ValueChanged<PlpCategoryOption>? onSubcategoryTap;

  static const double _blockHeight = 168;
  static const Color _titleColor = Color(0xFF111111);
  static const Color _subcategoryColor = Color(0xFF444444);

  static double _resolveBlockHeight(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return (_blockHeight * scale).clamp(_blockHeight, 200);
  }

  @override
  Widget build(BuildContext context) {
    final minHeight = _resolveBlockHeight(context);

    if (data.fullWidthBanner) {
      return Material(
        color: data.backgroundColor,
        child: InkWell(
          onTap: onBlockTap,
          child: SizedBox(
            height: minHeight,
            width: double.infinity,
            child: Image.asset(
              data.imageAsset,
              fit: BoxFit.fill,
              errorBuilder: (_, __, ___) => ColoredBox(
                color: data.backgroundColor,
                child: const Center(
                  child: Icon(Icons.image_outlined, color: Color(0xFF999999)),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final textSide = _TextSide(
      title: data.title,
      subcategories: data.subcategories,
      onSubcategoryTap: onSubcategoryTap,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final aspectRatio = data.imageAspectRatio;
        final blockHeight = aspectRatio != null &&
                aspectRatio > 0 &&
                constraints.maxWidth.isFinite
            ? ((constraints.maxWidth / 2) / aspectRatio).clamp(minHeight, 280.0)
            : minHeight;
        final imageSide = _ImageSide(
          asset: data.imageAsset,
          height: blockHeight,
          alignment: data.imageAlignment,
        );

        return Material(
          color: data.backgroundColor,
          child: InkWell(
            onTap: onBlockTap,
            child: SizedBox(
              height: blockHeight,
              width: double.infinity,
              child: Row(
                children: data.imageOnLeft
                    ? [imageSide, textSide]
                    : [textSide, imageSide],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TextSide extends StatelessWidget {
  const _TextSide({
    required this.title,
    required this.subcategories,
    this.onSubcategoryTap,
  });

  final String title;
  final List<PlpCategoryOption> subcategories;
  final ValueChanged<PlpCategoryOption>? onSubcategoryTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ChildrenCatalogueBlock._titleColor,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: subcategories.map((option) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => onSubcategoryTap?.call(option),
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          option.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: ChildrenCatalogueBlock._subcategoryColor,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageSide extends StatelessWidget {
  const _ImageSide({
    required this.asset,
    required this.height,
    required this.alignment,
  });

  final String asset;
  final double height;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        width: double.infinity,
        height: height,
        alignment: alignment,
        errorBuilder: (_, __, ___) => ColoredBox(
          color: Colors.black.withValues(alpha: 0.06),
          child: const Center(
            child: Icon(Icons.image_outlined, color: Color(0xFF999999)),
          ),
        ),
      ),
    );
  }
}
