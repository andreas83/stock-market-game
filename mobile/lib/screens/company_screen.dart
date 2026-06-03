import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/market_state.dart';
import '../theme.dart';
import '../utils/money.dart';
import '../widgets/price_chart.dart';
import '../widgets/trade_sheet.dart';

const _ranges = ['1h', '24h', '7d', '30d', 'all'];

class CompanyScreen extends StatefulWidget {
  final String ticker;
  const CompanyScreen({super.key, required this.ticker});

  @override
  State<CompanyScreen> createState() => _CompanyScreenState();
}

class _CompanyScreenState extends State<CompanyScreen> {
  Company? _company;
  List<PricePoint> _points = [];
  String _range = '24h';
  String? _error;
  bool _loadingChart = false;

  @override
  void initState() {
    super.initState();
    _loadCompany();
    _loadChart();
  }

  Future<void> _loadCompany() async {
    try {
      final c = await ApiClient.instance.company(widget.ticker);
      if (mounted) setState(() => _company = c);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _loadChart() async {
    setState(() => _loadingChart = true);
    try {
      final pts = await ApiClient.instance.prices(widget.ticker, _range);
      if (mounted) setState(() => _points = pts);
    } catch (_) {
      // keep previous points
    } finally {
      if (mounted) setState(() => _loadingChart = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = context.select<MarketState, LiveTick?>((m) => m.priceFor(widget.ticker));
    final priceCents = live?.priceCents ?? _company?.lastPriceCents ?? 0;

    final rangeChange = _points.isEmpty
        ? 0.0
        : (priceCents - _points.first.priceCents) / _points.first.priceCents;
    final changeColor = AppColors.changeColor(rangeChange);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.ticker,
            style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700)),
      ),
      body: _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.down)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_company != null)
                  Text(_company!.name, style: const TextStyle(color: AppColors.textDim, fontSize: 16)),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatCents(priceCents),
                        style: kMono.copyWith(fontSize: 32, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('${formatPercent(rangeChange)} · $_range',
                          style: kMono.copyWith(color: changeColor, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 16, 16, 12),
                    child: Column(
                      children: [
                        AnimatedOpacity(
                          opacity: _loadingChart ? 0.4 : 1,
                          duration: const Duration(milliseconds: 200),
                          child: PriceChart(points: _points, livePriceCents: live?.priceCents),
                        ),
                        const SizedBox(height: 8),
                        _RangeSelector(
                          value: _range,
                          onChanged: (r) {
                            setState(() => _range = r);
                            _loadChart();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                if (_company?.description != null) ...[
                  const SizedBox(height: 16),
                  Text('About', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(_company!.description!, style: const TextStyle(color: AppColors.textDim)),
                ],
                if (_company?.sector != null) ...[
                  const SizedBox(height: 12),
                  Row(children: [
                    const Text('Sector  ', style: TextStyle(color: AppColors.textFaint)),
                    Text(_company!.sector!, style: const TextStyle(color: AppColors.text)),
                  ]),
                ],
                const SizedBox(height: 100),
              ],
            ),
      bottomNavigationBar: _company == null
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              decoration: const BoxDecoration(
                color: AppColors.elevated,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.up, foregroundColor: Colors.black87),
                      onPressed: () => showTradeSheet(context,
                          ticker: widget.ticker, priceCents: priceCents, initialSide: 'buy'),
                      child: const Text('Buy', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.down, foregroundColor: Colors.black87),
                      onPressed: () => showTradeSheet(context,
                          ticker: widget.ticker, priceCents: priceCents, initialSide: 'sell'),
                      child: const Text('Sell', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _RangeSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _RangeSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: _ranges.map((r) {
        final active = r == value;
        return GestureDetector(
          onTap: () => onChanged(r),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: active ? AppColors.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(r,
                style: TextStyle(
                  color: active ? Colors.white : AppColors.textDim,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                )),
          ),
        );
      }).toList(),
    );
  }
}
