import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_status.dart';
import 'package:farmpro_mobile/src/core/offline/offline_sync.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/global_search.dart';

class _NavItem {
  const _NavItem({
    required this.label,
    required this.path,
    required this.icon,
    required this.section,
  });

  final String label;
  final String path;
  final IconData icon;
  final String section;
}

class AppScaffold extends ConsumerWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.child,
    required this.activePath,
    required this.onLogout,
    this.onRefresh,
    this.userRole = '',
  });

  final String title;
  final Widget child;
  final String activePath;
  final VoidCallback onLogout;
  final VoidCallback? onRefresh;
  final String userRole;

  static const navItems = <_NavItem>[
    _NavItem(
        label: 'Dashboard',
        path: '/dashboard',
        icon: Icons.dashboard_outlined,
        section: 'Overview'),
    _NavItem(
        label: 'Insights',
        path: '/insights',
        icon: Icons.insights_outlined,
        section: 'Overview'),
    _NavItem(
        label: 'Animals',
        path: '/animals',
        icon: Icons.pets_outlined,
        section: 'Operations'),
    _NavItem(
        label: 'Health',
        path: '/health',
        icon: Icons.health_and_safety_outlined,
        section: 'Operations'),
    _NavItem(
        label: 'Breeding',
        path: '/breeding',
        icon: Icons.eco_outlined,
        section: 'Operations'),
    _NavItem(
        label: 'Production',
        path: '/production',
        icon: Icons.precision_manufacturing_outlined,
        section: 'Operations'),
    _NavItem(
        label: 'Feeding',
        path: '/feeding',
        icon: Icons.restaurant_outlined,
        section: 'Operations'),
    _NavItem(
        label: 'Expenses',
        path: '/expenses',
        icon: Icons.account_balance_wallet_outlined,
        section: 'Business'),
    _NavItem(
        label: 'Sales',
        path: '/sales',
        icon: Icons.point_of_sale_outlined,
        section: 'Business'),
    _NavItem(
        label: 'Reports',
        path: '/reports',
        icon: Icons.summarize_outlined,
        section: 'Business'),
    _NavItem(
        label: 'Users',
        path: '/users',
        icon: Icons.group_outlined,
        section: 'Admin'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(offlineSyncProvider);
    final apiStatus = ref.watch(apiReachableProvider);
    final grouped = <String, List<_NavItem>>{};
    for (final item in navItems) {
      if (userRole.isEmpty ||
          hasRouteAccess(userRole, item.path.replaceFirst('/', ''))) {
        grouped.putIfAbsent(item.section, () => <_NavItem>[]).add(item);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            onPressed: () => ref.read(apiReachableProvider.notifier).check(),
            tooltip: 'API status',
            icon: Icon(
              switch (apiStatus.valueOrNull) {
                true => Icons.cloud_done_outlined,
                false => Icons.cloud_off_outlined,
                null => Icons.cloud_queue_outlined,
              },
              color: switch (apiStatus.valueOrNull) {
                true => Colors.green.shade700,
                false => AppTheme.danger,
                null => AppTheme.muted,
              },
            ),
          ),
          IconButton(
            onPressed: () => showSearch<void>(
                context: context,
                delegate: GlobalSearchDelegate(userRole: userRole)),
            icon: const Icon(Icons.search),
            tooltip: 'Search',
          ),
          if (syncState.pendingCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Badge.count(
                count: syncState.pendingCount,
                child: const Icon(Icons.sync_problem_outlined),
              ),
            ),
          if (onRefresh != null)
            IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: onLogout, icon: const Icon(Icons.logout)),
        ],
      ),
      drawer: Drawer(
        width: 274,
        backgroundColor: AppTheme.panel,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.green,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(14),
                child: const Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      child: Image(
                        image: AssetImage('assets/logo.png'),
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FarmPro',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Smart Farm OS',
                            style: TextStyle(
                                color: Color(0xFFE5F0E1),
                                fontSize: 12,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              ...grouped.entries.map((entry) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                      child: Text(
                        entry.key,
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    ...entry.value.map((item) {
                      final selected = activePath == item.path;
                      return ListTile(
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -2),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        selected: selected,
                        selectedTileColor: const Color(0xFFE4EFDF),
                        leading: Icon(item.icon,
                            color: selected ? AppTheme.green : AppTheme.muted,
                            size: 20),
                        title: Text(
                          item.label,
                          style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppTheme.green
                                : const Color(0xFF2F2D28),
                          ),
                        ),
                        onTap: () {
                          Navigator.of(context).pop();
                          if (!selected) context.go(item.path);
                        },
                      );
                    }),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF7F4EC), Color(0xFFF0E9DA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: TweenAnimationBuilder<double>(
            key: ValueKey(activePath),
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            child: child,
            builder: (context, value, page) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, (1 - value) * 10),
                  child: page,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
