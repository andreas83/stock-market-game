import 'package:flutter/material.dart';

import '../theme.dart';

/// Betting tab — a placeholder for the upcoming events-betting feature.
/// The backend already exposes /api/betting/markets (stub); the on-device UI
/// and the external event-ingestion service land in a later milestone.
class BettingScreen extends StatelessWidget {
  const BettingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Betting', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.up.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text('Coming soon',
                        style: TextStyle(
                            color: AppColors.up, fontWeight: FontWeight.w600, fontSize: 12)),
                  ),
                  const SizedBox(height: 16),
                  const Text('Bet on current events with your game cash',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  const Text(
                    'Soon you’ll be able to stake play money on casual yes/no markets generated '
                    'automatically from real-world current events — questions like '
                    '“Will ACME close up today?”. Markets settle and pay out winners.',
                    style: TextStyle(color: AppColors.textDim, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'The data model and API are already in place; the event feed and resolver '
                    'arrive in a future update.',
                    style: TextStyle(color: AppColors.textFaint, fontSize: 13, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ...List.generate(3, (i) => _SkeletonMarket(index: i)),
        ],
      ),
    );
  }
}

class _SkeletonMarket extends StatelessWidget {
  final int index;
  const _SkeletonMarket({required this.index});

  static const _samples = [
    'Will BYTE close above \$160 today?',
    'Will NOVA outperform the market this week?',
    'Will any stock move more than 5% in the next hour?',
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: 0.55,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('EVENT', style: TextStyle(color: AppColors.textFaint, fontSize: 11)),
              const SizedBox(height: 4),
              Text(_samples[index], style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Row(children: [
                _disabledChip('Yes'),
                const SizedBox(width: 8),
                _disabledChip('No'),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _disabledChip(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.elevated2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(label, style: const TextStyle(color: AppColors.textDim)),
      );
}
