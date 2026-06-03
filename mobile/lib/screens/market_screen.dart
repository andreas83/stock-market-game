import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/auth_state.dart';
import '../state/market_state.dart';
import '../theme.dart';
import '../utils/money.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  List<Company>? _companies;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final companies = await ApiClient.instance.companies();
      if (mounted) {
        setState(() {
          _companies = companies;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reach the server.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text('Market', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Chip(
                backgroundColor: AppColors.elevated2,
                side: const BorderSide(color: AppColors.border),
                label: Text(formatCents(user.cashCents),
                    style: kMono.copyWith(color: AppColors.up, fontWeight: FontWeight.w600)),
              ),
            ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout, size: 20),
            onPressed: () => context.read<AuthState>().logout(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return ListView(children: [
        const SizedBox(height: 80),
        Center(child: Text(_error!, style: const TextStyle(color: AppColors.down))),
        const SizedBox(height: 16),
        Center(child: OutlinedButton(onPressed: _load, child: const Text('Retry'))),
      ]);
    }
    if (_companies == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _companies!.length,
      separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
      itemBuilder: (_, i) => _MarketRow(company: _companies![i]),
    );
  }
}

class _MarketRow extends StatelessWidget {
  final Company company;
  const _MarketRow({required this.company});

  @override
  Widget build(BuildContext context) {
    // Live price overlay from the socket; fall back to the REST snapshot.
    final live = context.select<MarketState, LiveTick?>((m) => m.priceFor(company.ticker));
    final priceCents = live?.priceCents ?? company.lastPriceCents;
    final changeColor = AppColors.changeColor(company.dayChangeFraction);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: () => context.push('/company/${company.ticker}'),
      title: Row(
        children: [
          Text(company.ticker,
              style: const TextStyle(
                  color: AppColors.accent, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
          const SizedBox(width: 8),
          Expanded(
            child: Text(company.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
          ),
        ],
      ),
      subtitle: company.sector == null
          ? null
          : Text(company.sector!, style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatCents(priceCents),
              style: kMono.copyWith(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: changeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(formatPercent(company.dayChangeFraction),
                style: kMono.copyWith(color: changeColor, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
