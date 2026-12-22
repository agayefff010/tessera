import '../cart/tarz_price_utils.dart';
import 'tarz_product_preview.dart';

/// Sifariş çatdırılma üsulu.
enum TarzDeliveryMethod {
  pickup,
  delivery,
}

/// Sifariş statusu.
enum TarzOrderStatus {
  preparing,
  ready,
  delivered,
  cancelled,
}

/// Ödəniş statusu — backend paymentStatus.
enum TarzPaymentStatus {
  pending,
  success,
  failed,
}

extension TarzPaymentStatusX on TarzPaymentStatus {
  String get labelAz {
    switch (this) {
      case TarzPaymentStatus.pending:
        return 'Gözləyir';
      case TarzPaymentStatus.success:
        return 'Ödənilib';
      case TarzPaymentStatus.failed:
        return 'Uğursuz';
    }
  }

  static TarzPaymentStatus fromApi(String? raw) {
    final v = raw?.toUpperCase().trim() ?? '';
    if (v == 'SUCCESS' || v == 'PAID' || v == 'COMPLETED') {
      return TarzPaymentStatus.success;
    }
    if (v == 'FAILED' ||
        v == 'FAIL' ||
        v == 'CANCELLED' ||
        v == 'CANCELED' ||
        v == 'ERROR') {
      return TarzPaymentStatus.failed;
    }
    return TarzPaymentStatus.pending;
  }
}

extension TarzOrderStatusX on TarzOrderStatus {
  String get labelAz {
    switch (this) {
      case TarzOrderStatus.preparing:
        return 'Hazırlanır';
      case TarzOrderStatus.ready:
        return 'Hazırdır';
      case TarzOrderStatus.delivered:
        return 'Çatdırılıb';
      case TarzOrderStatus.cancelled:
        return 'Ləğv edildi';
    }
  }

  static TarzOrderStatus fromApi(String? raw) {
    final v = raw?.toLowerCase().trim() ?? '';
    if (v.contains('cancel') || v.contains('legv')) {
      return TarzOrderStatus.cancelled;
    }
    if (v.contains('deliver') ||
        v.contains('catdir') ||
        v.contains('complete')) {
      return TarzOrderStatus.delivered;
    }
    if (v.contains('process') ||
        v.contains('pending') ||
        v.contains('prepar') ||
        v.contains('hazırlan') ||
        v.contains('hazirlan')) {
      return TarzOrderStatus.preparing;
    }
    if (v.contains('ready') ||
        v.contains('hazırdır') ||
        v.contains('hazirdir')) {
      return TarzOrderStatus.ready;
    }
    return TarzOrderStatus.preparing;
  }
}

extension TarzDeliveryMethodX on TarzDeliveryMethod {
  String get labelAz {
    switch (this) {
      case TarzDeliveryMethod.pickup:
        return 'Yerdən götürmə';
      case TarzDeliveryMethod.delivery:
        return 'Çatdırılma';
    }
  }
}

/// Sifariş daxilindəki məhsul sətri.
class TarzOrderItem {
  const TarzOrderItem({
    required this.productId,
    required this.title,
    required this.quantity,
    required this.priceManat,
    this.imageUrl,
    this.size,
    this.color,
    this.slug,
    this.brand,
  });

  final String productId;
  final String title;
  final int quantity;
  final double priceManat;
  final String? imageUrl;
  final String? size;
  final String? color;
  final String? slug;
  final String? brand;

  TarzOrderItem copyWith({
    String? productId,
    String? title,
    int? quantity,
    double? priceManat,
    String? imageUrl,
    String? size,
    String? color,
    String? slug,
    String? brand,
  }) {
    return TarzOrderItem(
      productId: productId ?? this.productId,
      title: title ?? this.title,
      quantity: quantity ?? this.quantity,
      priceManat: priceManat ?? this.priceManat,
      imageUrl: imageUrl ?? this.imageUrl,
      size: size ?? this.size,
      color: color ?? this.color,
      slug: slug ?? this.slug,
      brand: brand ?? this.brand,
    );
  }

  TarzProductPreview toProductPreview() {
    return TarzProductPreview(
      id: productId,
      title: title,
      priceLabel: TarzPriceUtils.formatManatSpaced(priceManat),
      imageUrl: imageUrl,
      brand: brand,
      slug: slug,
    );
  }

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'title': title,
        'quantity': quantity,
        'priceManat': priceManat,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (size != null) 'size': size,
        if (color != null) 'color': color,
        if (slug != null) 'slug': slug,
        if (brand != null) 'brand': brand,
      };

  factory TarzOrderItem.fromJson(Map<String, dynamic> json) {
    return TarzOrderItem(
      productId: json['productId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      priceManat: (json['priceManat'] as num?)?.toDouble() ?? 0,
      imageUrl: json['imageUrl']?.toString(),
      size: json['size']?.toString(),
      color: json['color']?.toString(),
      slug: json['slug']?.toString(),
      brand: json['brand']?.toString(),
    );
  }
}

/// Sifariş — backend və ya lokal.
class TarzOrder {
  const TarzOrder({
    required this.id,
    required this.status,
    required this.deliveryMethod,
    required this.totalManat,
    required this.itemCount,
    required this.createdAt,
    this.userId,
    this.paymentStatus,
    this.address,
    this.city,
    this.postalCode,
    this.phone,
    this.fromBackend = false,
    this.items = const [],
  });

  final String id;
  final TarzOrderStatus status;
  final TarzDeliveryMethod deliveryMethod;
  final double totalManat;
  final int itemCount;
  final DateTime createdAt;
  final String? userId;
  final String? paymentStatus;
  final String? address;
  final String? city;
  final String? postalCode;
  final String? phone;
  final bool fromBackend;
  final List<TarzOrderItem> items;

  String get displayId {
    if (id.length <= 12) return id.toUpperCase();
    return id.substring(0, 8).toUpperCase();
  }

  /// paymentStatus-u TarzPaymentStatus enum-a çevirir.
  TarzPaymentStatus get paymentStatusEnum =>
      TarzPaymentStatusX.fromApi(paymentStatus);

  /// Backend ödəniş statusu mövcud olub, uğurlu olmayan sifariş.
  bool get isUnpaid =>
      paymentStatus != null &&
      paymentStatus!.trim().isNotEmpty &&
      paymentStatusEnum != TarzPaymentStatus.success;

  /// UI-də göstərilməli effektiv status.
  TarzOrderStatus get effectiveStatus {
    if (status == TarzOrderStatus.cancelled ||
        (isUnpaid && paymentStatusEnum == TarzPaymentStatus.failed) ||
        (isUnpaid && status == TarzOrderStatus.preparing)) {
      return TarzOrderStatus.cancelled;
    }
    return status;
  }

  TarzOrder copyWith({
    String? id,
    TarzOrderStatus? status,
    TarzDeliveryMethod? deliveryMethod,
    double? totalManat,
    int? itemCount,
    DateTime? createdAt,
    String? userId,
    String? paymentStatus,
    String? address,
    String? city,
    String? postalCode,
    String? phone,
    bool? fromBackend,
    List<TarzOrderItem>? items,
  }) {
    return TarzOrder(
      id: id ?? this.id,
      status: status ?? this.status,
      deliveryMethod: deliveryMethod ?? this.deliveryMethod,
      totalManat: totalManat ?? this.totalManat,
      itemCount: itemCount ?? this.itemCount,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      address: address ?? this.address,
      city: city ?? this.city,
      postalCode: postalCode ?? this.postalCode,
      phone: phone ?? this.phone,
      fromBackend: fromBackend ?? this.fromBackend,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'status': status.name,
        'deliveryMethod': deliveryMethod.name,
        'totalManat': totalManat,
        'itemCount': itemCount,
        'createdAt': createdAt.toIso8601String(),
        'userId': userId,
        'paymentStatus': paymentStatus,
        'address': address,
        'city': city,
        'postalCode': postalCode,
        'phone': phone,
        'fromBackend': fromBackend,
        if (items.isNotEmpty) 'items': items.map((e) => e.toJson()).toList(),
      };

  factory TarzOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <TarzOrderItem>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          items.add(TarzOrderItem.fromJson(Map<String, dynamic>.from(entry)));
        }
      }
    }

    return TarzOrder(
      id: json['id']?.toString() ?? '',
      status: TarzOrderStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => TarzOrderStatus.preparing,
      ),
      deliveryMethod: TarzDeliveryMethod.values.firstWhere(
        (m) => m.name == json['deliveryMethod'],
        orElse: () => TarzDeliveryMethod.pickup,
      ),
      totalManat: (json['totalManat'] as num?)?.toDouble() ?? 0,
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      userId: json['userId']?.toString(),
      paymentStatus: json['paymentStatus']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      postalCode: json['postalCode']?.toString(),
      phone: json['phone']?.toString(),
      fromBackend: json['fromBackend'] == true,
      items: items,
    );
  }
}

/// Checkout form nəticəsi.
class TarzCheckoutRequest {
  const TarzCheckoutRequest({
    required this.deliveryMethod,
    this.address,
    this.city,
    this.postalCode,
    this.phone,
    this.pickupBranch,
    this.isGiftWrapped = false,
  });

  final TarzDeliveryMethod deliveryMethod;
  final String? address;
  final String? city;
  final String? postalCode;
  final String? phone;
  final String? pickupBranch;
  final bool isGiftWrapped;
}
