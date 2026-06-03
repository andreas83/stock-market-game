import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config.dart';

/// A single live price with its previous value (for up/down flashing).
class LiveTick {
  final int companyId;
  final String ticker;
  final int priceCents;
  final int prevCents;
  LiveTick(this.companyId, this.ticker, this.priceCents, this.prevCents);

  int get direction => priceCents.compareTo(prevCents);
}

/// Connects to the backend's /ws/market feed and exposes a reactive map of
/// live prices keyed by ticker. Reconnects automatically.
class MarketState extends ChangeNotifier {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _reconnectTimer;
  bool _connected = false;
  bool _disposed = false;

  final Map<String, LiveTick> _prices = {};

  bool get connected => _connected;
  Map<String, LiveTick> get prices => _prices;
  LiveTick? priceFor(String ticker) => _prices[ticker];

  void connect() {
    if (_channel != null || _disposed) return;
    try {
      _channel = WebSocketChannel.connect(Uri.parse(Config.wsUrl));
      _sub = _channel!.stream.listen(
        _onMessage,
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );
      _connected = true;
      notifyListeners();
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _onMessage(dynamic raw) {
    try {
      final msg = jsonDecode(raw as String) as Map<String, dynamic>;
      final type = msg['type'];
      if (type == 'snapshot' || type == 'ticks') {
        final List data = msg['data'] as List? ?? const [];
        for (final t in data) {
          final ticker = t['ticker'] as String;
          final price = t['priceCents'] as int;
          final prev = _prices[ticker]?.priceCents ?? price;
          _prices[ticker] =
              LiveTick(t['companyId'] as int, ticker, price, prev);
        }
        if (!_disposed) notifyListeners();
      }
    } catch (_) {
      // ignore malformed frames
    }
  }

  void _scheduleReconnect() {
    _connected = false;
    _cleanupChannel();
    if (!_disposed) notifyListeners();
    _reconnectTimer ??= Timer(const Duration(seconds: 2), () {
      _reconnectTimer = null;
      connect();
    });
  }

  void _cleanupChannel() {
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _cleanupChannel();
    super.dispose();
  }
}
