/// App-wide configuration.
///
/// The API base URL is overridable at build/run time with:
///   flutter run --dart-define=API_BASE=http://192.168.1.50:3000
///
/// Defaults to 10.0.2.2 — the host loopback address as seen from the Android
/// emulator (maps to the developer machine's localhost where Nitro runs on
/// port 3000). For an iOS simulator use http://localhost:3000; for a physical
/// device use your machine's LAN IP.
class Config {
  static const String apiBase = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'http://10.0.2.2:3000',
  );

  /// WebSocket URL derived from [apiBase] (http -> ws, https -> wss).
  static String get wsUrl {
    final ws = apiBase.replaceFirst(RegExp(r'^http'), 'ws');
    return '$ws/ws/market';
  }
}
