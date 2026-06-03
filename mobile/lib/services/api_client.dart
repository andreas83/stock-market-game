import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../models/models.dart';

/// Thrown for non-2xx API responses; carries the server's status message.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

/// Thin wrapper over Dio that talks to the Nitro backend, manages the bearer
/// token (persisted in SharedPreferences) and maps JSON to models.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _tokenKey = 'auth_token';

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: Config.apiBase,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      contentType: 'application/json',
    ),
  )..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_token != null) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          handler.next(options);
        },
      ),
    );

  String? _token;
  String? get token => _token;

  /// Load any persisted token at startup.
  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
  }

  Future<void> _setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
  }

  Never _rethrow(DioException e) {
    final data = e.response?.data;
    final msg = (data is Map && data['statusMessage'] != null)
        ? data['statusMessage'].toString()
        : (data is Map && data['message'] != null)
            ? data['message'].toString()
            : e.message ?? 'Network error';
    throw ApiException(msg, e.response?.statusCode);
  }

  // -------------------------------------------------------------------------
  // Auth
  // -------------------------------------------------------------------------

  Future<User> register({
    required String email,
    required String username,
    String? displayName,
    required String password,
  }) async {
    try {
      final res = await _dio.post('/api/auth/register', data: {
        'email': email,
        'username': username,
        if (displayName != null && displayName.isNotEmpty) 'displayName': displayName,
        'password': password,
      });
      await _setToken(res.data['token'] as String?);
      return User.fromJson(res.data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Future<User> login(String identifier, String password) async {
    try {
      final res = await _dio.post('/api/auth/login', data: {
        'identifier': identifier,
        'password': password,
      });
      await _setToken(res.data['token'] as String?);
      return User.fromJson(res.data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Future<User?> me() async {
    try {
      final res = await _dio.get('/api/auth/me');
      final u = res.data['user'];
      return u == null ? null : User.fromJson(u as Map<String, dynamic>);
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/api/auth/logout');
    } on DioException catch (_) {
      // ignore network errors on logout
    } finally {
      await _setToken(null);
    }
  }

  // -------------------------------------------------------------------------
  // Market
  // -------------------------------------------------------------------------

  Future<List<Company>> companies() async {
    try {
      final res = await _dio.get('/api/companies');
      return (res.data as List)
          .map((e) => Company.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Future<Company> company(String ticker) async {
    try {
      final res = await _dio.get('/api/companies/$ticker');
      return Company.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Future<List<PricePoint>> prices(String ticker, String range) async {
    try {
      final res = await _dio.get('/api/companies/$ticker/prices',
          queryParameters: {'range': range});
      return (res.data['points'] as List)
          .map((e) => PricePoint.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  // -------------------------------------------------------------------------
  // Trading
  // -------------------------------------------------------------------------

  Future<Map<String, dynamic>> trade({
    required String ticker,
    required String side,
    required int quantity,
  }) async {
    try {
      final res = await _dio.post('/api/trade', data: {
        'ticker': ticker,
        'side': side,
        'quantity': quantity,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Future<Portfolio> portfolio() async {
    try {
      final res = await _dio.get('/api/portfolio');
      return Portfolio.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Future<List<TxRecord>> transactions() async {
    try {
      final res = await _dio.get('/api/transactions');
      return (res.data as List)
          .map((e) => TxRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      _rethrow(e);
    }
  }

  Future<List<LeaderboardEntry>> leaderboard() async {
    try {
      final res = await _dio.get('/api/leaderboard');
      return (res.data as List)
          .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      _rethrow(e);
    }
  }
}
