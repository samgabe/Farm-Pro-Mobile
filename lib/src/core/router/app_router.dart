import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';
import 'package:farmpro_mobile/src/features/auth/ui/onboarding_screen.dart';
import 'package:farmpro_mobile/src/features/auth/ui/login_screen.dart';
import 'package:farmpro_mobile/src/features/auth/ui/register_screen.dart';
import 'package:farmpro_mobile/src/features/animals/ui/animals_screen.dart';
import 'package:farmpro_mobile/src/features/breeding/ui/breeding_screen.dart';
import 'package:farmpro_mobile/src/features/dashboard/ui/dashboard_screen.dart';
import 'package:farmpro_mobile/src/features/dashboard/ui/insights_screen.dart';
import 'package:farmpro_mobile/src/features/expenses/ui/expenses_screen.dart';
import 'package:farmpro_mobile/src/features/feeding/ui/feeding_screen.dart';
import 'package:farmpro_mobile/src/features/health/ui/health_screen.dart';
import 'package:farmpro_mobile/src/features/production/ui/production_screen.dart';
import 'package:farmpro_mobile/src/features/reports/ui/reports_screen.dart';
import 'package:farmpro_mobile/src/features/sales/ui/sales_screen.dart';
import 'package:farmpro_mobile/src/features/users/ui/users_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authControllerProvider);

  GoRoute route(String path, Widget child) {
    return GoRoute(
      path: path,
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: child,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved =
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position:
                  Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)
                      .animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  return GoRouter(
    initialLocation: '/onboarding',
    routes: <GoRoute>[
      route('/onboarding', const OnboardingScreen()),
      route('/login', const LoginScreen()),
      route('/register', const RegisterScreen()),
      route('/dashboard', const DashboardScreen()),
      route('/insights', const InsightsScreen()),
      route('/animals', const AnimalsScreen()),
      route('/health', const HealthScreen()),
      route('/breeding', const BreedingScreen()),
      route('/production', const ProductionScreen()),
      route('/feeding', const FeedingScreen()),
      route('/expenses', const ExpensesScreen()),
      route('/sales', const SalesScreen()),
      route('/reports', const ReportsScreen()),
      route('/users', const UsersScreen()),
    ],
    redirect: (context, state) {
      if (!authState.ready) return null;
      final loggedIn = authState.isAuthenticated;
      final onAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/onboarding';

      if (!loggedIn && !onAuthRoute) return '/onboarding';
      if (loggedIn && onAuthRoute) return '/dashboard';
      if (loggedIn) {
        final role = authState.user?.role ?? '';
        final key = state.matchedLocation.replaceFirst('/', '');
        if (key.isNotEmpty && !hasRouteAccess(role, key)) {
          return '/dashboard';
        }
      }
      return null;
    },
  );
});
