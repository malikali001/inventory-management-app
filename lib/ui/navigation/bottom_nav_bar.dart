import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BottomNavShell extends StatelessWidget {
  final Widget child;
  const BottomNavShell({super.key, required this.child});

  static const _tabs = [
    (path: '/dashboard', icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Dashboard'),
    (path: '/products', icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2, label: 'Products'),
    (path: '/purchase', icon: Icons.shopping_cart_outlined, activeIcon: Icons.shopping_cart, label: 'Purchase'),
    (path: '/sales', icon: Icons.point_of_sale_outlined, activeIcon: Icons.point_of_sale, label: 'Sales'),
    (path: '/more', icon: Icons.more_horiz_outlined, activeIcon: Icons.more_horiz, label: 'More'),
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/products')) return 1;
    if (location.startsWith('/purchase')) return 2;
    if (location.startsWith('/sales')) return 3;
    // Inventory, reports, settings, guide → More tab
    if (location.startsWith('/inventory') ||
        location.startsWith('/reports') ||
        location.startsWith('/settings') ||
        location.startsWith('/guide')) return 4;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    if (index == 4) {
      _showMoreMenu(context);
      return;
    }
    context.go(_tabs[index].path);
  }

  void _showMoreMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.warehouse_outlined),
              title: const Text('Inventory'),
              onTap: () { Navigator.pop(ctx); context.go('/inventory'); },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart_outlined),
              title: const Text('Reports'),
              onTap: () { Navigator.pop(ctx); context.go('/reports'); },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('User Guide'),
              onTap: () { Navigator.pop(ctx); context.push('/guide'); },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () { Navigator.pop(ctx); context.go('/settings'); },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final index = _currentIndex(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => _onTap(context, i),
        destinations: _tabs.map((t) => NavigationDestination(
          icon: Icon(t.icon),
          selectedIcon: Icon(t.activeIcon),
          label: t.label,
        )).toList(),
      ),
    );
  }
}
