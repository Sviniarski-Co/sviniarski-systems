import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class HubException implements Exception {
  HubException(this.statusCode, this.code);
  final int statusCode;

  /// Kod błędu z Huba, np. `supla_rejected_token`, `forbidden`.
  final String code;

  @override
  String toString() => code;
}

/// Klient HTTP Huba. Każde żądanie niesie token sesji Supabase,
/// który Hub weryfikuje przed wykonaniem czegokolwiek.
class HubClient {
  HubClient({
    required this.baseUrl,
    required this.accessToken,
    http.Client? client,
  }) : _http = client ?? http.Client();

  final String baseUrl;
  final String? Function() accessToken;
  final http.Client _http;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path')
          .replace(queryParameters: query);

  /// Nagłówek JSON tylko przy żądaniach z treścią – pusty JSON serwer odrzuca.
  Map<String, String> _headers({bool json = false}) => {
        if (json) 'content-type': 'application/json',
        if (accessToken() case final t?) 'authorization': 'Bearer $t',
      };

  Future<Map<String, dynamic>> _send(Future<http.Response> req) async {
    final http.Response res;
    try {
      res = await req;
    } catch (_) {
      throw HubException(0, 'hub_unreachable');
    }
    final body = res.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw HubException(res.statusCode, body['error'] as String? ?? 'error');
    }
    return body;
  }

  /// Odpowiedź binarna (np. zdjęcie z kamery).
  Future<Uint8List> getBytes(String path) async {
    final http.Response res;
    try {
      res = await _http.get(_uri(path), headers: _headers());
    } catch (_) {
      throw HubException(0, 'hub_unreachable');
    }
    if (res.statusCode >= 400) {
      String code = 'error';
      try {
        code = (jsonDecode(res.body) as Map<String, dynamic>)['error'] as String? ?? code;
      } catch (_) {}
      throw HubException(res.statusCode, code);
    }
    return res.bodyBytes;
  }

  Future<Map<String, dynamic>> get(String path, [Map<String, String>? q]) =>
      _send(_http.get(_uri(path, q), headers: _headers()));

  Future<Map<String, dynamic>> post(String path, Object body) =>
      _send(_http.post(_uri(path), headers: _headers(json: true), body: jsonEncode(body)));

  Future<Map<String, dynamic>> delete(String path) =>
      _send(_http.delete(_uri(path), headers: _headers()));
}
