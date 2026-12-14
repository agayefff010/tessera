/// Mağaza filialı — `address` + `storeAddresses`.
class TarzVendorBranch {
  const TarzVendorBranch({
    required this.name,
    required this.address,
  });

  final String name;
  final String address;

  static List<TarzVendorBranch> fromVendor({
    required String vendorName,
    String? address,
    List<String>? storeAddresses,
  }) {
    final branches = <TarzVendorBranch>[];
    final main = address?.trim();
    if (main != null && main.isNotEmpty) {
      branches.add(TarzVendorBranch(name: vendorName, address: main));
    }

    final extras = storeAddresses ?? const <String>[];
    var index = 0;
    for (final raw in extras) {
      final addr = raw.trim();
      if (addr.isEmpty) continue;
      if (main != null && addr == main) continue;
      index++;
      branches.add(
        TarzVendorBranch(
          name: '$vendorName (Filial $index)',
          address: addr,
        ),
      );
    }
    return branches;
  }
}

/// Backend vendor / mağaza profili.
class TarzVendor {
  const TarzVendor({
    required this.id,
    required this.name,
    required this.slug,
    this.profileImageUrl,
    this.coverImageUrl,
    this.description,
    this.address,
    this.openHours,
    this.phone,
    this.storeAddresses = const [],
    this.deliveryAvailable,
    this.companyName,
  });

  final String id;
  final String name;
  final String slug;
  final String? profileImageUrl;
  final String? coverImageUrl;
  final String? description;
  final String? address;
  final String? openHours;
  final String? phone;
  final List<String> storeAddresses;
  final bool? deliveryAvailable;
  final String? companyName;

  List<TarzVendorBranch> get branches => TarzVendorBranch.fromVendor(
        vendorName: name,
        address: address,
        storeAddresses: storeAddresses,
      );
}
