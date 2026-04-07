import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:inventory_management/providers/database_provider.dart';
import 'package:inventory_management/providers/product_provider.dart';
import 'package:inventory_management/providers/report_provider.dart';
import 'package:inventory_management/providers/inventory_provider.dart';
import 'package:inventory_management/ui/common/stat_card.dart';
import 'package:inventory_management/ui/theme/colors.dart';
import 'package:inventory_management/utils/formatters.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final today = Formatters.dateForDb(DateTime.now());
    final thirtyDaysAgo = Formatters.dateForDb(
      DateTime.now().subtract(const Duration(days: 30)),
    );

    final dailySummary = ref.watch(dailySummaryProvider((today, today)));
    final monthlySummary = ref.watch(dailySummaryProvider((thirtyDaysAgo, today)));
    final lowStockItems = ref.watch(lowStockItemsProvider);
    final inventoryValue = ref.watch(inventoryValueProvider);
    final salesByDate = ref.watch(salesByDateProvider((thirtyDaysAgo, today)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dailySummaryProvider);
          ref.invalidate(lowStockItemsProvider);
          ref.invalidate(inventoryValueProvider);
          ref.invalidate(salesByDateProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stat cards
              SizedBox(
                height: 120,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    dailySummary.when(
                      data: (data) => StatCard(
                        label: "Today's Revenue",
                        value: Formatters.currency(data['revenue'] as double),
                        accentColor: cs.primary,
                        icon: Icons.trending_up,
                      ),
                      loading: () => const StatCard(
                        label: "Today's Revenue", value: '...',
                        accentColor: Colors.blue,
                      ),
                      error: (_, __) => const StatCard(
                        label: "Today's Revenue", value: '--',
                        accentColor: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    dailySummary.when(
                      data: (data) => StatCard(
                        label: "Today's Profit",
                        value: Formatters.currency(data['profit'] as double),
                        accentColor: cs.secondary,
                        icon: Icons.account_balance_wallet,
                      ),
                      loading: () => const StatCard(
                        label: "Today's Profit", value: '...',
                        accentColor: Colors.teal,
                      ),
                      error: (_, __) => const StatCard(
                        label: "Today's Profit", value: '--',
                        accentColor: Colors.teal,
                      ),
                    ),
                    const SizedBox(width: 12),
                    inventoryValue.when(
                      data: (data) => StatCard(
                        label: 'Inventory Value',
                        value: Formatters.currency(data['total_value'] as double),
                        accentColor: cs.tertiary ?? Colors.purple,
                        icon: Icons.warehouse,
                      ),
                      loading: () => const StatCard(
                        label: 'Inventory Value', value: '...',
                        accentColor: Colors.purple,
                      ),
                      error: (_, __) => const StatCard(
                        label: 'Inventory Value', value: '--',
                        accentColor: Colors.purple,
                      ),
                    ),
                    const SizedBox(width: 12),
                    monthlySummary.when(
                      data: (data) => StatCard(
                        label: '30-Day Revenue',
                        value: Formatters.currency(data['revenue'] as double),
                        accentColor: cs.error,
                        icon: Icons.calendar_month,
                      ),
                      loading: () => const StatCard(
                        label: '30-Day Revenue', value: '...',
                        accentColor: Colors.red,
                      ),
                      error: (_, __) => const StatCard(
                        label: '30-Day Revenue', value: '--',
                        accentColor: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Revenue chart
              Text('Revenue (Last 30 Days)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface)),
              const SizedBox(height: 12),
              salesByDate.when(
                data: (data) {
                  if (data.isEmpty) {
                    return Container(
                      height: 200,
                      alignment: Alignment.center,
                      child: Text('No sales data yet', style: TextStyle(color: cs.onSurfaceVariant)),
                    );
                  }
                  final spots = data.reversed.toList().asMap().entries.map((e) {
                    return FlSpot(e.key.toDouble(), (e.value['revenue'] as num).toDouble());
                  }).toList();
                  return Container(
                    height: 200,
                    padding: const EdgeInsets.only(right: 16, top: 8),
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: cs.outline.withValues(alpha: 0.2),
                            strokeWidth: 1,
                          ),
                        ),
                        titlesData: const FlTitlesData(
                          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: spots,
                            isCurved: true,
                            color: cs.primary,
                            barWidth: 2,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: cs.primary.withValues(alpha: 0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox(height: 200, child: Center(child: CircularProgressIndicator())),
                error: (_, __) => const SizedBox(height: 200),
              ),
              const SizedBox(height: 24),

              // Low stock alerts
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Low Stock Alerts',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface)),
                  TextButton(
                    onPressed: () => context.go('/inventory'),
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              lowStockItems.when(
                data: (items) {
                  if (items.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text('All stock levels are healthy',
                          style: TextStyle(color: cs.onSurfaceVariant)),
                      ),
                    );
                  }
                  return Column(
                    children: items.take(5).map((item) {
                      final isDark = Theme.of(context).brightness == Brightness.dark;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                                  Text(item['name'] as String,
                                    style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                                  Text(
                                    '${Formatters.quantity((item['quantity_base'] as num).toDouble())} ${item['base_unit']} '
                                    '(threshold: ${Formatters.quantity((item['low_stock_threshold'] as num).toDouble())})',
                                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const SizedBox(),
              ),
              const SizedBox(height: 24),

              // Quick actions
              Text('Quick Actions',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.add_shopping_cart,
                      label: 'New Purchase',
                      color: cs.primary,
                      onTap: () => context.go('/purchase'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.point_of_sale,
                      label: 'New Sale',
                      color: cs.secondary,
                      onTap: () => context.go('/sales'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.add_box_outlined,
                      label: 'Add Product',
                      color: cs.tertiary ?? Colors.purple,
                      onTap: () => context.push('/products/add'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
