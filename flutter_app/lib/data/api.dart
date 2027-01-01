// The HTTP side of the real backend (`Tyre It Backend/contract`), used only when built with
// --dart-define=API_URL=... : sign-in tokens, renewal, retries and one key per user action.
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

/// No answer from the server. Nothing is known to have changed.
class Offline implements Exception {}

/// The server said no, with a code from `contract/errors.md`.
class ApiError implements Exception {
  final String code, message;
  const ApiError(this.code, [this.message = '']);
  @override
  String toString() => '$code $message';
}

/// One per user action; resent on retry so a bad network never orders or pays twice.
String newKey() {
  final r = Random.secure(), h = List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-4${h.substring(13, 16)}-a${h.substring(17, 20)}-${h.substring(20)}';
}

class Api {
  static const _k = 'tyreit.customer.session.v1', _vault = FlutterSecureStorage();
  static final _client = http.Client();
  static String? _access, _refresh;
  static Future<bool>? _renewing;

  static bool get signedIn => _refresh != null;

  /// Called when the server ends the session.
  static void Function()? onSignedOut;

  static Future<void> load() async {
    try {
      final s = await _vault.read(key: _k);
      if (s == null) return;
      final j = jsonDecode(s) as Map;
      _access = j['a'] as String?;
      _refresh = j['r'] as String?;
    } catch (_) {/* sign in again */}
  }

  static Future<void> keep(Map<String, dynamic> tokens) async {
    _access = tokens['accessToken'] as String;
    _refresh = tokens['refreshToken'] as String;
    try {
      await _vault.write(key: _k, value: jsonEncode({'a': _access, 'r': _refresh}));
    } catch (_) {/* signed in until the app closes */}
  }

  static Future<void> forget() async {
    _access = _refresh = null;
    try {
      await _vault.delete(key: _k);
    } catch (_) {/* the server has ended it either way */}
  }

  static Future<void> logout() async {
    try {
      await send('POST', '/v1/auth/logout', body: const {});
    } catch (_) {/* it ends here either way */}
    await forget();
  }

  static Future<Map<String, dynamic>> send(String method, String path, {Map<String, Object?>? body, Map<String, String>? query, String? key, bool again = false, int tries = 0}) async {
    final uri = Uri.parse('$apiUrl$path').replace(queryParameters: query);
    // Reading, and anything carrying a key, is safe to ask for again.
    final safe = method == 'GET' || key != null;
    Future<Map<String, dynamic>> retry(int seconds) async {
      await Future.delayed(Duration(seconds: seconds));
      return send(method, path, body: body, query: query, key: key, again: again, tries: tries + 1);
    }

    final http.Response r;
    try {
      final q = http.Request(method, uri);
      if (_access != null) q.headers['authorization'] = 'Bearer $_access';
      if (key != null) q.headers['idempotency-key'] = key;
      if (body != null) {
        q.headers['content-type'] = 'application/json';
        q.body = jsonEncode(body);
      }
      r = await http.Response.fromStream(await _client.send(q).timeout(const Duration(seconds: 25))).timeout(const Duration(seconds: 25));
    } catch (_) {
      if (safe && tries < 2) return retry(1 + tries * 2);
      throw Offline();
    }
    Map<String, dynamic> j = {};
    try {
      j = (jsonDecode(utf8.decode(r.bodyBytes)) as Map).cast<String, dynamic>();
    } catch (_) {/* a proxy answering in its own words */}
    if (r.statusCode < 300) return j;
    final e = j['error'] as Map?, code = e?['code'] as String? ?? (r.statusCode >= 500 ? 'UNAVAILABLE' : 'OTHER');
    if (r.statusCode == 401 && _refresh != null && !path.startsWith('/v1/auth/otp')) {
      if (!again && await _renew()) return send(method, path, body: body, query: query, key: key, again: true);
      await forget();
      onSignedOut?.call();
    }
    if (safe && tries < 2 && const [502, 503, 504].contains(r.statusCode)) return retry(1 + tries * 2);
    throw ApiError(code, e?['message'] as String? ?? '');
  }

  /// The refresh token works once, so only one renewal may run at a time.
  static Future<bool> _renew() => _renewing ??= () async {
        final t = _refresh;
        if (t == null) return false;
        try {
          await keep(await send('POST', '/v1/auth/refresh', body: {'refreshToken': t}, again: true));
          return true;
        } on ApiError catch (e) {
          if (e.code == 'UNAVAILABLE') throw Offline();
          return false;
        }
      }()
          .whenComplete(() => _renewing = null);

  /// Follows `nextCursor` to the end of a list.
  static Future<List<Map<String, dynamic>>> all(String path, [Map<String, String> query = const {}]) async {
    final out = <Map<String, dynamic>>[];
    String? cursor;
    for (var i = 0; i < 20; i++) {
      final j = await send('GET', path, query: {...query, 'limit': '100', 'cursor': ?cursor});
      out.addAll([for (final x in j['items'] as List? ?? []) (x as Map).cast<String, dynamic>()]);
      cursor = j['nextCursor'] as String?;
      if (cursor == null) break;
    }
    return out;
  }
}
