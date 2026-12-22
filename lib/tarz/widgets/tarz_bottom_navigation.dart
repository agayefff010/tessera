import 'package:flutter/material.dart';

import '../data/tarz_nav_assets.dart';
import '../theme/tarz_colors.dart';

/// 5 ikonlu alt naviqasiya — kataloq, kombinlərim, ana səhifə, seçilmişlər, profil.
class TarzBottomNavigation extends StatelessWidget {
  const TarzBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onChanged,
  });

  final int currentIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] TarzBottomNavigation');
    final c = context.tarzColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.navBg,
        border: Border(top: BorderSide(color: c.navBorder)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _assetItem(c, 0, TarzNavAssets.catalog),
              _assetItem(c, 1, TarzNavAssets.hanger),
              _homeItem(c, 2),
              _item(c, 3, Icons.favorite_border_rounded),
              _item(c, 4, Icons.person_outline_rounded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(TarzThemeColors c, int index, IconData icon) {
    final sel = currentIndex == index;
    return IconButton(
      onPressed: () => onChanged(index),
      icon: Icon(
        icon,
        size: 24,
        color: sel ? c.ink : c.navInactive,
      ),
    );
  }

  Widget _assetItem(TarzThemeColors c, int index, String asset) {
    final sel = currentIndex == index;
    return IconButton(
      onPressed: () => onChanged(index),
      icon: _tintedAsset(
        asset,
        color: sel ? c.ink : c.navInactive,
        size: 24,
      ),
    );
  }

  Widget _homeItem(TarzThemeColors c, int index) {
    final sel = currentIndex == index;
    return GestureDetector(
      onTap: () => onChanged(index),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: sel ? c.primaryButtonBg : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: _tintedAsset(
            TarzNavAssets.home,
            color: sel ? c.primaryButtonFg : c.navInactive,
            size: 22,
          ),
        ),
      ),
    );
  }

  Widget _tintedAsset(
    String asset, {
    required Color color,
    required double size,
  }) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      errorBuilder: (_, __, ___) => Icon(
        Icons.image_not_supported_outlined,
        size: size,
        color: color,
      ),
    );
  }
}
