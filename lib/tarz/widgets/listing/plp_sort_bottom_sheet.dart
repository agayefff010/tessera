import 'package:flutter/material.dart';

import '../../theme/tarz_colors.dart';

/// Sıralama seçimləri.
abstract final class PlpSortOption {
  static const options = [
    'Ən yenilər',
    'Populyar',
    'Qiymət: Artan',
    'Qiymət: Azalan',
    'Ən çox satılan',
    'Endirimli',
  ];
}

/// PLP sıralama bottom sheet.
Future<int?> showPlpSortBottomSheet(
  BuildContext context, {
  required int selectedIndex,
}) {
  final c = context.tarzColors;
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: c.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      final sc = context.tarzColors;
      final maxH = MediaQuery.sizeOf(context).height * 0.55;

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: sc.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Sırala',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: sc.ink,
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxH),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: PlpSortOption.options.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: sc.divider),
                  itemBuilder: (context, i) {
                    final selected = i == selectedIndex;
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(i),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  PlpSortOption.options[i],
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: selected
                                        ? sc.ink
                                        : sc.inkMuted,
                                  ),
                                ),
                              ),
                              if (selected)
                                Icon(
                                  Icons.check_rounded,
                                  color: sc.ink,
                                  size: 22,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
