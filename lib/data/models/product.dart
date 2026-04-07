class ProductUnit {
  final int id;
  final int productId;
  final String unitName;
  final double conversionToBase;
  final bool isDefaultPurchase;
  final bool isDefaultSale;

  const ProductUnit({
    required this.id,
    required this.productId,
    required this.unitName,
    required this.conversionToBase,
    this.isDefaultPurchase = false,
    this.isDefaultSale = false,
  });

  factory ProductUnit.fromMap(Map<String, dynamic> map) {
    return ProductUnit(
      id: map['id'] as int,
      productId: map['product_id'] as int,
      unitName: map['unit_name'] as String,
      conversionToBase: (map['conversion_to_base'] as num).toDouble(),
      isDefaultPurchase: (map['is_default_purchase'] as int) == 1,
      isDefaultSale: (map['is_default_sale'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() => {
    'product_id': productId,
    'unit_name': unitName,
    'conversion_to_base': conversionToBase,
    'is_default_purchase': isDefaultPurchase ? 1 : 0,
    'is_default_sale': isDefaultSale ? 1 : 0,
  };
}

class Product {
  final int id;
  final String name;
  final String category;
  final String baseUnit;
  final double lowStockThreshold;
  final bool isActive;
  final String imagePath;
  final String createdAt;
  final List<ProductUnit> units;
  final double currentStockBase;

  const Product({
    required this.id,
    required this.name,
    this.category = '',
    required this.baseUnit,
    this.lowStockThreshold = 0,
    this.isActive = true,
    this.imagePath = '',
    this.createdAt = '',
    this.units = const [],
    this.currentStockBase = 0,
  });

  factory Product.fromMap(Map<String, dynamic> map, {
    List<ProductUnit> units = const [],
    double currentStockBase = 0,
  }) {
    return Product(
      id: map['id'] as int,
      name: map['name'] as String,
      category: (map['category'] as String?) ?? '',
      baseUnit: map['base_unit'] as String,
      lowStockThreshold: (map['low_stock_threshold'] as num?)?.toDouble() ?? 0,
      isActive: (map['is_active'] as int?) != 0,
      imagePath: (map['image_path'] as String?) ?? '',
      createdAt: (map['created_at'] as String?) ?? '',
      units: units,
      currentStockBase: currentStockBase,
    );
  }

  double stockInUnit(ProductUnit unit) {
    if (unit.conversionToBase == 0) return 0;
    return currentStockBase / unit.conversionToBase;
  }

  ProductUnit? get defaultSaleUnit {
    try {
      return units.firstWhere((u) => u.isDefaultSale);
    } catch (_) {
      return units.isNotEmpty ? units.first : null;
    }
  }

  ProductUnit? get defaultPurchaseUnit {
    try {
      return units.firstWhere((u) => u.isDefaultPurchase);
    } catch (_) {
      return units.isNotEmpty ? units.first : null;
    }
  }

  bool get isLowStock => currentStockBase <= lowStockThreshold && lowStockThreshold > 0;

  Product copyWith({
    int? id,
    String? name,
    String? category,
    String? baseUnit,
    double? lowStockThreshold,
    bool? isActive,
    String? imagePath,
    String? createdAt,
    List<ProductUnit>? units,
    double? currentStockBase,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      baseUnit: baseUnit ?? this.baseUnit,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      isActive: isActive ?? this.isActive,
      imagePath: imagePath ?? this.imagePath,
      createdAt: createdAt ?? this.createdAt,
      units: units ?? this.units,
      currentStockBase: currentStockBase ?? this.currentStockBase,
    );
  }
}
