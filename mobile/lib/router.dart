import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'state/auth_state.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/market_screen.dart';
import 'screens/portfolio_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/betting_screen.dart';
import 'screens/company_screen.dart';
import 'widgets/app_shell.dart';

GoRouter buildRouter(AuthState auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      // Don't redirect while the session is still being restored.
      if (auth.loading) return null;

      final loggingIn =
          state.matchedLocation == '/login' || state.matchedLocation == '/register';

      if (!auth.isLoggedIn) return loggingIn ? null : '/login';
      if (loggingIn) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/company/:ticker',
        builder: (_, state) =>
            CompanyScreen(ticker: state.pathParameters['ticker']!.toUpperCase()),
      ),
      // Bottom-nav shell with preserved tab state.
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const MarketScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/portfolio', builder: (_, _) => const PortfolioScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/leaderboard', builder: (_, _) => const LeaderboardScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/betting', builder: (_, _) => const BettingScreen())],
          ),
        ],
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(child: Text('Route not found: ${state.uri}')),
    ),
  );
}
