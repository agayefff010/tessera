import 'package:flutter/foundation.dart';

import '../../services/api_exception.dart';
import '../../services/auth_storage.dart';
import '../../services/cart_service.dart';
import '../../services/cart_storage.dart';
import '../data/cart_mapper.dart';
import '../models/tarz_cart_item.dart';
import '../models/tarz_product_preview.dart';
import 'tarz_price_utils.dart';

/// Səbət — lokal saxlama + API sinxronizasiya (login olduqda).
class TarzCartController extends ChangeNotifier {
  TarzCartController._();

  static final TarzCartController instance = TarzCartController._();

  static const double giftWrapFeeManat = 10;

  final CartStorage _storage = CartStorage.instance;
  final CartService _service = CartService();

  final List<TarzCartItem> _items = [];
  final Map<String, ValueNotifier<TarzCartItem>> _lineNotifiers = {};
  final ValueNotifier<int> listRevision = ValueNotifier<int>(0);
  final Map<String, int> _pendingQuantities = {};
  final Map<String, Future<void>> _productSyncFutures = {};
  final Map<String, Future<void>> _productOpTail = {};
  int _mutationRevision = 0;

  CartServerTotals? _serverTotals;

  bool _initialized = false;
  bool _loading = false;

  List<TarzCartItem> get items => List.unmodifiable(_items);

  int get totalQuantity => _items.fold(0, (sum, item) => sum + item.quantity);

  bool get isEmpty => _items.isEmpty;

  bool get isLoading => _loading;

  String get itemCountLabel {
    final n = totalQuantity;
    if (n == 0) return '0 məhsul';
    if (n == 1) return '1 məhsul';
    return '$n məhsul';
  }

  /// Per-line item — quantity edits rebuild only this line.
  ValueListenable<TarzCartItem> lineListenable(String id) {
    final existing = _lineNotifiers[id];
    if (existing != null) return existing;

    final item = _items.firstWhere((e) => e.id == id);
    final notifier = ValueNotifier<TarzCartItem>(item);
    _lineNotifiers[id] = notifier;
    return notifier;
  }

  void _bumpList() {
    listRevision.value++;
  }

  void _syncLine(TarzCartItem item) {
    final existing = _lineNotifiers[item.id];
    if (existing != null) {
      existing.value = item;
    } else {
      _lineNotifiers[item.id] = ValueNotifier<TarzCartItem>(item);
    }
  }

  void _dropLine(String id) {
    _lineNotifiers.remove(id)?.dispose();
  }

  void _resyncAllLines() {
    final ids = _items.map((e) => e.id).toSet();
    for (final id in _lineNotifiers.keys.toList()) {
      if (!ids.contains(id)) _dropLine(id);
    }
    for (final item in _items) {
      _syncLine(item);
    }
  }

  Future<void> ensureLoaded() async {
    if (_initialized) return;
    await reload();
  }

  Future<void> reload() async {
    _loading = true;
    _bumpList();
    notifyListeners();

    try {
      final local = await _storage.load();
      _items
        ..clear()
        ..addAll(local);
      _serverTotals = null;

      final remote = await _service.fetchCart();
      if (remote != null) {
        _items
          ..clear()
          ..addAll(remote.items);
        _serverTotals = remote.totals;
        await _storage.save(_items);
      }

      _initialized = true;
      _resyncAllLines();
      _bumpList();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> addFromProduct(
    TarzProductPreview product, {
    required String size,
    String? color,
    String? vendor,
  }) async {
    await ensureLoaded();

    final productId = product.id;
    final lineId = CartMapper.lineId(
      productId: productId,
      size: size,
      color: color,
    );

    final price = TarzPriceUtils.parseManat(product.priceLabel);
    final original = product.originalPriceLabel != null
        ? TarzPriceUtils.parseManat(product.originalPriceLabel!)
        : null;

    var index = _items.indexWhere((e) => e.id == lineId);
    if (index < 0) {
      index = _items.indexWhere(
        (e) => e.id == productId && e.size == null && e.color == null,
      );
    }
    if (index >= 0) {
      final existing = _items[index];
      await updateQuantity(existing.id, existing.quantity + 1);
      return;
    }

    final created = TarzCartItem(
      id: lineId,
      productId: productId,
      title: product.title,
      brand: product.brand ?? 'Tessera',
      priceLabel: product.priceLabel,
      imageAsset: product.imageAsset ?? '',
      imageUrl: product.imageUrl,
      originalPriceLabel: product.originalPriceLabel,
      badgeLabel: product.badgeLabel,
      quantity: 1,
      priceManat: price,
      originalPriceManat: original,
      size: size,
      color: color,
      vendor: vendor,
    );
    _mutationRevision++;
    final addRev = _mutationRevision;
    _items.add(created);
    _serverTotals = null;
    _syncLine(created);
    _bumpList();
    notifyListeners();

    await _persistLocal();
    await _syncAdd(productId, addRev);
  }

  Future<void> updateQuantity(String id, int quantity) async {
    if (quantity < 1) return;
    final index = _items.indexWhere((e) => e.id == id);
    if (index < 0) return;

    final existing = _items[index];
    if (existing.quantity == quantity) return;

    final updated = existing.copyWith(quantity: quantity);
    _items[index] = updated;
    _serverTotals = null;
    _mutationRevision++;
    _syncLine(updated);
    notifyListeners();

    await _persistLocal();
    if (!await AuthStorage.instance.isLoggedIn()) return;

    await _syncQuantityForProduct(existing.productId, quantity);
  }

  Future<void> incrementQuantity(String id) async {
    final index = _items.indexWhere((e) => e.id == id);
    if (index < 0) return;
    await updateQuantity(id, _items[index].quantity + 1);
  }

  Future<void> decrementQuantity(String id) async {
    final index = _items.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final qty = _items[index].quantity;
    if (qty <= 1) {
      await removeItem(id);
      return;
    }
    await updateQuantity(id, qty - 1);
  }

  Future<void> removeItem(String id) async {
    final index = _items.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final productId = _items[index].productId;

    _pendingQuantities.remove(productId);
    _mutationRevision++;
    final rev = _mutationRevision;
    _items.removeAt(index);
    _serverTotals = null;
    _dropLine(id);
    _bumpList();
    notifyListeners();

    await _persistLocal();
    if (!await AuthStorage.instance.isLoggedIn()) return;

    await _enqueueProductOp(productId, () async {
      try {
        await _service.removeProduct(productId);
      } on ApiException catch (e) {
        if (e.statusCode != 404) {
          try {
            await _refreshFromApi();
          } catch (_) {}
          rethrow;
        }
      } catch (_) {
        try {
          await _refreshFromApi();
        } catch (_) {}
        rethrow;
      }
      if (!_pendingQuantities.containsKey(productId)) {
        await _refreshFromApiIfCurrent(rev);
      }
    });
  }

  Future<void> clear() async {
    _pendingQuantities.clear();
    _mutationRevision++;
    _items.clear();
    _serverTotals = null;
    for (final id in _lineNotifiers.keys.toList()) {
      _dropLine(id);
    }
    _bumpList();
    notifyListeners();

    await _storage.clear();
    try {
      if (await AuthStorage.instance.isLoggedIn()) {
        await _service.clearCart();
      }
    } catch (_) {}
  }

  TarzCartSummary buildSummary({bool includeGiftWrap = true}) {
    if (_items.isEmpty) {
      return const TarzCartSummary(
        itemCountLabel: '0 məhsul',
        subtotalLabel: '0₼',
        discountLabel: '0₼',
        giftWrapLabel: '+0₼',
        totalLabel: '0₼',
        strikethroughTotalLabel: '0₼',
        discountManat: 0,
        giftWrapManat: 0,
        totalManat: 0,
        subtotalManat: 0,
        itemsSubtotalManat: 0,
        shippingManat: 0,
      );
    }

    final server = _serverTotals;
    if (server?.total != null) {
      final gift = includeGiftWrap ? giftWrapFeeManat : 0.0;
      final shipping = server!.shipping ?? 0.0;
      final discount =
          (server.discount ?? _calcDiscount()).clamp(0.0, double.infinity);

      final double originalSubtotal;
      if (server.subtotal != null) {
        if (discount > 0 && server.subtotal! >= (server.total! - shipping)) {
          originalSubtotal = server.subtotal!;
        } else if (discount > 0 &&
            (server.subtotal! + discount - (server.total! - shipping)).abs() < 0.01) {
          originalSubtotal = server.subtotal! + discount;
        } else {
          originalSubtotal = server.subtotal!;
        }
      } else {
        originalSubtotal = _calcOriginalSubtotal();
      }

      final total = server.total! + gift;

      return TarzCartSummary(
        itemCountLabel: itemCountLabel,
        subtotalLabel: TarzPriceUtils.formatManat(originalSubtotal),
        discountLabel: discount > 0
            ? '-${TarzPriceUtils.formatManat(discount).replaceAll('₼', '')}₼'
            : '0₼',
        giftWrapLabel:
            '+${TarzPriceUtils.formatManat(gift).replaceAll('₼', '')}₼',
        totalLabel: TarzPriceUtils.formatManat(total),
        strikethroughTotalLabel: TarzPriceUtils.formatManat(originalSubtotal),
        discountManat: discount,
        giftWrapManat: gift,
        totalManat: total,
        subtotalManat: originalSubtotal,
        itemsSubtotalManat: (originalSubtotal - discount).clamp(0.0, double.infinity),
        shippingManat: shipping,
      );
    }

    return _buildLocalSummary(includeGiftWrap: includeGiftWrap);
  }

  TarzCartSummary _buildLocalSummary({required bool includeGiftWrap}) {
    final subtotalOriginal = _calcOriginalSubtotal();
    final itemsCurrent = _calcItemsSubtotal();
    const shipping = 0.0;
    final discountAmount =
        (subtotalOriginal - itemsCurrent).clamp(0.0, double.infinity);
    final gift = includeGiftWrap ? giftWrapFeeManat : 0.0;
    final total = itemsCurrent + gift + shipping;

    return TarzCartSummary(
      itemCountLabel: itemCountLabel,
      subtotalLabel: TarzPriceUtils.formatManat(subtotalOriginal),
      discountLabel: discountAmount > 0
          ? '-${TarzPriceUtils.formatManat(discountAmount).replaceAll('₼', '')}₼'
          : '0₼',
      giftWrapLabel:
          '+${TarzPriceUtils.formatManat(gift).replaceAll('₼', '')}₼',
      totalLabel: TarzPriceUtils.formatManat(total),
      strikethroughTotalLabel: TarzPriceUtils.formatManat(subtotalOriginal),
      discountManat: discountAmount,
      giftWrapManat: gift,
      totalManat: total,
      subtotalManat: subtotalOriginal,
      itemsSubtotalManat: itemsCurrent,
      shippingManat: shipping,
    );
  }

  double _calcOriginalSubtotal() {
    return _items.fold(
      0.0,
      (sum, i) => sum + (i.originalPriceManat ?? i.priceManat) * i.quantity,
    );
  }

  double _calcItemsSubtotal() {
    return _items.fold(0.0, (sum, i) => sum + i.priceManat * i.quantity);
  }

  double _calcDiscount() {
    final original = _calcOriginalSubtotal();
    final current = _calcItemsSubtotal();
    return (original - current).clamp(0.0, double.infinity);
  }

  Future<void> _persistLocal() => _storage.save(_items);

  Future<void> _syncAdd(String productId, int rev) async {
    try {
      if (await AuthStorage.instance.isLoggedIn()) {
        await _enqueueProductOp(productId, () async {
          await _service.addProduct(productId: productId);
          if (!_pendingQuantities.containsKey(productId)) {
            await _refreshFromApiIfCurrent(rev);
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _syncQuantityForProduct(String productId, int quantity) {
    _pendingQuantities[productId] = quantity;
    final existing = _productSyncFutures[productId];
    if (existing != null) return existing;

    final future = _enqueueProductOp(
      productId,
      () => _drainPendingQuantity(productId),
    );
    _productSyncFutures[productId] = future;
    future.whenComplete(() {
      if (identical(_productSyncFutures[productId], future)) {
        _productSyncFutures.remove(productId);
      }
    });
    return future;
  }

  Future<void> _drainPendingQuantity(String productId) async {
    try {
      while (_pendingQuantities.containsKey(productId)) {
        final targetQty = _pendingQuantities.remove(productId)!;
        final syncRev = _mutationRevision;
        await _service.updateQuantity(
          productId: productId,
          quantity: targetQty,
        );
        if (_pendingQuantities.containsKey(productId)) {
          continue;
        }
        await _refreshFromApiIfCurrent(syncRev);
      }
    } catch (_) {
      _pendingQuantities.remove(productId);
      try {
        await _refreshFromApi();
      } catch (_) {}
      rethrow;
    }
  }

  Future<void> _enqueueProductOp(
    String productId,
    Future<void> Function() op,
  ) {
    final prev = _productOpTail[productId];
    final next = (prev ?? Future<void>.value())
        .catchError((_) {})
        .then((_) => op());
    _productOpTail[productId] = next;
    next.whenComplete(() {
      if (identical(_productOpTail[productId], next)) {
        _productOpTail.remove(productId);
      }
    });
    return next;
  }

  Future<void> _refreshFromApiIfCurrent(int rev) async {
    final remote = await _service.fetchCart();
    if (remote == null || rev != _mutationRevision) return;
    await _applyRemote(remote);
  }

  Future<void> _refreshFromApi() async {
    final remote = await _service.fetchCart();
    if (remote == null) return;
    await _applyRemote(remote);
  }

  Future<void> _applyRemote(CartFetchResult remote) async {
    _items
      ..clear()
      ..addAll(remote.items);
    _serverTotals = remote.totals;
    await _storage.save(_items);
    _resyncAllLines();
    _bumpList();
    notifyListeners();
  }

  @visibleForTesting
  void resetForTest() {
    _pendingQuantities.clear();
    _productSyncFutures.clear();
    _productOpTail.clear();
    _mutationRevision = 0;
    _items.clear();
    _serverTotals = null;
    for (final id in _lineNotifiers.keys.toList()) {
      _dropLine(id);
    }
    listRevision.value = 0;
    _initialized = false;
    _loading = false;
  }
}
