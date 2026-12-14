import '../cart/tarz_price_utils.dart';
import '../models/tarz_cart_item.dart';
import 'product_mapper.dart';

/// Backend səbət JSON → UI modelləri.
class CartServerTotals {
  const CartServerTotals({
    this.subtotal,
    this.discount,
    this.total,
    this.shipping,
  });

  final double? subtotal;
  final double? discount;
  final double? total;
  final double? shipping;
}

class CartFetchResult {
  const CartFetchResult({
    required this.items,
    this.totals,
  });

  final List<TarzCartItem> items;
  final CartServerTotals? totals;
}

abstract final class CartMapper {
  static CartFetchResult fromResponse(Map<String, dynamic> body) {
    final root = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;

    final itemsRaw = root['items'] ?? root['cartItems'] ?? root['products'];
    final items = <TarzCartItem>[];

    if (itemsRaw is List) {
      for (final entry in itemsRaw) {
        if (entry is Map<String, dynamic>) {
          final item = lineFromJson(entry);
          if (item != null) items.add(item);
        }
      }
    }

    return CartFetchResult(
      items: items,
      totals: _parseTotals(root),
    );
  }

  static CartServerTotals? _parseTotals(Map<String, dynamic> root) {
    final subtotal = _num(root['subtotal'] ?? root['subTotal']);
    final discount = _num(
      root['discount'] ?? root['discountAmount'] ?? root['totalDiscount'],
    );
    final total = _num(root['total'] ?? root['grandTotal']);
    final shipping = _num(root['shipping'] ?? root['shippingCost']);

    if (subtotal == null &&
        discount == null &&
        total == null &&
        shipping == null) {
      return null;
    }

    return CartServerTotals(
      subtotal: subtotal,
      discount: discount,
      total: total,
      shipping: shipping,
    );
  }

  static double? _num(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static int? _int(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static TarzCartItem? lineFromJson(Map<String, dynamic> json) {
    final quantity =
        _int(json['quantity'] ?? json['qty'] ?? json['count']) ?? 1;
    if (quantity < 1) return null;

    Map<String, dynamic>? productMap;
    String? productId;

    final rawProduct = json['product'];
    if (rawProduct is Map<String, dynamic>) {
      productMap = rawProduct;
      productId =
          rawProduct['_id']?.toString() ?? rawProduct['id']?.toString();
    } else if (rawProduct is String && rawProduct.isNotEmpty) {
      productId = rawProduct;
    }

    final rawProductId = json['productId'];
    if (rawProductId is Map<String, dynamic>) {
      productMap ??= rawProductId;
      productId ??=
          rawProductId['_id']?.toString() ?? rawProductId['id']?.toString();
    } else if (rawProductId is String && rawProductId.isNotEmpty) {
      productId ??= rawProductId;
    }

    // Backend `product: null` / `productId: null` (silinmiş məhsul) qaytardıqda
    // cart sətirinin `_id`-sini productId kimi istifadə etmə.
    final hasProductRefKey =
        json.containsKey('product') || json.containsKey('productId');
    if (!hasProductRefKey) {
      productId ??= json['_id']?.toString() ?? json['id']?.toString();
    }
    if (productId == null || productId.isEmpty || productId == 'cart_1') {
      return null;
    }

    final size = json['size']?.toString();
    final color = json['color']?.toString();
    final itemId = lineId(productId: productId, size: size, color: color);

    if (productMap != null) {
      final preview = ProductMapper.fromJson(productMap);
      final price = TarzPriceUtils.parseManat(preview.priceLabel);
      final original = preview.originalPriceLabel != null
          ? TarzPriceUtils.parseManat(preview.originalPriceLabel!)
          : null;
      final vendorInfo = _vendorFromProduct(productMap);

      return TarzCartItem(
        id: itemId,
        productId: productId,
        title: preview.title,
        brand: preview.brand ?? 'Tessera',
        priceLabel: preview.priceLabel,
        imageAsset: preview.imageAsset ?? '',
        imageUrl: preview.imageUrl,
        originalPriceLabel: preview.originalPriceLabel,
        badgeLabel: preview.badgeLabel,
        quantity: quantity,
        priceManat: price,
        originalPriceManat: original,
        size: size,
        color: color,
        vendor: vendorInfo.$1,
        vendorAddress: vendorInfo.$2,
        vendorStoreAddresses: vendorInfo.$3,
        vendorDeliveryAvailable: vendorInfo.$4,
      );
    }

    final rawTitle =
        json['name']?.toString().trim() ?? json['title']?.toString().trim();
    final price = _num(json['price']) ?? 0;
    if ((rawTitle == null || rawTitle.isEmpty) && price <= 0) {
      return null;
    }
    final original = _num(json['originalPrice']);

    return TarzCartItem(
      id: itemId,
      productId: productId,
      title: (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : 'Məhsul',
      brand: json['brand']?.toString() ?? 'Tessera',
      priceLabel: TarzPriceUtils.formatManatSpaced(price),
      imageAsset: '',
      originalPriceLabel:
          original != null ? TarzPriceUtils.formatManatSpaced(original) : null,
      quantity: quantity,
      priceManat: price,
      originalPriceManat: original,
      size: size,
      color: color,
    );
  }

  static String lineId({
    required String productId,
    String? size,
    String? color,
  }) {
    if (color != null && color.isNotEmpty) {
      return '${productId}_${size ?? 'std'}_$color';
    }
    if (size != null && size.isNotEmpty) {
      return '${productId}_$size';
    }
    return productId;
  }

  static Map<String, dynamic> itemToJson(TarzCartItem item) => {
        'id': item.id,
        'productId': item.productId,
        'title': item.title,
        'brand': item.brand,
        'priceLabel': item.priceLabel,
        'priceManat': item.priceManat,
        'quantity': item.quantity,
        if (item.imageUrl != null) 'imageUrl': item.imageUrl,
        if (item.imageAsset.isNotEmpty) 'imageAsset': item.imageAsset,
        if (item.originalPriceLabel != null)
          'originalPriceLabel': item.originalPriceLabel,
        if (item.originalPriceManat != null)
          'originalPriceManat': item.originalPriceManat,
        if (item.badgeLabel != null) 'badgeLabel': item.badgeLabel,
        if (item.size != null) 'size': item.size,
        if (item.color != null) 'color': item.color,
        if (item.vendor != null) 'vendor': item.vendor,
        if (item.vendorAddress != null) 'vendorAddress': item.vendorAddress,
        if (item.vendorStoreAddresses.isNotEmpty)
          'vendorStoreAddresses': item.vendorStoreAddresses,
        if (item.vendorDeliveryAvailable != null)
          'vendorDeliveryAvailable': item.vendorDeliveryAvailable,
      };

  static TarzCartItem itemFromJson(Map<String, dynamic> json) {
    return TarzCartItem(
      id: json['id']?.toString() ?? json['productId']?.toString() ?? '',
      productId: json['productId']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      brand: json['brand']?.toString() ?? 'Tessera',
      priceLabel: json['priceLabel']?.toString() ?? '0 ₼',
      imageAsset: json['imageAsset']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      originalPriceLabel: json['originalPriceLabel']?.toString(),
      badgeLabel: json['badgeLabel']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      priceManat: (json['priceManat'] as num?)?.toDouble() ?? 0,
      originalPriceManat: (json['originalPriceManat'] as num?)?.toDouble(),
      size: json['size']?.toString(),
      color: json['color']?.toString(),
      vendor: json['vendor']?.toString(),
      vendorAddress: json['vendorAddress']?.toString(),
      vendorStoreAddresses: _stringList(json['vendorStoreAddresses']),
      vendorDeliveryAvailable: json['vendorDeliveryAvailable'] is bool
          ? json['vendorDeliveryAvailable'] as bool
          : null,
    );
  }

  static (String?, String?, List<String>, bool?) _vendorFromProduct(
    Map<String, dynamic> productMap,
  ) {
    final raw = productMap['vendorId'];
    if (raw is! Map) {
      return (null, null, const [], null);
    }
    final vendor = Map<String, dynamic>.from(raw);
    final name = vendor['name']?.toString().trim();
    final address = vendor['address']?.toString().trim();
    final delivery = vendor['deliveryAvailable'];
    return (
      name != null && name.isNotEmpty ? name : null,
      address != null && address.isNotEmpty ? address : null,
      _stringList(vendor['storeAddresses']),
      delivery is bool ? delivery : null,
    );
  }

  static List<String> _stringList(dynamic raw) {
    if (raw is! List) return const [];
    final out = <String>[];
    for (final item in raw) {
      final text = item?.toString().trim();
      if (text != null && text.isNotEmpty) out.add(text);
    }
    return out;
  }
}
