import 'package:flutter/foundation.dart';

@immutable
class TarzCartItem {
  const TarzCartItem({
    required this.id,
    required this.productId,
    required this.title,
    required this.brand,
    required this.priceLabel,
    required this.imageAsset,
    this.imageUrl,
    required this.priceManat,
    this.originalPriceLabel,
    this.originalPriceManat,
    this.badgeLabel,
    this.quantity = 1,
    this.size,
    this.color,
    this.vendor,
    this.vendorAddress,
    this.vendorStoreAddresses = const [],
    this.vendorDeliveryAvailable,
  });

  final String id;
  final String productId;
  final String title;
  final String brand;
  final String priceLabel;
  final String imageAsset;
  final String? imageUrl;
  final double priceManat;
  final String? originalPriceLabel;
  final double? originalPriceManat;
  final String? badgeLabel;
  final int quantity;
  final String? size;
  final String? color;
  final String? vendor;
  final String? vendorAddress;
  final List<String> vendorStoreAddresses;
  final bool? vendorDeliveryAvailable;

  TarzCartItem copyWith({
    int? quantity,
  }) {
    return TarzCartItem(
      id: id,
      productId: productId,
      title: title,
      brand: brand,
      priceLabel: priceLabel,
      imageAsset: imageAsset,
      imageUrl: imageUrl,
      priceManat: priceManat,
      originalPriceLabel: originalPriceLabel,
      originalPriceManat: originalPriceManat,
      badgeLabel: badgeLabel,
      quantity: quantity ?? this.quantity,
      size: size,
      color: color,
      vendor: vendor,
      vendorAddress: vendorAddress,
      vendorStoreAddresses: vendorStoreAddresses,
      vendorDeliveryAvailable: vendorDeliveryAvailable,
    );
  }
}

@immutable
class TarzCartSummary {
  const TarzCartSummary({
    required this.itemCountLabel,
    required this.subtotalLabel,
    required this.discountLabel,
    required this.giftWrapLabel,
    required this.totalLabel,
    required this.strikethroughTotalLabel,
    required this.discountManat,
    required this.giftWrapManat,
    required this.totalManat,
    required this.subtotalManat,
    this.itemsSubtotalManat = 0,
    this.shippingManat = 0,
  });

  final String itemCountLabel;
  final String subtotalLabel;
  final String discountLabel;
  final String giftWrapLabel;
  final String totalLabel;
  final String strikethroughTotalLabel;
  final double discountManat;
  final double giftWrapManat;
  final double totalManat;
  final double subtotalManat;
  final double itemsSubtotalManat;
  final double shippingManat;
}
