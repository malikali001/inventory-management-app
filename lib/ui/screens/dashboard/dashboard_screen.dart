import 'dart:math';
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
import 'package:intl/intl.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final today = Formatters.dateForDb(DateTime.now());
    final sevenDaysAgo = Formatters.dateForDb(
      DateTime.now().subtract(const Duration(days: 6)),
    );
    final thirtyDaysAgo = Formatters.dateForDb(
      DateTime.now().subtract(const Duration(days: 29)),
    );

    final dailySummary = ref.watch(dailySummaryProvider((today, today)));
    final lowStockItems = ref.watch(lowStockItemsProvider);
    final inventoryValue = ref.watch(inventoryValueProvider);
    final salesByDate = ref.watch(salesByDateProvider((sevenDaysAgo, today)));
    final profitPerProduct = ref.watch(profitPerProductProvider((thirtyDaysAgo, today)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                DateFormat('dd MMMM yyyy').format(DateTime.now()),
                style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dailySummaryProvider);
          ref.invalidate(lowStockItemsProvider);
          ref.invalidate(inventoryValueProvider);
          ref.invalidate(salesByDateProvider);
          ref.invalidate(profitPerProductProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 5 Stat cards (matching desktop) ──
              SizedBox(
                height: 120,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    dailySummary.when(
                      data: (d) => StatCard(
                        label: "Today's Revenue",
                        value: Formatters.currency(d['revenue'] as double),
                        accentColor: isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal,
                        icon: Icons.trending_up,
                      ),
                      loading: () => StatCard(label: "Today's Revenue", value: '...', accentColor: cs.secondary),
                      error: (_, __) => StatCard(label: "Today's Revenue", value: '--', accentColor: cs.secondary),
                    ),
                    const SizedBox(width: 12),
                    dailySummary.when(
                      data: (d) => StatCard(
                        label: "Today's Purchases",
                        value: Formatters.currency(d['cost'] as double),
                        accentColor: cs.primary,
                        icon: Icons.shopping_cart,
                      ),
                      loading: () => StatCard(label: "Today's Purchases", value: '...', accentColor: cs.primary),
                      error: (_, __) => StatCard(label: "Today's Purchases", value: '--', accentColor: cs.primary),
                    ),
                    const SizedBox(width: 12),
                    dailySummary.when(
                      data: (d) {
                        final profit = d['profit'] as double;
                        return StatCard(
                          label: "Today's Gross Profit",
                          value: Formatters.currency(profit),
                          accentColor: profit >= 0
                              ? (isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal)
                              : cs.error,
                          icon: Icons.diamond_outlined,
                        );
                      },
                      loading: () => StatCard(label: "Today's Gross Profit", value: '...', accentColor: cs.tertiary ?? Colors.purple),
                      error: (_, __) => StatCard(label: "Today's Gross Profit", value: '--', accentColor: cs.tertiary ?? Colors.purple),
                    ),
                    const SizedBox(width: 12),
                    inventoryValue.when(
                      data: (d) => StatCard(
                        label: 'Inventory Value',
                        value: Formatters.currency(d['total_value'] as double),
                        accentColor: isDark ? AppColors.darkAccentAmber : AppColors.lightAccentAmber,
                        icon: Icons.warehouse,
                      ),
                      loading: () => StatCard(label: 'Inventory Value', value: '...', accentColor: Colors.amber),
                      error: (_, __) => StatCard(label: 'Inventory Value', value: '--', accentColor: Colors.amber),
                    ),
                    const SizedBox(width: 12),
                    lowStockItems.when(
                      data: (items) => StatCard(
                        label: 'Low Stock',
                        value: '${items.length}',
                        accentColor: cs.error,
                        icon: Icons.warning_amber_rounded,
                      ),
                      loading: () => StatCard(label: 'Low Stock', value: '...', accentColor: cs.error),
                      error: (_, __) => StatCard(label: 'Low Stock', value: '--', accentColor: cs.error),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Revenue chart (last 7 days) ──
              _SectionCard(
                title: 'Revenue — Last 7 Days',
                child: salesByDate.when(
                  data: (data) {
                    if (data.isEmpty) {
                      return SizedBox(
                        height: 180,
                        child: Center(child: Text('No sales data yet', style: TextStyle(color: cs.onSurfaceVariant))),
                      );
                    }
                    final dataMap = {for (final d in data) d['date'] as String: (d['revenue'] as num).toDouble()};
                    final now = DateTime.now();
                    final spots = List.generate(7, (i) {
                      final date = now.subtract(Duration(days: 6 - i));
                      final key = Formatters.dateForDb(date);
                      return FlSpot(i.toDouble(), dataMap[key] ?? 0);
                    });
                    return SizedBox(
                      height: 180,
                      child: LineChart(LineChartData(
                        gridData: FlGridData(
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (v) => FlLine(color: cs.outline.withValues(alpha: 0.2), strokeWidth: 1),
                        ),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(sideTitles: SideTitles(
                            showTitles: true, reservedSize: 24,
                            getTitlesWidget: (value, meta) {
                              final date = now.subtract(Duration(days: 6 - value.toInt()));
                              return Text(DateFormat('dd').format(date),
                                style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant));
                            },
                          )),
                        ),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [LineChartBarData(
                          spots: spots, isCurved: true,
                          color: isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal,
                          barWidth: 2.5,
                          dotData: FlDotData(show: true, getDotPainter: (spot, _, __, ___) =>
                            FlDotCirclePainter(radius: 3, color: isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal)),
                          belowBarData: BarAreaData(show: true,
                            color: (isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal).withValues(alpha: 0.15)),
                        )],
                      )),
                    );
                  },
                  loading: () => const SizedBox(height: 180, child: Center(child: CircularProgressIndicator())),
                  error: (_, __) => const SizedBox(height: 180),
                ),
              ),
              const SizedBox(height: 16),

              // ── Top Products by Profit (horizontal bar) ──
              _SectionCard(
                title: 'Top Products by Profit',
                child: profitPerProduct.when(
                  data: (data) {
                    if (data.isEmpty) {
                      return SizedBox(height: 180,
                        child: Center(child: Text('No sales data yet', style: TextStyle(color: cs.onSurfaceVariant))));
                    }
                    final top5 = data.take(5).toList().reversed.toList();
                    final profits = top5.map((r) {
                      final revenue = (r['revenue'] as num).toDouble();
                      final qtySold = (r['qty_sold_base'] as num).toDouble();
                      final costPerBase = (r['cost_per_base'] as num?)?.toDouble() ?? 0;
                      return revenue - (qtySold * costPerBase);
                    }).toList();
                    final names = top5.map((r) {
                      final name = r['name'] as String;
                      return name.length > 15 ? '${name.substring(0, 15)}...' : name;
                    }).toList();
                    final maxVal = profits.map((p) => p.abs()).reduce(max);

                    return SizedBox(
                      height: max(120.0, top5.length * 36.0),
                      child: BarChart(BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxVal * 1.2,
                        minY: profits.any((p) => p < 0) ? -maxVal * 0.3 : 0,
                        barTouchData: BarTouchData(enabled: false),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(sideTitles: SideTitles(
                            showTitles: true, reservedSize: 80,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= names.length) return const SizedBox();
                              return Text(names[idx], style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant));
                            },
                          )),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: FlGridData(
                          drawHorizontalLine: false,
                          getDrawingVerticalLine: (v) => FlLine(color: cs.outline.withValues(alpha: 0.2), strokeWidth: 1),
                        ),
                        borderData: FlBorderData(show: false),
                        barGroups: List.generate(profits.length, (i) => BarChartGroupData(
                          x: i,
                          barRods: [BarChartRodData(
                            toY: profits[i],
                            color: profits[i] >= 0
                                ? (isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal)
                                : cs.error,
                            width: 16,
                            borderRadius: BorderRadius.circular(4),
                          )],
                        )),
                      )),
                    );
                  },
                  loading: () => const SizedBox(height: 180, child: Center(child: CircularProgressIndicator())),
                  error: (_, __) => const SizedBox(height: 180),
                ),
              ),
              const SizedBox(height: 16),

              // ── Stock Levels (progress bars) ──
              _SectionCard(
                title: 'Stock Levels',
                child: lowStockItems.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(child: Text('All items well stocked',
                          style: TextStyle(color: isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal))),
                      );
                    }
                    return Column(
                      children: items.take(8).map((item) {
                        final threshold = (item['low_stock_threshold'] as num).toDouble();
                        final qty = (item['quantity_base'] as num).toDouble();
                        final pct = threshold > 0 ? (qty / threshold).clamp(0.0, 1.0) : 0.0;
                        final pctColor = pct <= 0.3 ? cs.error
                            : pct <= 0.7 ? (isDark ? AppColors.darkAccentAmber : AppColors.lightAccentAmber)
                            : (isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text(item['name'] as String,
                                    style: TextStyle(fontSize: 12, color: cs.onSurface),
                                    overflow: TextOverflow.ellipsis)),
                                  Text('${(pct * 100).toInt()}%',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: pctColor)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  backgroundColor: cs.surfaceContainerHigh,
                                  valueColor: AlwaysStoppedAnimation(pctColor),
                                  minHeight: 6,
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
              ),
              const SizedBox(height: 16),

              // ── Quick actions ──
              Text('Quick Actions',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _QuickAction(
                    icon: Icons.point_of_sale, label: "Enter Today's Sales",
                    color: isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal,
                    onTap: () => context.go('/sales'),
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _QuickAction(
                    icon: Icons.add_shopping_cart, label: 'Record a Purchase',
                    color: cs.primary,
                    onTap: () => context.go('/purchase'),
                  )),
                ],
              ),
              const SizedBox(height: 24),

              // ── Low stock table (all items) ──
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18,
                    color: isDark ? AppColors.darkAccentAmber : AppColors.lightAccentAmber),
                  const SizedBox(width: 8),
                  Text('Low Stock Alerts',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.darkAccentAmber : AppColors.lightAccentAmber)),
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
                      child: Center(child: Text('All items are well stocked',
                        style: TextStyle(color: isDark ? AppColors.darkAccentTeal : AppColors.lightAccentTeal))),
                    );
                  }
                  return Column(
                    children: items.map((item) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkLowStockBg : AppColors.lightLowStockBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(children: [
                          Icon(Icons.warning_amber_rounded, size: 18,
                            color: isDark ? AppColors.darkLowStockFg : AppColors.lightLowStockFg),
                          const SizedBox(width: 12),
                          Expanded(child: Text(item['name'] as String,
                            style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface))),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('${Formatters.quantity((item['quantity_base'] as num).toDouble())} ${item['base_unit']}',
                                style: TextStyle(fontSize: 12, color: isDark ? AppColors.darkLowStockFg : AppColors.lightLowStockFg,
                                  fontWeight: FontWeight.w600)),
                              Text('threshold: ${Formatters.quantity((item['low_stock_threshold'] as num).toDouble())}',
                                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                            ],
                          ),
                        ]),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const SizedBox(),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: cs.onSurface)),
          const SizedBox(height: 12),
          child,
        ],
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
    required this.icon, required this.label,
    required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
