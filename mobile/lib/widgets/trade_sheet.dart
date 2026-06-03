import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../state/auth_state.dart';
import '../state/market_state.dart';
import '../theme.dart';
import '../utils/money.dart';

/// Opens the buy/sell bottom sheet. Returns true if a trade executed.
Future<bool?> showTradeSheet(
  BuildContext context, {
  required String ticker,
  required int priceCents,
  String initialSide = 'buy',
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.elevated,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _TradeSheet(ticker: ticker, fallbackPriceCents: priceCents, initialSide: initialSide),
    ),
  );
}

class _TradeSheet extends StatefulWidget {
  final String ticker;
  final int fallbackPriceCents;
  final String initialSide;
  const _TradeSheet({
    required this.ticker,
    required this.fallbackPriceCents,
    required this.initialSide,
  });

  @override
  State<_TradeSheet> createState() => _TradeSheetState();
}

class _TradeSheetState extends State<_TradeSheet> {
  late String _side = widget.initialSide;
  final _qty = TextEditingController(text: '1');
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  int get _quantity => int.tryParse(_qty.text.trim()) ?? 0;

  Future<void> _submit(int priceCents) async {
    if (_quantity < 1) {
      setState(() => _error = 'Enter a quantity of at least 1.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.trade(
        ticker: widget.ticker,
        side: _side,
        quantity: _quantity,
      );
      if (!mounted) return;
      context.read<AuthState>().updateCash(res['cashCents'] as int);
      final verb = _side == 'buy' ? 'Bought' : 'Sold';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: AppColors.elevated2,
        content: Text(
            '$verb ${res['quantity']} ${res['ticker']} @ ${formatCents(res['priceCents'] as int)}'),
      ));
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Trade failed. Check your connection.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Use the live price if the socket has one.
    final live = context.select<MarketState, int?>((m) => m.priceFor(widget.ticker)?.priceCents);
    final priceCents = live ?? widget.fallbackPriceCents;
    final user = context.watch<AuthState>().user;
    final estimate = (_quantity < 0 ? 0 : _quantity) * priceCents;
    final isBuy = _side == 'buy';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Trade ${widget.ticker}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            // Buy / Sell segmented toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  _SegBtn(label: 'Buy', active: isBuy, onTap: () => setState(() => _side = 'buy')),
                  _SegBtn(label: 'Sell', active: !isBuy, onTap: () => setState(() => _side = 'sell')),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _qty,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Quantity'),
            ),
            const SizedBox(height: 16),
            _row('Market price', formatCents(priceCents)),
            const SizedBox(height: 6),
            _row(isBuy ? 'Estimated cost' : 'Estimated proceeds', formatCents(estimate),
                bold: true),
            if (user != null) ...[
              const SizedBox(height: 6),
              _row('Buying power', formatCents(user.cashCents), dim: true),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.down)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: isBuy ? AppColors.up : AppColors.down,
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _loading ? null : () => _submit(priceCents),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : Text(
                      '${isBuy ? 'Buy' : 'Sell'} ${_quantity < 1 ? '' : '$_quantity '}shares',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, bool dim = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(color: dim ? AppColors.textFaint : AppColors.textDim)),
        Text(value,
            style: kMono.copyWith(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: dim ? AppColors.textFaint : AppColors.text,
            )),
      ],
    );
  }
}

class _SegBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _SegBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.elevated2 : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: active ? AppColors.text : AppColors.textDim,
              )),
        ),
      ),
    );
  }
}
