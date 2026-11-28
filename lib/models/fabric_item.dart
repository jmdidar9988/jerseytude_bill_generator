class FabricItem {
  final String id;
  String name;
  String category; // 'jersey' or 'pant'
  double halfSleeveOrderPrice;
  double fullSleeveOrderPrice;
  double defaultCustomerHalfPrice;
  double defaultCustomerFullPrice;

  FabricItem({
    required this.id,
    required this.name,
    this.category = 'jersey',
    required this.halfSleeveOrderPrice,
    required this.fullSleeveOrderPrice,
    this.defaultCustomerHalfPrice = 0.0,
    this.defaultCustomerFullPrice = 0.0,
  });

  bool get isPant {
    if (category.toLowerCase() == 'pant' || category.toLowerCase() == 'short pant') {
      return true;
    }
    final lower = name.toLowerCase();
    return lower.contains('pant') || lower.contains('short');
  }

  double get orderPrice => halfSleeveOrderPrice;
  double get customerPrice => defaultCustomerHalfPrice;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': isPant ? 'pant' : 'jersey',
      'halfSleeveOrderPrice': halfSleeveOrderPrice,
      'fullSleeveOrderPrice': fullSleeveOrderPrice,
      'defaultCustomerHalfPrice': defaultCustomerHalfPrice,
      'defaultCustomerFullPrice': defaultCustomerFullPrice,
    };
  }

  factory FabricItem.fromMap(Map<String, dynamic> map) {
    final name = map['name'] as String? ?? '';
    final rawCat = map['category'] as String?;
    final isDetectedPant = (rawCat?.toLowerCase() == 'pant') ||
        name.toLowerCase().contains('pant') ||
        name.toLowerCase().contains('short');

    return FabricItem(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      category: isDetectedPant ? 'pant' : 'jersey',
      halfSleeveOrderPrice: (map['halfSleeveOrderPrice'] as num?)?.toDouble() ?? 0.0,
      fullSleeveOrderPrice: (map['fullSleeveOrderPrice'] as num?)?.toDouble() ?? 0.0,
      defaultCustomerHalfPrice: (map['defaultCustomerHalfPrice'] as num?)?.toDouble() ?? 0.0,
      defaultCustomerFullPrice: (map['defaultCustomerFullPrice'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

