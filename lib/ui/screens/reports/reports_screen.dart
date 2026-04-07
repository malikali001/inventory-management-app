import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:inventory_management/providers/report_provider.dart';
import 'package:inventory_management/providers/database_provider.dart';
import 'package:inventory_management/ui/common/empty_state.dart';
import 'package:inventory_management/ui/theme/colors.dart';
import 'package:inventory_management/utils/formatters.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> with TickerProviderStateMixin {
  late final TabController _tabCtrl;
  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  String get _from => Formatters.dateForDb(_dateRange.start);
  String get _to => Formatters.dateForDb(_dateRange.end);

  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _dateRange,
    );
    if (range != null) setState(() => _dateRange = range);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports', style: TextStyle(fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Daily Summary'),
            Tab(text: 'Profit / Product'),
            Tab(text: 'Low Stock'),
            Tab(text: 'Purchase History'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Date range picker
          Padding(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              onTap: _pickDateRange,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: cs.outline),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.date_range, size: 18),
                    const SizedBox(width: 8),
                    Text('${Formatters.displayDate(_from)} — ${Formatters.displayDate(_to)}'),
                    const Spacer(),
                    Icon(Icons.edit, size: 16, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _DailySummaryTab(from: _from, to: _to, ref: ref),
                _ProfitPerProductTab(from: _from, to: _to, ref: ref),
                _LowStockTab(ref: ref),
                _PurchaseHistoryTab(ref: ref),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailySummaryTab extends StatelessWidget {
  final String from, to;
  final WidgetRef ref;
  const _DailySummaryTab({required this.from, required this.to, required this.ref});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final summaryAsync = ref.watch(dailySummaryProvider((from, to)));
    final salesAsync = ref.watch(salesByDateProvider((from, to)));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary cards
          summaryAsync.when(
            data: (data) => Row(
              children: [
                _MiniStat('Revenue', Formatters.currency(data['revenue'] as double), cs.primary),
                const SizedBox(width: 8),
                _MiniStat('Cost', Formatters.currency(data['cost'] as double), cs.error),
                const SizedBox(width: 8),
                _MiniStat('Profit', Formatters.currency(data['profit'] as double), cs.secondary),
              ],
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox(),
          ),
          const SizedBox(height: 16),

          // Export button
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.download, size: 16),
              label: const Text('Export CSV'),
              onPressed: () async {
                final dir = await getTemporaryDirectory();
                final path = p.join(dir.path, 'daily_summary.csv');
                await ref.read(exportRepositoryProvider).exportDailySummary(path, from, to);
                await Share.shareXFiles([XFile(path)]);
              },
            ),
          ),

          // Day by day
          Text('Day by Day', style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.bold, color: cs.onSurface)),
          const SizedBox(height: 8),
          salesAsync.when(
            data: (rows) {
              if (rows.isEmpty) return const Text('No sales in this period');
              return Column(
                children: rows.map((r) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(Formatters.displayDate(r['date'] as String)),
                      Text(Formatters.currency((r['revenue'] as num).toDouble()),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                )).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
    );
  }
}

class _ProfitPerProductTab extends StatelessWidget {
  final String from, to;
  final WidgetRef ref;
  const _ProfitPerProductTab({required this.from, required this.to, required this.ref});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dataAsync = ref.watch(profitPerProductProvider((from, to)));

    return dataAsync.when(
      data: (rows) {
        if (rows.isEmpty) {
          return const EmptyState(icon: Icons.bar_chart_outlined, title: 'No data for this period');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.download, size: 16),
                  label: const Text('Export CSV'),
                  onPressed: () async {
                    final dir = await getTemporaryDirectory();
                    final path = p.join(dir.path, 'profit_per_product.csv');
                    await ref.read(exportRepositoryProvider).exportProfitPerProduct(path, from, to);
                    await Share.shareXFiles([XFile(path)]);
                  },
                ),
              );
            }
            final r = rows[index - 1];
            final revenue = (r['revenue'] as num).toDouble();
            final qtySold = (r['qty_sold_base'] as num).toDouble();
            final costPerBase = (r['cost_per_base'] as num?)?.toDouble() ?? 0;
            final cost = qtySold * costPerBase;
            final profit = revenue - cost;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Revenue', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                      Text(Formatters.currency(revenue), style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Est. Cost', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                      Text(Formatters.currency(cost), style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                  const Divider(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Profit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(Formatters.currency(profit),
                        style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold,
                          color: profit >= 0 ? cs.secondary : cs.error)),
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
    );
  }
}

class _LowStockTab extends StatelessWidget {
  final WidgetRef ref;
  const _LowStockTab({required this.ref});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dataAsync = ref.watch(lowStockItemsProvider);

    return dataAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return const EmptyState(icon: Icons.check_circle_outline, title: 'All stock levels are healthy');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.download, size: 16),
                  label: const Text('Export CSV'),
                  onPressed: () async {
                    final dir = await getTemporaryDirectory();
                    final path = p.join(dir.path, 'low_stock.csv');
                    await ref.read(exportRepositoryProvider).exportLowStock(path);
                    await Share.shareXFiles([XFile(path)]);
                  },
                ),
              );
            }
            final row = items[index - 1];
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkLowStockBg : AppColors.lightLowStockBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 20,
                    color: isDark ? AppColors.darkLowStockFg : AppColors.lightLowStockFg),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          '${Formatters.quantity((row['quantity_base'] as num).toDouble())} ${row['base_unit']} '
                          '/ ${Formatters.quantity((row['low_stock_threshold'] as num).toDouble())} threshold',
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _PurchaseHistoryTab extends StatelessWidget {
  final WidgetRef ref;
  const _PurchaseHistoryTab({required this.ref});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dataAsync = ref.watch(purchaseHistorySummaryProvider);

    return dataAsync.when(
      data: (rows) {
        if (rows.isEmpty) {
          return const EmptyState(icon: Icons.shopping_cart_outlined, title: 'No purchases');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length,
          itemBuilder: (context, index) {
            final r = rows[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Formatters.displayDate(r['date'] as String),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${r['item_count']} items',
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        if ((r['notes'] as String?)?.isNotEmpty == true)
                          Text(r['notes'] as String,
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Text(Formatters.currency((r['total'] as num).toDouble()),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Container(width: 24, height: 3, decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
