import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:inventory_management/providers/inventory_provider.dart';
import 'package:inventory_management/providers/database_provider.dart';
import 'package:inventory_management/ui/common/empty_state.dart';
import 'package:inventory_management/ui/theme/colors.dart';
import 'package:inventory_management/utils/formatters.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summaryAsync = ref.watch(inventorySummaryProvider);
    final valueAsync = ref.watch(inventoryValueProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export CSV',
            onPressed: () async {
              try {
                final dir = await getTemporaryDirectory();
                final path = p.join(dir.path, 'inventory_export.csv');
                await ref.read(exportRepositoryProvider).exportInventory(path);
                await Share.shareXFiles([XFile(path)], text: 'Inventory Export');
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Export failed: $e')),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(inventorySummaryProvider);
              ref.invalidate(inventoryValueProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary bar
          valueAsync.when(
            data: (val) => Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(children: [
                    Text('Total Value', style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(Formatters.currency(val['total_value'] as double),
                      style: TextStyle(fontWeight: FontWeight.bold, color: cs.onSurface)),
                  ]),
                  summaryAsync.when(
                    data: (items) => Column(children: [
                      Text('Products', style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                      const SizedBox(height: 2),
                      Text('${items.length}',
                        style: TextStyle(fontWeight: FontWeight.bold, color: cs.onSurface)),
                    ]),
                    loading: () => const SizedBox(),
                    error: (_, __) => const SizedBox(),
                  ),
                ],
              ),
            ),
            loading: () => const SizedBox(),
            error: (_, __) => const SizedBox(),
          ),

          // Search
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search inventory...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _search = ''))
                    : null,
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),

          // List
          Expanded(
            child: summaryAsync.when(
              data: (items) {
                final filtered = items.where((row) {
                  if (_search.isEmpty) return true;
                  final q = _search.toLowerCase();
                  return (row['name'] as String).toLowerCase().contains(q) ||
                      ((row['category'] as String?) ?? '').toLowerCase().contains(q);
                }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.warehouse_outlined,
                    title: 'No inventory items',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final row = filtered[index];
                    final qty = (row['quantity_base'] as num?)?.toDouble() ?? 0;
                    final threshold = (row['low_stock_threshold'] as num?)?.toDouble() ?? 0;
                    final isLow = threshold > 0 && qty <= threshold;
                    final unit = row['base_unit'] as String;
                    final defaultUnit = row['default_unit'] as String?;
                    final defaultConv = (row['default_conversion'] as num?)?.toDouble();

                    String displayQty = Formatters.quantity(qty);
                    String displayUnit = unit;
                    if (defaultUnit != null && defaultConv != null && defaultConv > 0) {
                      displayQty = Formatters.quantity(qty / defaultConv);
                      displayUnit = defaultUnit;
                    }

                    // Calculate stock value
                    double stockValue = 0;
                    final finalCost = (row['final_cost'] as num?)?.toDouble();
                    final lastPrice = (row['last_price'] as num?)?.toDouble();
                    if (finalCost != null) {
                      stockValue = qty * finalCost;
                    } else if (lastPrice != null) {
                      stockValue = qty * lastPrice;
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isLow
                            ? (isDark ? AppColors.darkLowStockBg : AppColors.lightLowStockBg)
                            : cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isLow
                              ? (isDark ? AppColors.darkLowStockFg : AppColors.lightLowStockFg).withValues(alpha: 0.3)
                              : cs.outline.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(row['name'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                                const SizedBox(height: 2),
                                Text(
                                  (row['category'] as String?) ?? '',
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('$displayQty $displayUnit',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isLow
                                      ? (isDark ? AppColors.darkLowStockFg : AppColors.lightLowStockFg)
                                      : cs.onSurface,
                                )),
                              if (stockValue > 0)
                                Text(Formatters.currency(stockValue),
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}
