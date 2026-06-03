import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'router.dart';
import 'state/auth_state.dart';
import 'state/market_state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TickerApp());
}

class TickerApp extends StatefulWidget {
  const TickerApp({super.key});

  @override
  State<TickerApp> createState() => _TickerAppState();
}

class _TickerAppState extends State<TickerApp> {
  final AuthState _auth = AuthState();
  final MarketState _market = MarketState();
  late final _router = buildRouter(_auth);

  @override
  void initState() {
    super.initState();
    _auth.bootstrap();
    _market.connect();
  }

  @override
  void dispose() {
    _auth.dispose();
    _market.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProvider.value(value: _market),
      ],
      child: MaterialApp.router(
        title: 'Ticker',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: _router,
      ),
    );
  }
}
