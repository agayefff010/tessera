import 'package:flutter/material.dart';

import '../../../routes/app_routes.dart';
import '../../cart/tarz_price_utils.dart';
import '../../data/product_repository.dart';
import '../../models/tarz_order.dart';
import '../../orders/tarz_orders_controller.dart';
import '../../theme/tarz_colors.dart';
import '../../theme/tarz_spacing.dart';
import '../../utils/tarz_image_cache.dart';

/// Tracking status stages for the progress bar.
enum OrderTrackingStatus {
  preparing,
  ready,
  delivered;

  String get labelAz {
    switch (this) {
      case OrderTrackingStatus.preparing:
        return 'Hazırlanır';
      case OrderTrackingStatus.ready:
        return 'Hazırdır';
      case OrderTrackingStatus.delivered:
        return 'Çatdırılıb';
    }
  }

  IconData get icon {
    switch (this) {
      case OrderTrackingStatus.preparing:
        return Icons.inventory_2_outlined;
      case OrderTrackingStatus.ready:
        return Icons.check_circle_outline_rounded;
      case OrderTrackingStatus.delivered:
        return Icons.local_shipping_outlined;
    }
  }

  static OrderTrackingStatus? fromOrder(TarzOrderStatus status) {
    switch (status) {
      case TarzOrderStatus.preparing:
        return OrderTrackingStatus.preparing;
      case TarzOrderStatus.ready:
        return OrderTrackingStatus.ready;
      case TarzOrderStatus.delivered:
        return OrderTrackingStatus.delivered;
      case TarzOrderStatus.cancelled:
        return null;
    }
  }
}

// ---------------------------------------------------------------------------
// STATUS INFO — content per stage
// ---------------------------------------------------------------------------

class _StatusInfo {
  const _StatusInfo({required this.title, required this.description, required this.icon});
  final String title;
  final String description;
  final IconData icon;

  static _StatusInfo forStage(OrderTrackingStatus stage) {
    switch (stage) {
      case OrderTrackingStatus.preparing:
        return const _StatusInfo(
          title: 'Sifarişiniz hazırlanır',
          description: 'Məhsullarınız yığılır və paketlənir.',
          icon: Icons.inventory_2_outlined,
        );
      case OrderTrackingStatus.ready:
        return const _StatusInfo(
          title: 'Sifarişiniz hazırdır',
          description:
              'Məhsullarınız paketlənib, kuryerə təhvil verilməyə hazırdır.',
          icon: Icons.inventory_2_rounded,
        );
      case OrderTrackingStatus.delivered:
        return const _StatusInfo(
          title: 'Sifarişiniz çatdırılıb',
          description: 'Məhsullarınız ünvana çatdırılıb.',
          icon: Icons.local_shipping_outlined,
        );
    }
  }

  static const cancelled = _StatusInfo(
    title: 'Sifariş ləğv edilib',
    description: 'Bu sifariş ləğv olunub.',
    icon: Icons.cancel_outlined,
  );

  static const cancelledUnpaid = _StatusInfo(
    title: 'Sifariş ləğv edildi',
    description: 'Ödəniş tamamlanmadığı üçün sifariş ləğv edildi.',
    icon: Icons.cancel_outlined,
  );
}

// ---------------------------------------------------------------------------
// BOTTOM SHEET — public entry point
// ---------------------------------------------------------------------------

/// Shows the order tracking bottom sheet for the given [order].
///
/// Call this from the order status badge tap handler.
void showOrderTrackingSheet(BuildContext context, TarzOrder order) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => OrderTrackingBottomSheet(order: order),
  );
}

// ---------------------------------------------------------------------------
// WIDGET
// ---------------------------------------------------------------------------

/// Reusable order tracking bottom sheet content.
class OrderTrackingBottomSheet extends StatefulWidget {
  const OrderTrackingBottomSheet({super.key, required this.order});

  final TarzOrder order;

  @override
  State<OrderTrackingBottomSheet> createState() =>
      _OrderTrackingBottomSheetState();
}

class _OrderTrackingBottomSheetState extends State<OrderTrackingBottomSheet> {
  late TarzOrder _order;
  bool _loadingDetails = false;
  late final ProductRepository _productRepository;

  OrderTrackingStatus? get _trackingStage =>
      OrderTrackingStatus.fromOrder(_order.effectiveStatus);

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _productRepository = ProductRepository();
    _loadDetailsIfNeeded();
  }

  @override
  void dispose() {
    _productRepository.dispose();
    super.dispose();
  }

  Future<void> _loadDetailsIfNeeded() async {
    if (widget.order.fromBackend &&
        widget.order.id.isNotEmpty &&
        _order.items.isEmpty) {
      _loadingDetails = true;
      try {
        final fetched = await TarzOrdersController.instance.service
            .fetchOrderById(widget.order.id);
        if (!mounted) return;
        if (fetched != null) {
          setState(() => _order = fetched);
        }
      } catch (_) {
        // Detalları yükləmək alınmasa mövcud xülasə göstərilir.
      } finally {
        if (mounted) {
          setState(() => _loadingDetails = false);
        }
      }
    }
    await _enrichMissingThumbnails();
  }

  Future<void> _enrichMissingThumbnails() async {
    final missingIds = _order.items
        .where((item) =>
            item.productId.trim().isNotEmpty &&
            (item.imageUrl == null || item.imageUrl!.trim().isEmpty))
        .map((item) => item.productId.trim())
        .toSet();
    if (missingIds.isEmpty) return;

    for (final productId in missingIds) {
      if (!mounted) return;
      try {
        final detail = await _productRepository.fetchProductDetail(productId);
        if (!mounted) return;
        final imageUrl = detail.imageUrls
            .map((u) => u.trim())
            .firstWhere((u) => u.isNotEmpty, orElse: () => '');
        final resolvedUrl = imageUrl.isNotEmpty
            ? imageUrl
            : (detail.preview.imageUrl?.trim() ?? '');
        if (resolvedUrl.isEmpty) continue;

        var changed = false;
        final updatedItems = _order.items.map((item) {
          if (item.productId.trim() == productId &&
              (item.imageUrl == null || item.imageUrl!.trim().isEmpty)) {
            changed = true;
            return item.copyWith(imageUrl: resolvedUrl);
          }
          return item;
        }).toList(growable: false);

        if (changed && mounted) {
          setState(() => _order = _order.copyWith(items: updatedItems));
        }
      } catch (_) {
        // Şəkil tapılmasa fallback ikon qalır.
      }
    }
  }

  // ── helpers ──────────────────────────────────────────────────────────────
  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    return '$d.$m.$y';
  }

  @override
  Widget build(BuildContext context) {
    final stage = _trackingStage;
    final info = stage == null
        ? (_order.isUnpaid ? _StatusInfo.cancelledUnpaid : _StatusInfo.cancelled)
        : _StatusInfo.forStage(stage);
    final bottomPad = MediaQuery.of(context).viewPadding.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: context.tarzColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── drag handle ──────────────────────────────────────────────────
          const _DragHandle(),

          // ── scrollable content ───────────────────────────────────────────
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottomPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // header
                  _Header(order: _order, formatDate: _formatDate),

                  const SizedBox(height: 28),

                  if (stage != null) ...[
                    _ProgressBar(activeStage: stage),
                    const SizedBox(height: 28),
                  ],

                  // status info card
                  _StatusInfoCard(info: info),

                  const SizedBox(height: 24),

                  // product info
                  _ProductInfoSection(
                    order: _order,
                    loadingDetails: _loadingDetails,
                  ),

                  const SizedBox(height: 20),

                  // delivery info
                  _DeliveryInfoSection(order: _order),

                  const SizedBox(height: 28),

                  // bottom button
                  _CloseButton(onPressed: () => Navigator.of(context).pop()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-WIDGETS
// ---------------------------------------------------------------------------

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: context.tarzColors.border,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

// ── header ─────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.order, required this.formatDate});

  final TarzOrder order;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sifarişin vəziyyəti',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.close_rounded,
                      size: 22,
                      color: c.inkMuted.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              '#${order.displayId}',
              formatDate(order.createdAt),
            ].join(' · '),
            style: TextStyle(
              fontSize: 13,
              color: c.inkMuted.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

// ── progress bar ───────────────────────────────────────────────────────────

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.activeStage});

  final OrderTrackingStatus activeStage;

  static const _stages = OrderTrackingStatus.values;

  @override
  Widget build(BuildContext context) {
    final activeIdx = activeStage.index;
    final allDone = activeStage == OrderTrackingStatus.delivered;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: [
            for (int i = 0; i < _stages.length; i++) ...[
              _StepCircle(
                stage: _stages[i],
                isCompleted: i < activeIdx || allDone,
                isActive: i == activeIdx && !allDone,
              ),
              if (i < _stages.length - 1)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 2.5,
                    color: i < activeIdx || allDone
                        ? context.tarzColors.ink
                        : context.tarzColors.border,
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({
    required this.stage,
    required this.isCompleted,
    required this.isActive,
  });

  final OrderTrackingStatus stage;
  final bool isCompleted;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    final filled = isCompleted || isActive;
    const size = 44.0;
    const iconSize = 20.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? c.primaryButtonBg : c.fieldBg,
          ),
          child: Center(
            child: isCompleted
                ? Icon(Icons.check_rounded, size: iconSize, color: c.primaryButtonFg)
                : Icon(
                    stage.icon,
                    size: iconSize,
                    color: filled ? c.primaryButtonFg : c.navInactive,
                  ),
          ),
        ),
        const SizedBox(height: TarzSpacing.xs),
        Text(
          stage.labelAz,
          style: TextStyle(
            fontSize: 11,
            fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
            color: filled ? c.ink : c.navInactive,
          ),
        ),
      ],
    );
  }
}

// ── status info card ───────────────────────────────────────────────────────

class _StatusInfoCard extends StatelessWidget {
  const _StatusInfoCard({required this.info});

  final _StatusInfo info;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TarzSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(info.icon, size: 22, color: c.ink),
            ),
            const SizedBox(width: TarzSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    info.description,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: c.inkMuted.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── product info section ───────────────────────────────────────────────────

class _ProductInfoSection extends StatelessWidget {
  const _ProductInfoSection({
    required this.order,
    this.loadingDetails = false,
  });

  final TarzOrder order;
  final bool loadingDetails;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    final items = order.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Məhsullar',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            if (loadingDetails) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.inkMuted,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: c.divider),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: items.isNotEmpty
                ? Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: c.divider),
                        _OrderItemRow(item: items[i]),
                      ],
                    ],
                  )
                : _OrderSummaryRow(order: order),
          ),
        ),
      ],
    );
  }
}

class _OrderItemRow extends StatelessWidget {
  const _OrderItemRow({required this.item});

  final TarzOrderItem item;

  String _subtitle() {
    final qty = item.quantity > 0 ? item.quantity : 1;
    final parts = <String>['Say: $qty'];
    final size = item.size?.trim();
    if (size != null && size.isNotEmpty) parts.add(size);
    final color = item.color?.trim();
    if (color != null && color.isNotEmpty) parts.add(color);
    return parts.join(' · ');
  }

  double _lineTotal() =>
      item.quantity > 0 ? item.priceManat * item.quantity : item.priceManat;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    final hasProductId = item.productId.trim().isNotEmpty;
    final imageUrl = item.imageUrl?.trim();
    final cachePx = TarzImageCache.px(context, 52);

    Widget fallbackIcon() => ColoredBox(
          color: c.fieldBg,
          child: Center(
            child: Icon(
              Icons.checkroom_rounded,
              size: 24,
              color: c.navInactive,
            ),
          ),
        );

    final row = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 52,
              height: 52,
              child: (imageUrl != null && imageUrl.isNotEmpty)
                  ? Image.network(
                      imageUrl,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      cacheWidth: cachePx,
                      cacheHeight: cachePx,
                      errorBuilder: (_, __, ___) => fallbackIcon(),
                    )
                  : fallbackIcon(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title.trim().isNotEmpty ? item.title : 'Məhsul',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _subtitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: c.inkMuted.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            TarzPriceUtils.formatManatSpaced(_lineTotal()),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
          if (hasProductId) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: c.inkMuted.withValues(alpha: 0.65),
            ),
          ],
        ],
      ),
    );

    if (!hasProductId) return row;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed(
          AppRoutes.productDetails,
          arguments: ProductDetailsArgs(product: item.toProductPreview()),
        ),
        child: row,
      ),
    );
  }
}

class _OrderSummaryRow extends StatelessWidget {
  const _OrderSummaryRow({required this.order});

  final TarzOrder order;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: c.fieldBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Icon(
                Icons.checkroom_rounded,
                size: 24,
                color: c.navInactive,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.itemCount > 1
                      ? '${order.itemCount} məhsul'
                      : '1 məhsul',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Say: ${order.itemCount}',
                  style: TextStyle(
                    fontSize: 12,
                    color: c.inkMuted.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          Text(
            TarzPriceUtils.formatManatSpaced(order.totalManat),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
        ],
      ),
    );
  }
}

// ── delivery info section ──────────────────────────────────────────────────

class _DeliveryInfoSection extends StatelessWidget {
  const _DeliveryInfoSection({required this.order});

  final TarzOrder order;

  @override
  Widget build(BuildContext context) {
    final hasAddress =
        order.address != null && order.address!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InfoRow(
          label: 'Çatdırılma ünvanı',
          value: hasAddress ? order.address! : null,
        ),
        const SizedBox(height: 10),
        _InfoRow(
          label: 'Çatdırılma növü',
          value: order.deliveryMethod.labelAz,
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return Row(
      children: [
        Icon(
          Icons.circle,
          size: 6,
          color: c.inkMuted.withValues(alpha: 0.45),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label:  ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: c.inkMuted.withValues(alpha: 0.85),
                  ),
                ),
                TextSpan(
                  text: value ?? '—',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: c.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── close button ───────────────────────────────────────────────────────────

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primaryButtonBg,
          foregroundColor: c.primaryButtonFg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
        child: const Text('Başa düşdüm'),
      ),
    );
  }
}
