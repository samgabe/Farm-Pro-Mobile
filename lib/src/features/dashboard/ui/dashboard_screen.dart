import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/components.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';
import 'package:farmpro_mobile/src/features/dashboard/state/dashboard_controller.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final state = ref.watch(dashboardControllerProvider);

    return AppScaffold(
      title: 'Farm Overview - ${auth.user?.role ?? ''}',
      activePath: '/dashboard',
      userRole: ref.watch(authControllerProvider).user?.role ?? '',
      onRefresh: () => ref.read(dashboardControllerProvider.notifier).load(),
      onLogout: () => ref.read(authControllerProvider.notifier).logout(),
      child: state.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () =>
                  ref.read(dashboardControllerProvider.notifier).load(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Welcome, ${auth.user?.name ?? 'User'}',
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.green),
                  ),
                  const SizedBox(height: 4),
                  Text(DateFormat.yMMMMEEEEd().format(DateTime.now()),
                      style: const TextStyle(color: AppTheme.muted)),
                  const SizedBox(height: 14),
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppErrorBanner(
                        message: state.error!,
                        onRetry: () => ref
                            .read(dashboardControllerProvider.notifier)
                            .load(),
                      ),
                    ),
                  _StatsGrid(state: state),
                  const SizedBox(height: 16),
                  const SectionHeader(
                    title: 'Operational Insights',
                    subtitle:
                        'Signals from animals, breeding, feeding and finance',
                  ),
                  const SizedBox(height: 8),
                  if (state.insights.isEmpty)
                    const EmptyState(
                      title: 'No insights yet',
                      subtitle:
                          'Add more records to unlock optimization suggestions.',
                      icon: Icons.insights_outlined,
                    ),
                  if (state.summary != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Key Drivers',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            MiniBarChart(
                              labels: const ['Animals', 'Sick', 'Vaccines'],
                              values: [
                                (state.summary?.totalAnimals ?? 0).toDouble(),
                                (state.summary?.sickAnimals ?? 0).toDouble(),
                                (state.summary?.upcomingVaccinations ?? 0)
                                    .toDouble(),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ...state.insights.take(5).map((item) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.category.toUpperCase(),
                                style: const TextStyle(
                                    fontSize: 11, color: AppTheme.muted)),
                            const SizedBox(height: 3),
                            Text(item.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(item.detail),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  const SectionHeader(
                    title: 'Ration Insights',
                    subtitle: 'ML and production snapshots',
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: state.rationInsightSummary == null
                          ? const EmptyState(
                              title: 'ML data unavailable',
                              subtitle:
                                  'Train the model or add records to see recommendations.',
                              icon: Icons.auto_awesome_outlined,
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    'Weeks analyzed: ${state.rationInsightSummary?['weeks'] ?? 0}'),
                                Text(
                                    'Feed cost: ${_formatKes(state.rationInsightSummary?['total_feed_cost'])}'),
                                Text(
                                    'Total value: ${_formatKes(state.rationInsightSummary?['total_value'])}'),
                                Text(
                                    'Milk output: ${_formatNum(state.rationInsightSummary?['total_milk'])} L'),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  static String _formatKes(Object? raw) {
    final value = (raw is num)
        ? raw.toDouble()
        : double.tryParse(raw?.toString() ?? '') ?? 0;
    return NumberFormat.currency(
            locale: 'en_KE', symbol: 'Ksh ', decimalDigits: 0)
        .format(value);
  }

  static String _formatNum(Object? raw) {
    final value = (raw is num)
        ? raw.toDouble()
        : double.tryParse(raw?.toString() ?? '') ?? 0;
    return NumberFormat.decimalPattern().format(value);
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.state});
  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final s = state.summary;
    final cards = <(String, String)>[
      ('Total Animals', '${s?.totalAnimals ?? 0}'),
      ('Sick Animals', '${s?.sickAnimals ?? 0}'),
      ('Upcoming Vaccines', '${s?.upcomingVaccinations ?? 0}'),
      ('Gross Revenue', DashboardScreen._formatKes(s?.monthlyGrossRevenue)),
      ('VAT Collected', DashboardScreen._formatKes(s?.monthlyVatCollected)),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: cards.map((item) {
        return ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 160, maxWidth: 220),
          child: StatCard(
            label: item.$1,
            value: item.$2,
          ),
        );
      }).toList(),
    );
  }
}
