class AppConstants {
  static const String appName = 'Inventory Manager';
  static const String appVersion = '1.0.0';
  static const String databaseName = 'inventory.db';
  static const int databaseVersion = 3;
  static const String driveBackupFolder = 'InventoryManager_Backups';
  static const int maxAutoBackups = 5;

  static const List<(String, double)> defaultUnits = [
    ('piece', 1), ('unit', 1), ('pair', 2), ('set', 1),
    ('dozen', 12), ('half dozen', 6), ('bundle', 6),
    ('box', 24), ('carton', 48), ('case', 12),
    ('pack', 10), ('packet', 1), ('bag', 1),
    ('pallet', 1), ('crate', 1),
    ('kg', 1), ('gram', 1), ('lb', 1), ('oz', 1),
    ('litre', 1), ('ml', 1), ('gallon', 1),
    ('meter', 1), ('foot', 1), ('inch', 1), ('yard', 1),
    ('roll', 1), ('sheet', 1), ('bottle', 1), ('can', 1),
  ];

  static const List<String> defaultCategories = [
    'Food', 'Beverages', 'Household', 'Electronics',
    'Clothing', 'Health & Beauty', 'Stationery',
    'Hardware', 'Grocery', 'Other',
  ];

  static const Map<String, List<(String, double)>> suggestedUnits = {
    'piece': [
      ('pair', 2), ('dozen', 12), ('half dozen', 6),
      ('box', 24), ('carton', 48), ('pack', 10),
      ('bundle', 6), ('case', 12), ('crate', 1),
    ],
    'unit': [
      ('pair', 2), ('dozen', 12), ('box', 24),
      ('carton', 48), ('pack', 10), ('case', 12),
    ],
    'kg': [
      ('gram', 0.001), ('lb', 0.453592), ('oz', 0.0283495),
      ('bag', 1), ('box', 1), ('carton', 1),
    ],
    'gram': [
      ('kg', 1000), ('lb', 453.592), ('oz', 28.3495),
      ('bag', 1), ('pack', 1),
    ],
    'lb': [
      ('oz', 0.0625), ('kg', 2.20462), ('gram', 0.00220462),
    ],
    'litre': [
      ('ml', 0.001), ('gallon', 3.78541),
      ('bottle', 1), ('can', 1),
    ],
    'ml': [
      ('litre', 1000), ('gallon', 3785.41),
      ('bottle', 1), ('can', 1),
    ],
    'meter': [
      ('foot', 0.3048), ('inch', 0.0254), ('yard', 0.9144),
      ('roll', 1),
    ],
    'foot': [
      ('inch', 0.0833333), ('meter', 3.28084), ('yard', 3),
      ('roll', 1),
    ],
  };
}
