import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/components.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';
import 'package:farmpro_mobile/src/features/dashboard/state/dashboard_controller.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardControllerProvider);
    return AppScaffold(
      title: 'Insights & Optimization',
      activePath: '/insights',
      userRole: ref.watch(authControllerProvider).user?.role ?? '',
      onRefresh: () => ref.read(dashboardControllerProvider.notifier).load(),
      onLogout: () => ref.read(authControllerProvider.notifier).logout(),
      child: state.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionHeader(
                  title: 'Insights & Optimization',
                  subtitle:
                      'Farm management insights for cost, health, breeding, and output optimization.',
                ),
                const SizedBox(height: 12),
                if (state.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppErrorBanner(
                      message: state.error!,
                      onRetry: () =>
                          ref.read(dashboardControllerProvider.notifier).load(),
                    ),
                  ),
                if (state.insights.isEmpty)
                  const EmptyState(
                    title: 'No insights available',
                    subtitle:
                        'Collect records in all modules to generate insights.',
                    icon: Icons.insights_outlined,
                  ),
                ...state.insights.map((item) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.category.toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 11, color: AppTheme.muted)),
                          const SizedBox(height: 4),
                          Text(item.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(item.detail),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
