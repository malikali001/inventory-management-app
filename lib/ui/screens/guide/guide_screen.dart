import 'package:flutter/material.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  static const _sections = [
    (
      title: 'Getting Started',
      icon: Icons.play_circle_outline,
      content: '''
Welcome to Inventory Manager! Here's the basic workflow:

1. Add Products — Set up your product catalog with base units
2. Record Purchases — When stock arrives, record the purchase
3. Enter Sales — When you sell items, record the sale
4. Monitor — Check your inventory, reports, and dashboard

The app automatically tracks stock levels, calculates profits, and alerts you when stock is low.
''',
    ),
    (
      title: 'Products & Units',
      icon: Icons.inventory_2_outlined,
      content: '''
Each product has a base unit (the smallest unit you track).

Examples:
• Rice → base unit: kg
• Bottles → base unit: piece

You can add alternative units with conversion rates:
• 1 bag = 25 kg
• 1 dozen = 12 pieces

Set a low stock threshold to get alerts when inventory runs low.
''',
    ),
    (
      title: 'Recording Purchases',
      icon: Icons.shopping_cart_outlined,
      content: '''
When you receive new stock:

1. Go to the Purchase page
2. Select the date
3. Add items with product, unit, quantity, and price
4. Add any additional costs (shipping, taxes)
5. Submit to record and update inventory

Additional costs are distributed proportionally across items to calculate the true cost per unit (final cost).
''',
    ),
    (
      title: 'Recording Sales',
      icon: Icons.point_of_sale_outlined,
      content: '''
When you sell items:

1. Go to the Sales page
2. Select the date
3. Add items with product, unit, quantity, and selling price
4. Submit to record and deduct from inventory

The app validates that you have enough stock before recording the sale.
''',
    ),
    (
      title: 'Inventory',
      icon: Icons.warehouse_outlined,
      content: '''
The Inventory page shows real-time stock levels.

• Search and filter by product or category
• Low stock items are highlighted
• Stock value is calculated using the most recent purchase price
• Export to CSV for external analysis
''',
    ),
    (
      title: 'Reports',
      icon: Icons.bar_chart_outlined,
      content: '''
Reports include:

• Daily Summary — Revenue, cost, and profit for a date range
• Profit per Product — Profitability analysis per product
• Low Stock — All items below their threshold
• Purchase History — Chronological purchase records

All reports support date range filtering and CSV export.
''',
    ),
    (
      title: 'Backups',
      icon: Icons.backup_outlined,
      content: '''
Your data is stored locally. Protect it with backups:

• Auto-backup: The app keeps the last 5 auto-backups
• Manual backup: Create and share a backup ZIP file
• Restore: Replace current data with a backup file
• Google Drive: (Coming soon) Sync backups to the cloud

Backups are compatible between the desktop and mobile versions.
''',
    ),
    (
      title: 'Settings',
      icon: Icons.settings_outlined,
      content: '''
Available settings:

• Theme: Switch between dark and light mode
• Backups: Create, restore, and manage backups
• Google Drive: Connect for cloud backup sync
''',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Guide', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _sections.length,
        itemBuilder: (context, index) {
          final section = _sections[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              leading: Icon(section.icon, color: cs.primary),
              title: Text(section.title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text(section.content.trim(),
                    style: TextStyle(color: cs.onSurfaceVariant, height: 1.5)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
