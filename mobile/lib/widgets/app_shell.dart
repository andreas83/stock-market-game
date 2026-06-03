import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../state/market_state.dart';
import '../theme.dart';

/// Scaffold hosting the bottom navigation bar for the four main tabs.
class AppShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const AppShell({super.key, required this.shell});

  @override
  Widget build(BuildContext context) {
    final connected = context.select<MarketState, bool>((m) => m.connected);

    return Scaffold(
      body: shell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          backgroundColor: AppColors.elevated,
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(
            i,
            initialLocation: i == shell.currentIndex,
          ),
          destinations: [
            NavigationDestination(
              icon: _LiveIcon(Icons.show_chart, connected: connected),
              label: 'Market',
            ),
            const NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'Portfolio',
            ),
            const NavigationDestination(
              icon: Icon(Icons.leaderboard_outlined),
              selectedIcon: Icon(Icons.leaderboard),
              label: 'Ranks',
            ),
            const NavigationDestination(
              icon: Icon(Icons.casino_outlined),
              selectedIcon: Icon(Icons.casino),
              label: 'Betting',
            ),
          ],
        ),
      ),
    );
  }
}

/// The market icon with a small "live" dot indicating socket connectivity.
class _LiveIcon extends StatelessWidget {
  final IconData icon;
  final bool connected;
  const _LiveIcon(this.icon, {required this.connected});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        Positioned(
          right: -3,
          top: -2,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: connected ? AppColors.up : AppColors.textFaint,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}
