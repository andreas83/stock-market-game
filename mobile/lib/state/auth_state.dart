import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';

/// Holds the authenticated user and exposes auth actions. Notifies listeners
/// (and the router) when the auth status changes.
class AuthState extends ChangeNotifier {
  final ApiClient _api = ApiClient.instance;

  User? _user;
  bool _loading = true;

  User? get user => _user;
  bool get isLoggedIn => _user != null;

  /// True while we restore the session on startup.
  bool get loading => _loading;

  /// Restore a persisted session token and fetch the current user.
  Future<void> bootstrap() async {
    await _api.loadToken();
    if (_api.token != null) {
      try {
        _user = await _api.me();
      } catch (_) {
        _user = null;
      }
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> login(String identifier, String password) async {
    _user = await _api.login(identifier, password);
    notifyListeners();
  }

  Future<void> register({
    required String email,
    required String username,
    String? displayName,
    required String password,
  }) async {
    _user = await _api.register(
      email: email,
      username: username,
      displayName: displayName,
      password: password,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await _api.logout();
    _user = null;
    notifyListeners();
  }

  /// Update the cached cash balance after a trade without a round-trip.
  void updateCash(int cashCents) {
    if (_user == null) return;
    _user = User(
      id: _user!.id,
      email: _user!.email,
      username: _user!.username,
      displayName: _user!.displayName,
      cashCents: cashCents,
      avatarUrl: _user!.avatarUrl,
      bio: _user!.bio,
    );
    notifyListeners();
  }
}
