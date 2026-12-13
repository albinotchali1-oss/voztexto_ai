import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'api_credential_store.dart';

class OnlineServiceException implements Exception {
  const OnlineServiceException(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

class OnlineApiClient {
  OnlineApiClient({String? baseUrl, ApiCredentialStore? credentials})
    : baseUrl =
          baseUrl ??
          const String.fromEnvironment(
            'VOZTEXTO_API_BASE_URL',
            defaultValue: 'http://10.0.2.2:8000',
          ),
      _credentials = credentials ?? ApiCredentialStore();

  final String baseUrl;
  final ApiCredentialStore _credentials;

  /// Envia um pedido GET autenticado e devolve o JSON descodificado.
  Future<Map<String, dynamic>> getJson(String path) =>
      _sendRequest((client) => client.getUrl(_uri(path)));

  /// Envia um pedido POST JSON autenticado e devolve o JSON descodificado.
  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, Object?> payload,
  ) => _sendRequest((client) async {
    final request = await client.postUrl(_uri(path));
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(payload));
    return request;
  });

  Future<Map<String, dynamic>> _sendRequest(
    Future<HttpClientRequest> Function(HttpClient client) buildRequest,
  ) async {
    final client = _createClient();
    try {
      final request = await buildRequest(client);
      await _addAuthorization(request);
      final response = await request.close().timeout(
        const Duration(minutes: 2),
      );
      final text = await response.transform(utf8.decoder).join();
      return _decodeResponse(response.statusCode, text);
    } on SocketException {
      throw const OnlineServiceException(
        'Não foi possível ligar ao serviço online. Verifique a ligação e o endereço da API.',
        code: 'connection_error',
      );
    } on TimeoutException {
      throw const OnlineServiceException(
        'O serviço online demorou demasiado a responder.',
        code: 'timeout',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> postFile(
    String path, {
    required File file,
    required Map<String, String> fields,
    int maxBytes = 25 * 1024 * 1024,
  }) async {
    final length = await file.length();
    if (length == 0) {
      throw const OnlineServiceException(
        'O ficheiro selecionado está vazio.',
        code: 'empty_file',
      );
    }
    if (length > maxBytes) {
      throw const OnlineServiceException(
        'O ficheiro excede o limite de 25 MB.',
        code: 'file_too_large',
      );
    }

    final boundary = 'voztexto-${DateTime.now().microsecondsSinceEpoch}';
    final prefix = BytesBuilder(copy: false);
    for (final entry in fields.entries) {
      prefix.add(utf8.encode('--$boundary\r\n'));
      prefix.add(
        utf8.encode(
          'Content-Disposition: form-data; name="${entry.key}"\r\n\r\n${entry.value}\r\n',
        ),
      );
    }
    final fileName = file.uri.pathSegments.last.replaceAll(
      RegExp(r'["\r\n]'),
      '_',
    );
    prefix.add(utf8.encode('--$boundary\r\n'));
    prefix.add(
      utf8.encode(
        'Content-Disposition: form-data; name="file"; filename="$fileName"\r\n',
      ),
    );
    prefix.add(utf8.encode('Content-Type: application/octet-stream\r\n\r\n'));
    final suffix = utf8.encode('\r\n--$boundary--\r\n');

    final client = _createClient();
    try {
      final request = await client.postUrl(_uri(path));
      await _addAuthorization(request);
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );
      request.contentLength = length + prefix.length + suffix.length;
      request.add(prefix.takeBytes());
      await request.addStream(file.openRead());
      request.add(suffix);
      final response = await request.close().timeout(
        const Duration(minutes: 5),
      );
      final text = await response.transform(utf8.decoder).join();
      return _decodeResponse(response.statusCode, text);
    } on SocketException {
      throw const OnlineServiceException(
        'Não foi possível ligar ao serviço online. Verifique a ligação e o endereço da API.',
        code: 'connection_error',
      );
    } on TimeoutException {
      throw const OnlineServiceException(
        'O serviço online demorou demasiado a responder.',
        code: 'timeout',
      );
    } on FileSystemException {
      throw const OnlineServiceException(
        'Não foi possível ler o ficheiro selecionado.',
        code: 'file_read_error',
      );
    } finally {
      client.close(force: true);
    }
  }

  HttpClient _createClient() =>
      HttpClient()..connectionTimeout = const Duration(seconds: 20);

  Future<void> _addAuthorization(HttpClientRequest request) async {
    try {
      final token = await _credentials.readToken();
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
    } catch (_) {
      // Em ambientes sem canal nativo de armazenamento seguro, prossegue sem cabeçalho.
    }
  }

  Uri _uri(String path) => Uri.parse(baseUrl).resolve(path);

  Map<String, dynamic> _decodeResponse(int statusCode, String text) {
    Map<String, dynamic> payload;
    try {
      payload = jsonDecode(text) as Map<String, dynamic>;
    } on FormatException {
      throw const OnlineServiceException(
        'O serviço respondeu num formato inválido.',
        code: 'invalid_response',
      );
    }
    if (statusCode >= 200 && statusCode < 300) return payload;
    final detail = payload['detail'];
    final code = detail is Map ? detail['code'] as String? : null;
    final message = detail is Map
        ? detail['message'] as String?
        : payload['message'] as String?;
    final resolvedCode =
        code ?? (statusCode == 429 ? 'rate_limit' : 'request_failed');
    final resolvedMessage =
        message ??
        switch (statusCode) {
          429 =>
            'O limite de pedidos do serviço foi atingido. Tente mais tarde.',
          503 => 'O serviço online está temporariamente indisponível.',
          _ => 'O pedido não pôde ser concluído (HTTP $statusCode).',
        };
    throw OnlineServiceException(
      resolvedMessage,
      code: resolvedCode,
      statusCode: statusCode,
    );
  }
}
