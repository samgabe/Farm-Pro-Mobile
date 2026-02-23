import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';
import 'package:farmpro_mobile/src/features/dashboard/data/dashboard_repository.dart';
import 'package:farmpro_mobile/src/features/dashboard/model/dashboard_models.dart';

class DashboardState {
  const DashboardState({
    this.loading = true,
    this.error,
    this.summary,
    this.insights = const [],
    this.rationInsightSummary,
  });

  final bool loading;
  final String? error;
  final DashboardSummary? summary;
  final List<InsightItem> insights;
  final Map<String, dynamic>? rationInsightSummary;

  DashboardState copyWith({
    bool? loading,
    String? error,
    DashboardSummary? summary,
    List<InsightItem>? insights,
    Map<String, dynamic>? rationInsightSummary,
  }) {
    return DashboardState(
      loading: loading ?? this.loading,
      error: error,
      summary: summary ?? this.summary,
      insights: insights ?? this.insights,
      rationInsightSummary: rationInsightSummary ?? this.rationInsightSummary,
    );
  }
}

final dashboardControllerProvider =
    StateNotifierProvider.autoDispose<DashboardController, DashboardState>(
        (ref) {
  final repo = ref.watch(dashboardRepositoryProvider);
  return DashboardController(ref, repo)..load();
});

class DashboardController extends StateNotifier<DashboardState> {
  DashboardController(this._ref, this._repo) : super(const DashboardState());

  final Ref _ref;
  final DashboardRepository _repo;

  Future<void> load() async {
    final token = _ref.read(authControllerProvider).token;
    if (token == null || token.isEmpty) {
      state = const DashboardState(loading: false, error: 'No session token.');
      return;
    }

    state = state.copyWith(loading: true, error: null);
    try {
      final summary = await _repo.fetchSummary(token: token);
      final insights = await _repo.fetchInsights(token: token);

      Map<String, dynamic>? rationSummary;
      try {
        final ml = await _repo.fetchRationInsights(token: token);
        rationSummary = (ml['summary'] as Map?)?.cast<String, dynamic>();
      } catch (_) {
        rationSummary = null;
      }

      state = DashboardState(
        loading: false,
        summary: summary,
        insights: insights,
        rationInsightSummary: rationSummary,
      );
    } catch (e) {
      state = DashboardState(
          loading: false, error: e.toString().replaceFirst('Exception: ', ''));
    }
  }
}
