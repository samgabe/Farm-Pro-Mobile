import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';

class SearchItem {
  const SearchItem({
    required this.title,
    required this.path,
    required this.keyName,
    required this.icon,
  });

  final String title;
  final String path;
  final String keyName;
  final IconData icon;
}

const searchItems = <SearchItem>[
  SearchItem(
      title: 'Dashboard',
      path: '/dashboard',
      keyName: 'dashboard',
      icon: Icons.dashboard_outlined),
  SearchItem(
      title: 'Insights',
      path: '/insights',
      keyName: 'insights',
      icon: Icons.insights_outlined),
  SearchItem(
      title: 'Animals',
      path: '/animals',
      keyName: 'animals',
      icon: Icons.pets_outlined),
  SearchItem(
      title: 'Health',
      path: '/health',
      keyName: 'health',
      icon: Icons.health_and_safety_outlined),
  SearchItem(
      title: 'Breeding',
      path: '/breeding',
      keyName: 'breeding',
      icon: Icons.eco_outlined),
  SearchItem(
      title: 'Production',
      path: '/production',
      keyName: 'production',
      icon: Icons.precision_manufacturing_outlined),
  SearchItem(
      title: 'Feeding',
      path: '/feeding',
      keyName: 'feeding',
      icon: Icons.restaurant_outlined),
  SearchItem(
      title: 'Expenses',
      path: '/expenses',
      keyName: 'expenses',
      icon: Icons.account_balance_wallet_outlined),
  SearchItem(
      title: 'Sales',
      path: '/sales',
      keyName: 'sales',
      icon: Icons.point_of_sale_outlined),
  SearchItem(
      title: 'Reports',
      path: '/reports',
      keyName: 'reports',
      icon: Icons.summarize_outlined),
  SearchItem(
      title: 'Users',
      path: '/users',
      keyName: 'users',
      icon: Icons.group_outlined),
];

class GlobalSearchDelegate extends SearchDelegate<void> {
  GlobalSearchDelegate({required this.userRole});

  final String userRole;

  @override
  String get searchFieldLabel => 'Search feature...';

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          onPressed: () => query = '',
          icon: const Icon(Icons.close),
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      onPressed: () => close(context, null),
      icon: const Icon(Icons.arrow_back),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _build(context);

  @override
  Widget buildSuggestions(BuildContext context) => _build(context);

  Widget _build(BuildContext context) {
    final allowed = searchItems
        .where((item) => hasRouteAccess(userRole, item.keyName))
        .toList(growable: false);
    final q = query.trim().toLowerCase();
    final items = q.isEmpty
        ? allowed
        : allowed
            .where((item) => item.title.toLowerCase().contains(q))
            .toList(growable: false);

    if (items.isEmpty) {
      return const Center(child: Text('No matching features.'));
    }
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return ListTile(
          leading: Icon(item.icon),
          title: Text(item.title),
          onTap: () {
            close(context, null);
            context.go(item.path);
          },
        );
      },
    );
  }
}
