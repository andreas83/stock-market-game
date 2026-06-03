import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/market_state.dart';
import '../theme.dart';
import '../utils/money.dart';

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  Portfolio? _portfolio;
  List<TxRecord> _txns = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        ApiClient.instance.portfolio(),
        ApiClient.instance.transactions(),
      ]);
      if (mounted) {
        setState(() {
          _portfolio = results[0] as Portfolio;
          _txns = results[1] as List<TxRecord>;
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _body(),
      ),
    );
  }

  Widget _body() {
    if (_error != null) {
      return ListView(children: [
        const SizedBox(height: 80),
        Center(child: Text(_error!, style: const TextStyle(color: AppColors.down))),
      ]);
    }
    final p = _portfolio;
    if (p == null) return const Center(child: CircularProgressIndicator());

    // Live mark-to-market using socket prices.
    final market = context.watch<MarketState>();
    int positionsValue = 0;
    int unrealised = 0;
    final holdings = p.holdings.map((h) {
      final price = market.priceFor(h.ticker)?.priceCents ?? h.priceCents;
      final mv = price * h.quantity;
      final cost = h.avgCostCents * h.quantity;
      positionsValue += mv;
      unrealised += mv - cost;
      return (h: h, price: price, mv: mv, pl: mv - cost, plFrac: cost > 0 ? (mv - cost) / cost : 0.0);
    }).toList();
    final equity = p.cashCents + positionsValue;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total equity', style: TextStyle(color: AppColors.textDim)),
                const SizedBox(height: 4),
                Text(formatCents(equity),
                    style: kMono.copyWith(fontSize: 32, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _miniStat('Cash', formatCents(p.cashCents)),
                    _miniStat('Positions', formatCents(positionsValue)),
                    _miniStat('Unrealised P/L', formatSignedCents(unrealised),
                        color: AppColors.changeColor(unrealised)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('Holdings', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (holdings.isEmpty)
          _empty('No positions yet. Browse the Market tab to make your first trade.')
        else
          ...holdings.map((row) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  onTap: () => context.push('/company/${row.h.ticker}'),
                  title: Row(children: [
                    Text(row.h.ticker,
                        style: const TextStyle(
                            color: AppColors.accent,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Text('${row.h.quantity} sh',
                        style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
                  ]),
                  subtitle: Text('Avg ${formatCents(row.h.avgCostCents)}  ·  Now ${formatCents(row.price)}',
                      style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatCents(row.mv),
                          style: kMono.copyWith(fontWeight: FontWeight.w600)),
                      Text('${formatSignedCents(row.pl)} (${formatPercent(row.plFrac)})',
                          style: kMono.copyWith(
                              color: AppColors.changeColor(row.pl), fontSize: 12)),
                    ],
                  ),
                ),
              )),
        const SizedBox(height: 24),
        Text('Recent activity', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (_txns.isEmpty)
          _empty('No trades yet.')
        else
          ..._txns.take(30).map((t) {
            final isBuy = t.side == 'buy';
            return ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Icon(
                isBuy ? Icons.arrow_downward : Icons.arrow_upward,
                color: isBuy ? AppColors.up : AppColors.down,
                size: 18,
              ),
              title: Text('${t.side.toUpperCase()} ${t.quantity} ${t.ticker}',
                  style: const TextStyle(fontSize: 14)),
              subtitle: Text(DateFormat.MMMd().add_jm().format(
                  DateTime.fromMillisecondsSinceEpoch(t.createdAt)),
                  style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
              trailing: Text('@ ${formatCents(t.priceCents)}', style: kMono),
            );
          }),
      ],
    );
  }

  Widget _miniStat(String label, String value, {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
          const SizedBox(height: 2),
          Text(value,
              style: kMono.copyWith(
                  color: color ?? AppColors.text, fontWeight: FontWeight.w600, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _empty(String text) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(text, style: const TextStyle(color: AppColors.textDim)),
        ),
      );
}
