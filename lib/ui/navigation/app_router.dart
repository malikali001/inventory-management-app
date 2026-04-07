import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:inventory_management/ui/navigation/bottom_nav_bar.dart';
import 'package:inventory_management/ui/screens/dashboard/dashboard_screen.dart';
import 'package:inventory_management/ui/screens/products/products_screen.dart';
import 'package:inventory_management/ui/screens/products/product_detail_screen.dart';
import 'package:inventory_management/ui/screens/purchase/purchase_screen.dart';
import 'package:inventory_management/ui/screens/purchase/purchase_history_screen.dart';
import 'package:inventory_management/ui/screens/sales/sales_screen.dart';
import 'package:inventory_management/ui/screens/sales/sales_history_screen.dart';
import 'package:inventory_management/ui/screens/inventory/inventory_screen.dart';
import 'package:inventory_management/ui/screens/reports/reports_screen.dart';
import 'package:inventory_management/ui/screens/guide/guide_screen.dart';
import 'package:inventory_management/ui/screens/settings/settings_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/dashboard',
    routes: [
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => BottomNavShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/products',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ProductsScreen(),
            ),
          ),
          GoRoute(
            path: '/purchase',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PurchaseScreen(),
            ),
          ),
          GoRoute(
            path: '/sales',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SalesScreen(),
            ),
          ),
          GoRoute(
            path: '/inventory',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: InventoryScreen(),
            ),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReportsScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
      // Full-screen routes (outside shell)
      GoRoute(
        path: '/products/add',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ProductDetailScreen(),
      ),
      GoRoute(
        path: '/products/edit/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return ProductDetailScreen(productId: id);
        },
      ),
      GoRoute(
        path: '/purchase/history',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PurchaseHistoryScreen(),
      ),
      GoRoute(
        path: '/sales/history',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SalesHistoryScreen(),
      ),
      GoRoute(
        path: '/guide',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const GuideScreen(),
      ),
    ],
  );
});
