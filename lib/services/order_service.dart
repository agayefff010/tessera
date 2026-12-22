import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../tarz/models/tarz_order.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'auth_storage.dart';

/// Epoint ödəniş başlatma cavabı.
class EpointInitResult {
  const EpointInitResult({
    required this.orderId,
    required this.redirectUrl,
    required this.totalAmount,
    required this.transaction,
  });

  final String orderId;
  final String redirectUrl;
  final double totalAmount;
  final String transaction;
}

/// Epoint ödəniş doğrulama cavabı.
class EpointVerifyResult {
  const EpointVerifyResult({
    required this.success,
    required this.orderId,
    this.message,
  });

  final bool success;
  final String orderId;
  final String? message;
}

/// Backend sifariş və ödəniş əməliyyatları.
class OrderService {
  OrderService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  // ---------------------------------------------------------------------------
  // Epoint card payment
  // ---------------------------------------------------------------------------

  /// POST /checkout/epoint/init — sifariş yaradır və Epoint ödəniş URL-i qaytarır.
  ///
  /// Bu metod özü sifarişi yaradır — əvvəlcədən ayrı bir sifariş yaratmayın.
  /// Init timeout-dan sonra retry etməyin: backend artıq sifariş yaratmış ola bilər.
  Future<EpointInitResult> initEpointPayment({
    required String deliveryType,
    Map<String, String>? shippingAddress,
    String? pickupBranch,
    String? phone,
    required bool isGiftWrapped,
    required String clientOrigin,
  }) async {
    final token = await _requireToken();

    final body = <String, dynamic>{
      'deliveryType': deliveryType,
      'isGiftWrapped': isGiftWrapped,
      'clientOrigin': clientOrigin,
    };

    if (deliveryType == 'DELIVERY' && shippingAddress != null) {
      body['shippingAddress'] = shippingAddress;
    }
    if (deliveryType == 'PICKUP' && pickupBranch != null) {
      body['pickupBranch'] = pickupBranch;
    }
    final phoneTrimmed = phone?.trim();
    if (phoneTrimmed != null && phoneTrimmed.isNotEmpty) {
      body['phone'] = phoneTrimmed;
    }

    final result = await _client.post(
      '/checkout/epoint/init',
      body: body,
      bearerToken: token,
    );

    final data = result.data['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Ödəniş cavabı gözlənilən formatda deyil');
    }

    final orderId = data['orderId']?.toString();
    if (orderId == null || orderId.isEmpty) {
      throw const ApiException('Sifariş ID-si qaytarılmadı');
    }

    final epointPayment = data['epointPayment'];
    if (epointPayment is! Map<String, dynamic>) {
      throw const ApiException('Epoint ödəniş məlumatı tapılmadı');
    }

    final redirectUrl = epointPayment['redirect_url']?.toString();
    if (redirectUrl == null || redirectUrl.isEmpty) {
      throw const ApiException('Ödəniş URL-i qaytarılmadı');
    }

    // Təhlükəsizlik: yalnız HTTPS URL-lər qəbul olunur.
    final uri = Uri.tryParse(redirectUrl);
    if (uri == null || uri.scheme != 'https') {
      throw const ApiException('Etibarsız ödəniş URL-i');
    }

    final totalAmount =
        (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final transaction =
        epointPayment['transaction']?.toString() ?? '';

    return EpointInitResult(
      orderId: orderId,
      redirectUrl: redirectUrl,
      totalAmount: totalAmount,
      transaction: transaction,
    );
  }

  /// POST /checkout/epoint/verify-order — ödənişin backend tərəfindən təsdiqlənməsini yoxlayır.
  Future<EpointVerifyResult> verifyEpointPayment({
    required String orderId,
  }) async {
    final token = await _requireToken();

    final result = await _client.post(
      '/checkout/epoint/verify-order',
      body: {'orderId': orderId},
      bearerToken: token,
    );

    final success = result.data['success'] == true;
    final message = result.data['message']?.toString();
    final dataMap = result.data['data'];
    final resolvedId =
        (dataMap is Map<String, dynamic> ? dataMap['orderId'] : null)
                ?.toString() ??
            orderId;

    return EpointVerifyResult(
      success: success,
      orderId: resolvedId,
      message: message,
    );
  }

  /// GET /orders/:id — bir sifarişin tam detallarını oxuyur (paymentStatus daxil).
  Future<TarzOrder?> fetchOrderById(String orderId) async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) return null;

    try {
      final body = await _client.get(
        '${ApiConfig.ordersPath}/$orderId',
        bearerToken: token,
      );
      return _parseOrderDetail(body);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403 || e.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Existing order operations
  // ---------------------------------------------------------------------------

  /// GET /orders — sifariş tarixçəsi.
  Future<List<TarzOrder>?> fetchRemoteOrders() async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) return null;

    try {
      final body = await _client.get(
        ApiConfig.ordersPath,
        bearerToken: token,
      );
      return _parseOrderList(body);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) return null;
      rethrow;
    }
  }

  /// POST /checkout — köhnə CASH ödəniş (saxlanır, amma Epoint axınında istifadə olunmur).
  Future<TarzOrder?> checkout({
    required TarzCheckoutRequest request,
    required double totalManat,
    required int itemCount,
  }) async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) return null;

    try {
      final body = <String, dynamic>{
        'paymentMethod': 'CASH',
        'deliveryType': request.deliveryMethod == TarzDeliveryMethod.delivery
            ? 'DELIVERY'
            : 'PICKUP',
      };
      if (request.address != null) {
        body['shippingAddress'] = {'street': request.address};
      }

      final result = await _client.post(
        ApiConfig.checkoutPath,
        body: body,
        bearerToken: token,
      );

      final data = result.data['data'];
      if (data is Map<String, dynamic>) {
        final order = data['order'] ?? data;
        if (order is Map<String, dynamic>) {
          return _mapRemoteOrder(order);
        }
      }
      return null;
    } on ApiException {
      return null;
    }
  }

  void dispose() => _client.dispose();

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  Future<String> _requireToken() async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Daxil olmalısınız');
    }
    return token;
  }

  List<TarzOrder> _parseOrderList(Map<String, dynamic> body) {
    final raw = body['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(_mapRemoteOrder)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  TarzOrder? _parseOrderDetail(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! Map<String, dynamic>) return null;
    final order = data['order'];
    if (order is Map<String, dynamic>) return _mapRemoteOrder(order);
    return _mapRemoteOrder(data);
  }

  /// Unit testlər və xarici mapper istifadəsi üçün remote order JSON parseri.
  static TarzOrder parseRemoteOrder(Map<String, dynamic> json) =>
      _mapRemoteOrder(json);

  static TarzOrder _mapRemoteOrder(Map<String, dynamic> json) {
    final id = json['_id']?.toString() ?? json['id']?.toString() ?? '';

    // deliveryType: backend "DELIVERY" / "PICKUP" → enum
    final rawDelivery = json['deliveryType']?.toString().toUpperCase() ?? '';
    final deliveryMethod = rawDelivery.contains('DELIVERY')
        ? TarzDeliveryMethod.delivery
        : TarzDeliveryMethod.pickup;

    // status: backend PENDING / PROCESSING / DELIVERED / CANCELLED
    final status = TarzOrderStatusX.fromApi(json['status']?.toString());

    final totalAmount = (json['totalAmount'] as num?)?.toDouble() ?? 0;

    // shippingAddress parsing
    String? street;
    String? city;
    String? zipCode;
    final addr = json['shippingAddress'];
    if (addr is Map<String, dynamic>) {
      street = addr['street']?.toString();
      city = addr['city']?.toString();
      zipCode = addr['zipCode']?.toString();
    }

    // Legacy: ünvan birbaşa string ola bilər
    street ??= json['address']?.toString();

    final paymentStatus = json['paymentStatus']?.toString();

    final createdAt = DateTime.tryParse(
          json['createdAt']?.toString() ?? '',
        ) ??
        DateTime.now();

    final subOrders = json['subOrders'];
    final items = _extractOrderItems(json, subOrders);

    final int itemCount;
    if (items.isNotEmpty) {
      itemCount = items.fold<int>(0, (sum, item) => sum + item.quantity);
    } else if (subOrders is List) {
      itemCount = subOrders.length;
    } else {
      itemCount = _parseInt(json['itemCount']) ?? 0;
    }

    return TarzOrder(
      id: id,
      status: status,
      deliveryMethod: deliveryMethod,
      totalManat: totalAmount,
      itemCount: itemCount,
      createdAt: createdAt,
      paymentStatus: paymentStatus,
      address: street,
      city: city,
      postalCode: zipCode,
      fromBackend: true,
      items: items,
    );
  }

  static List<TarzOrderItem> _extractOrderItems(
    Map<String, dynamic> json,
    Object? subOrders,
  ) {
    final items = <TarzOrderItem>[];

    if (subOrders is List) {
      for (final sub in subOrders) {
        if (sub is! Map) continue;
        final subMap = Map<String, dynamic>.from(sub);
        final nested = subMap['items'] ??
            subMap['products'] ??
            subMap['orderItems'];
        if (nested is List) {
          for (final entry in nested) {
            if (entry is! Map) continue;
            final parsed = _parseOrderItem(Map<String, dynamic>.from(entry));
            if (parsed != null) items.add(parsed);
          }
        } else if (_looksLikeDirectItem(subMap)) {
          final parsed = _parseOrderItem(subMap);
          if (parsed != null) items.add(parsed);
        }
      }
    }

    if (items.isEmpty) {
      final topLevel = json['items'] ?? json['orderItems'] ?? json['products'];
      if (topLevel is List) {
        for (final entry in topLevel) {
          if (entry is! Map) continue;
          final parsed = _parseOrderItem(Map<String, dynamic>.from(entry));
          if (parsed != null) items.add(parsed);
        }
      }
    }

    return items;
  }

  static bool _looksLikeDirectItem(Map<String, dynamic> map) {
    return map.containsKey('product') ||
        map.containsKey('productId') ||
        map.containsKey('name') ||
        map.containsKey('title') ||
        map.containsKey('image') ||
        map.containsKey('imageUrl') ||
        map.containsKey('thumbnail') ||
        map.containsKey('images');
  }

  static TarzOrderItem? _parseOrderItem(Map<String, dynamic> raw) {
    Map<String, dynamic>? productMap;
    String? productId;

    final rawProduct = raw['product'];
    if (rawProduct is Map) {
      productMap = Map<String, dynamic>.from(rawProduct);
      productId = _nonEmpty(productMap['_id']) ?? _nonEmpty(productMap['id']);
    } else if (rawProduct is String) {
      productId = _nonEmpty(rawProduct);
    }

    final rawProductId = raw['productId'];
    if (rawProductId is Map) {
      final map = Map<String, dynamic>.from(rawProductId);
      productMap ??= map;
      productId ??= _nonEmpty(map['_id']) ?? _nonEmpty(map['id']);
    } else if (rawProductId is String) {
      productId ??= _nonEmpty(rawProductId);
    }

    final hasProductRefKey =
        raw.containsKey('product') || raw.containsKey('productId');
    if (!hasProductRefKey) {
      productId ??= _nonEmpty(raw['_id']) ?? _nonEmpty(raw['id']);
    }

    final title = _nonEmpty(raw['name']) ??
        _nonEmpty(raw['title']) ??
        _nonEmpty(productMap?['name']) ??
        _nonEmpty(productMap?['title']);

    if ((productId == null || productId.isEmpty) &&
        (title == null || title.isEmpty)) {
      return null;
    }

    final rawQty = _parseInt(raw['quantity'] ?? raw['qty'] ?? raw['count']);
    final quantity = (rawQty == null || rawQty < 1) ? 1 : rawQty;

    final priceManat = _parseDouble(
          raw['price'] ?? raw['unitPrice'] ?? productMap?['price'],
        ) ??
        0.0;

    final imageUrl = _extractImageUrl(raw) ??
        (productMap != null ? _extractImageUrl(productMap) : null);

    final size = _nonEmpty(raw['size']);
    final color = _nonEmpty(raw['color']);
    final slug = _nonEmpty(raw['slug']) ?? _nonEmpty(productMap?['slug']);
    final brand = _extractBrand(raw) ??
        (productMap != null ? _extractBrand(productMap) : null);

    return TarzOrderItem(
      productId: productId ?? '',
      title: title ?? 'Məhsul',
      quantity: quantity,
      priceManat: priceManat,
      imageUrl: imageUrl,
      size: size,
      color: color,
      slug: slug,
      brand: brand,
    );
  }

  static String? _extractImageUrl(Map<String, dynamic> map) {
    final direct = _nonEmpty(map['image']) ??
        _nonEmpty(map['imageUrl']) ??
        _nonEmpty(map['thumbnail']);
    if (direct != null) return direct;

    final images = map['images'];
    if (images is List && images.isNotEmpty) {
      final first = images.first;
      if (first is String) return _nonEmpty(first);
      if (first is Map) {
        return _nonEmpty(first['url']) ?? _nonEmpty(first['src']);
      }
      return _nonEmpty(first);
    }
    return null;
  }

  static String? _extractBrand(Map<String, dynamic> map) {
    final rawBrand = map['brand'];
    if (rawBrand is String) {
      final trimmed = _nonEmpty(rawBrand);
      if (trimmed != null) return trimmed;
    } else if (rawBrand is Map) {
      final name = _nonEmpty(rawBrand['name']);
      if (name != null) return name;
    }

    final rawBrandId = map['brandId'];
    if (rawBrandId is Map) {
      return _nonEmpty(rawBrandId['name']);
    }
    return null;
  }

  static String? _nonEmpty(Object? value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  static double? _parseDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static int? _parseInt(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}