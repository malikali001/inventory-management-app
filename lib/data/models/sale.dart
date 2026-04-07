class SaleItem {
  final int id;
  final int saleId;
  final int productId;
  final String productName;
  final int unitId;
  final String unitName;
  final double quantity;
  final double pricePerUnit;
  final double quantityBase;

  const SaleItem({
    this.id = 0,
    this.saleId = 0,
    required this.productId,
    this.productName = '',
    required this.unitId,
    this.unitName = '',
    required this.quantity,
    required this.pricePerUnit,
    required this.quantityBase,
  });

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: map['id'] as int,
      saleId: map['sale_id'] as int,
      productId: map['product_id'] as int,
      productName: (map['product_name'] as String?) ?? '',
      unitId: map['unit_id'] as int,
      unitName: (map['unit_name'] as String?) ?? '',
      quantity: (map['quantity'] as num).toDouble(),
      pricePerUnit: (map['price_per_unit'] as num).toDouble(),
      quantityBase: (map['quantity_base'] as num).toDouble(),
    );
  }

  double get total => quantity * pricePerUnit;
}

class Sale {
  final int id;
  final String date;
  final String notes;
  final String createdAt;
  final List<SaleItem> items;

  const Sale({
    this.id = 0,
    required this.date,
    this.notes = '',
    this.createdAt = '',
    this.items = const [],
  });

  factory Sale.fromMap(Map<String, dynamic> map, {
    List<SaleItem> items = const [],
  }) {
    return Sale(
      id: map['id'] as int,
      date: map['date'] as String,
      notes: (map['notes'] as String?) ?? '',
      createdAt: (map['created_at'] as String?) ?? '',
      items: items,
    );
  }

  double get total => items.fold(0, (sum, item) => sum + item.total);
}
