import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Anwani ya backend. Badilisha wakati wa kujenga: --dart-define=API_BASE=https://...
const apiBase = String.fromEnvironment('API_BASE', defaultValue: 'https://wifi.jamiitek.co.tz');

class ApiException implements Exception {
  ApiException(this.message, {this.status = 0, this.fields = const {}});

  final String message;
  final int status;
  final Map<String, String> fields;

  bool get unauthorized => status == 401;
  bool get network => status == 0;

  @override
  String toString() => message;
}

/// Mteja wa /api/v1/. Token inawekwa baada ya kuingia.
class Api {
  Api({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;
  String? token;
  String lang = 'en';
  String networkError = 'No connection. Check your internet.';
  String genericError = 'Something went wrong. Try again.';

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$apiBase/api/v1/$path').replace(queryParameters: query);

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Accept-Language': lang,
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Token $token',
  };

  Future<Map<String, dynamic>> get(String path, [Map<String, String>? query]) => _send(() => _http.get(_uri(path, query), headers: _headers));

  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) =>
      _send(() => _http.post(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) => _send(() => _http.patch(_uri(path), headers: _headers, body: jsonEncode(body)));

  /// PATCH ya multipart (mfano logo): sehemu za maandishi pamoja na faili moja (hiari).
  Future<Map<String, dynamic>> upload(String path, Map<String, String> fields, {String? field, List<int>? bytes, String filename = 'file'}) => _send(() async {
    final req = http.MultipartRequest('PATCH', _uri(path))
      ..headers.addAll({'Accept': 'application/json', 'Accept-Language': lang, if (token != null) 'Authorization': 'Token $token'})
      ..fields.addAll(fields);
    if (field != null && bytes != null) req.files.add(http.MultipartFile.fromBytes(field, bytes, filename: filename));
    return http.Response.fromStream(await _http.send(req));
  });

  /// PDF ya vocha (bytes), kwa token.
  Future<List<int>> download(String url) async {
    try {
      final res = await _http.get(Uri.parse(url), headers: {if (token != null) 'Authorization': 'Token $token'}).timeout(const Duration(seconds: 60));
      if (res.statusCode == 200) return res.bodyBytes;
      throw ApiException(genericError, status: res.statusCode);
    } on TimeoutException {
      throw ApiException(networkError);
    } on http.ClientException {
      throw ApiException(networkError);
    }
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      // Render inaweza kuchukua sekunde ~50 kuamka; tunasubiri kwa uvumilivu.
      res = await call().timeout(const Duration(seconds: 70));
    } on TimeoutException {
      throw ApiException(networkError);
    } on http.ClientException {
      throw ApiException(networkError);
    }
    if (res.statusCode == 204) return {};
    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    final errors = <String, String>{};
    final raw = data['errors'];
    if (raw is Map) {
      raw.forEach((k, v) => errors['$k'] = '$v');
    }
    final message = errors['detail'] ?? (errors.isNotEmpty ? errors.values.first : (data['detail']?.toString() ?? genericError));
    throw ApiException(message, status: res.statusCode, fields: errors);
  }
}
