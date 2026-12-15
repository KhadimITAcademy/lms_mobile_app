import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform, visibleForTesting;

import '../config/app_config.dart';
import '../storage/local_store.dart';

/// Thrown for every failed request, with a message that can be shown
/// in a snackbar as it is.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Laravel 422 validation errors: field → messages.
  final Map<String, List<String>> errors;

  /// Fixed word from /api/v1 errors (e.g. 'admin_account', 'application_pending',
  /// 'otp_invalid'), safer to check than the message text.
  final String? code;

  const ApiException(this.message,
      [this.statusCode, this.errors = const {}, this.code]);

  bool get isUnauthorized => statusCode == 401;
  bool get isNetwork => statusCode == null;

  /// First error of one form field (for the field's errorText), or null.
  String? field(String name) {
    final list = errors[name];
    return list == null || list.isEmpty ? null : list.first;
  }

  @override
  String toString() => message;
}

/// A file to send in a multipart form (receipt, booking documents). The
/// bytes are kept in memory, so it works on Android, iOS, Windows and Chrome
/// (Chrome has no file paths). Files here are small (≤ 5 MB).
class UploadFile {
  final String name;
  final List<int> bytes;
  const UploadFile(this.name, this.bytes);

  int get size => bytes.length;
  String get extension {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }
}

/// A big file sent from disk in pieces (lesson video up to 1 GB): it is never
/// read into memory as a whole, and the bytes sent are reported for a
/// progress bar.
class UploadStream {
  final String name;
  final int length;
  final Stream<List<int>> Function() open;
  const UploadStream(this.name, this.length, this.open);

  String get extension {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }
}

/// One answer of the /api/v1 backend:
///   {"success": true, "message": "...", "data": ..., "meta": {...}}
class ApiResponse {
  final String message;
  final dynamic data;

  /// Pagination of list answers (current_page, last_page, per_page, total).
  final Map<String, dynamic>? meta;

  const ApiResponse(this.message, this.data, this.meta);

  factory ApiResponse.from(dynamic body) {
    if (body is Map<String, dynamic>) {
      return ApiResponse(
        '${body['message'] ?? ''}',
        body.containsKey('data') ? body['data'] : body,
        body['meta'] is Map<String, dynamic> ? body['meta'] : null,
      );
    }
    return ApiResponse('', body, null);
  }

  Map<String, dynamic> get map =>
      data is Map<String, dynamic> ? data as Map<String, dynamic> : {};

  List<dynamic> get list => data is List ? data as List : const [];

  bool get hasMore {
    final m = meta;
    if (m == null) return false;
    return (m['current_page'] ?? 1) < (m['last_page'] ?? 1);
  }
}

/// One place for every call to the Laravel API.
///
///   final res = await ApiClient.instance.v1Get(ApiEndpoints.appSettings);
///   res.map['app']['name'];
///
/// The Sanctum token is sent as "Authorization: Bearer …" once set, and is
/// kept on the phone ([LocalStore]) so the user stays logged in.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  http.Client _http = http.Client();

  /// Tests swap in a MockClient (package:http/testing.dart).
  @visibleForTesting
  set httpClient(http.Client client) => _http = client;

  String? _token;
  String? get token => _token;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  /// Called when the server says the token is no longer valid (401 on a
  /// logged-in request). The AuthController sets it to log the user out.
  void Function()? onUnauthorized;

  /// Reads the saved token (splash screen, after LocalStore.init()).
  void restoreToken() => _token = LocalStore.instance.token;

  Future<void> setToken(String? token) async {
    _token = token;
    await LocalStore.instance.saveToken(token);
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final uri = Uri.parse('${AppConfig.apiUrl}$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: {
      ...uri.queryParameters,
      for (final e in query.entries)
        if (e.value != null && '${e.value}'.isNotEmpty) e.key: '${e.value}',
    });
  }

  /// Sent as X-App-Platform: the server offers Google Play only to Android
  /// and Apple In-App Purchase only to iOS (android | ios | macos | windows | linux | web).
  static String get platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      _ => 'other',
    };
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'X-App-Platform': platform,
        if (hasToken) 'Authorization': 'Bearer $_token',
      };

  // ---------- raw calls (whole JSON body) ----------
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _http.get(_uri(path, query), headers: _headers));

  Future<dynamic> post(String path,
          {Map<String, dynamic>? body, Map<String, dynamic>? query}) =>
      _send(() => _http.post(_uri(path, query),
          headers: _headers, body: jsonEncode(body ?? {})));

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) =>
      _send(() =>
          _http.put(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<dynamic> delete(String path, {Map<String, dynamic>? body}) =>
      _send(() => _http.delete(_uri(path),
          headers: _headers, body: jsonEncode(body ?? {})));

  /// Form upload (pictures, documents, receipts). [files]: field → file path;
  /// [uploads]: field → file in memory (works on every platform).
  Future<dynamic> multipart(String path,
      {Map<String, String> fields = const {},
      Map<String, String> files = const {},
      Map<String, UploadFile> uploads = const {},
      Duration? timeout}) {
    return _send(() async {
      final req = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll({
          'Accept': 'application/json',
          'X-App-Platform': platform,
          if (hasToken) 'Authorization': 'Bearer $_token',
        })
        ..fields.addAll(fields);
      for (final f in files.entries) {
        req.files.add(await http.MultipartFile.fromPath(f.key, f.value));
      }
      for (final u in uploads.entries) {
        req.files.add(http.MultipartFile.fromBytes(u.key, u.value.bytes,
            filename: u.value.name));
      }
      return http.Response.fromStream(await _http.send(req));
    }, timeout: timeout);
  }

  // ---------- /api/v1 calls (ApiResponse) ----------
  Future<ApiResponse> v1Get(String path, {Map<String, dynamic>? query}) async =>
      ApiResponse.from(await get(path, query: query));

  Future<ApiResponse> v1Post(String path, {Map<String, dynamic>? body}) async =>
      ApiResponse.from(await post(path, body: body));

  Future<ApiResponse> v1Put(String path, {Map<String, dynamic>? body}) async =>
      ApiResponse.from(await put(path, body: body));

  Future<ApiResponse> v1Delete(String path) async =>
      ApiResponse.from(await delete(path));

  Future<ApiResponse> v1Upload(String path,
          {Map<String, String> fields = const {},
          Map<String, String> files = const {},
          Map<String, UploadFile> uploads = const {},
          Duration? timeout}) async =>
      ApiResponse.from(await multipart(path,
          fields: fields, files: files, uploads: uploads, timeout: timeout));

  /// Multipart upload with one big file streamed from disk ([stream] under the
  /// field [streamField]); [onProgress] gets (bytes sent, total). No 20 s
  /// limit: a 1 GB video on a phone network takes long (the server answers
  /// after it has sent the video on to Google Drive).
  Future<ApiResponse> v1UploadStream(String path,
      {Map<String, String> fields = const {},
      Map<String, UploadFile> uploads = const {},
      required String streamField,
      required UploadStream stream,
      void Function(int sent, int total)? onProgress,
      Duration timeout = const Duration(hours: 3)}) async {
    final data = await _send(() async {
      final req = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll({
          'Accept': 'application/json',
          'X-App-Platform': platform,
          if (hasToken) 'Authorization': 'Bearer $_token',
        })
        ..fields.addAll(fields);
      var sent = 0;
      final counted = stream.open().map((chunk) {
        sent += chunk.length;
        onProgress?.call(sent > stream.length ? stream.length : sent, stream.length);
        return chunk;
      });
      req.files.add(http.MultipartFile(streamField, counted, stream.length, filename: stream.name));
      for (final u in uploads.entries) {
        req.files.add(http.MultipartFile.fromBytes(u.key, u.value.bytes, filename: u.value.name));
      }
      return http.Response.fromStream(await _http.send(req));
    }, timeout: timeout);
    return ApiResponse.from(data);
  }

  Future<dynamic> _send(Future<http.Response> Function() call, {Duration? timeout}) async {
    final http.Response res;
    try {
      res = await call().timeout(timeout ?? AppConfig.timeout);
    } on TimeoutException {
      throw const ApiException('The server took too long. Please try again.');
    } on http.ClientException {
      // http 1.x turns "no internet" / "connection refused" into this.
      throw const ApiException(
          'No internet connection, or the server cannot be reached.');
    }

    final dynamic data = _decode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    if (res.statusCode == 401 && hasToken) onUnauthorized?.call();
    throw ApiException(_errorMessage(res.statusCode, data), res.statusCode,
        _errors(data), data is Map && data['code'] is String ? data['code'] : null);
  }

  static dynamic _decode(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      return body; // HTML error page etc.
    }
  }

  static Map<String, List<String>> _errors(dynamic data) {
    final e = data is Map ? data['errors'] : null;
    if (e is! Map) return const {};
    return {
      for (final entry in e.entries)
        '${entry.key}': entry.value is List
            ? [for (final m in entry.value as List) '$m']
            : ['${entry.value}'],
    };
  }

  /// Laravel sends {"message": "..."} and, for 422, {"errors": {field: [..]}}.
  static String _errorMessage(int status, dynamic data) {
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return '${first.first}';
      }
      final msg = data['message'];
      if (msg is String && msg.isNotEmpty) return msg;
    }
    return switch (status) {
      401 => 'Please log in again.',
      403 => 'You are not allowed to do this.',
      404 => 'Not found on the server.',
      429 => 'Too many requests. Please wait a moment and try again.',
      >= 500 => 'Server error. Please try again later.',
      _ => 'Something went wrong ($status).',
    };
  }
}
