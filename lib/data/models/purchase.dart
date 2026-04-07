class AdditionalCost {
  final int id;
  final int purchaseId;
  final String costName;
  final double amount;

  const AdditionalCost({
    this.id = 0,
    this.purchaseId = 0,
    required this.costName,
    required this.amount,
  });

  factory AdditionalCost.fromMap(Map<String, dynamic> map) {
    return AdditionalCost(
      id: map['id'] as int,
      purchaseId: map['purchase_id'] as int,
      costName: map['cost_name'] as String,
      amount: (map['amount'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
    'purchase_id': purchaseId,
    'cost_name': costName,
    'amount': amount,
  };
}

class PurchaseItem {
  final int id;
  final int purchaseId;
  final int productId;
  final String productName;
  final int unitId;
  final String unitName;
  final double quantity;
  final double pricePerUnit;
  final double quantityBase;
  final double? finalCostPerUnit;

  const PurchaseItem({
    this.id = 0,
    this.purchaseId = 0,
    required this.productId,
    this.productName = '',
    required this.unitId,
    this.unitName = '',
    required this.quantity,
    required this.pricePerUnit,
    required this.quantityBase,
    this.finalCostPerUnit,
  });

  factory PurchaseItem.fromMap(Map<String, dynamic> map) {
    return PurchaseItem(
      id: map['id'] as int,
      purchaseId: map['purchase_id'] as int,
      productId: map['product_id'] as int,
      productName: (map['product_name'] as String?) ?? '',
      unitId: map['unit_id'] as int,
      unitName: (map['unit_name'] as String?) ?? '',
      quantity: (map['quantity'] as num).toDouble(),
      pricePerUnit: (map['price_per_unit'] as num).toDouble(),
      quantityBase: (map['quantity_base'] as num).toDouble(),
      finalCostPerUnit: (map['final_cost_per_unit'] as num?)?.toDouble(),
    );
  }

  double get total => quantity * pricePerUnit;
  double get finalTotal => quantity * (finalCostPerUnit ?? pricePerUnit);
}

class Purchase {
  final int id;
  final String date;
  final String notes;
  final String createdAt;
  final List<PurchaseItem> items;
  final List<AdditionalCost> additionalCosts;

  const Purchase({
    this.id = 0,
    required this.date,
    this.notes = '',
    this.createdAt = '',
    this.items = const [],
    this.additionalCosts = const [],
  });

  factory Purchase.fromMap(Map<String, dynamic> map, {
    List<PurchaseItem> items = const [],
    List<AdditionalCost> additionalCosts = const [],
  }) {
    return Purchase(
      id: map['id'] as int,
      date: map['date'] as String,
      notes: (map['notes'] as String?) ?? '',
      createdAt: (map['created_at'] as String?) ?? '',
      items: items,
      additionalCosts: additionalCosts,
    );
  }

  double get total => items.fold(0, (sum, item) => sum + item.total);
  double get additionalCostsTotal =>
      additionalCosts.fold(0, (sum, c) => sum + c.amount);
  double get finalTotal => total + additionalCostsTotal;
}
