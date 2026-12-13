import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voztexto_ai/core/services/api_credential_store.dart';
import 'package:voztexto_ai/core/services/online_api_client.dart';
import 'package:voztexto_ai/features/transcription/models/transcription_result.dart';
import 'package:voztexto_ai/features/transcription/services/transcription_service.dart';
import 'package:voztexto_ai/features/translation/services/translation_service.dart';

class _FakeCredentialStore extends ApiCredentialStore {
  _FakeCredentialStore(this._token);

  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async => _token = token.trim();

  @override
  Future<void> clearToken() async => _token = null;
}

void main() {
  group('OnlineApiClient, TranscriptionService e TranslationService', () {
    late HttpServer server;
    late String baseUrl;
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('voztexto_test_');
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      baseUrl = 'http://127.0.0.1:${server.port}';
    });

    tearDown(() async {
      await server.close(force: true);
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('getJson envia autorização e lê resposta de saúde', () async {
      String? authHeader;
      server.listen((request) async {
        authHeader = request.headers.value(HttpHeaders.authorizationHeader);
        request.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'status': 'ok'}));
        await request.response.close();
      });

      final client = OnlineApiClient(
        baseUrl: baseUrl,
        credentials: _FakeCredentialStore('segredo-123'),
      );
      final response = await client.getJson('/health');

      expect(authHeader, 'Bearer segredo-123');
      expect(response['status'], 'ok');
    });

    test(
      'TranscriptionService envia ficheiro em fluxo e interpreta JSON',
      () async {
        late String contentType;
        late String body;
        server.listen((request) async {
          contentType = request.headers.contentType.toString();
          body = await utf8.decoder.bind(request).join();
          request.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'success': true,
                'transcription': 'Olá mundo',
                'language': 'pt',
                'model': 'whisper-large-v3-turbo',
              }),
            );
          await request.response.close();
        });

        final audioFile = File('${tempDir.path}/sample.mp3')
          ..writeAsBytesSync([1, 2, 3, 4, 5]);
        final service = TranscriptionService(
          client: OnlineApiClient(
            baseUrl: baseUrl,
            credentials: _FakeCredentialStore(null),
          ),
        );
        final result = await service.transcribe(
          file: audioFile,
          language: 'pt',
        );

        expect(result, isA<TranscriptionResult>());
        expect(result.transcription, 'Olá mundo');
        expect(result.language, 'pt');
        expect(result.model, 'whisper-large-v3-turbo');
        expect(contentType, contains('multipart/form-data'));
        expect(body, contains('name="language"'));
        expect(body, contains('sample.mp3'));
      },
    );

    test(
      'TranscriptionService valida ficheiro vazio e limite de tamanho',
      () async {
        final client = OnlineApiClient(
          baseUrl: baseUrl,
          credentials: _FakeCredentialStore(null),
        );
        final emptyFile = File('${tempDir.path}/vazio.mp3')..createSync();

        await expectLater(
          () => client.postFile(
            '/api/transcriptions',
            file: emptyFile,
            fields: {},
          ),
          throwsA(
            isA<OnlineServiceException>().having(
              (e) => e.code,
              'code',
              'empty_file',
            ),
          ),
        );

        final oversized = File('${tempDir.path}/grande.mp3')
          ..writeAsBytesSync(List<int>.filled(16, 1));
        await expectLater(
          () => client.postFile(
            '/api/transcriptions',
            file: oversized,
            fields: {},
            maxBytes: 8,
          ),
          throwsA(
            isA<OnlineServiceException>().having(
              (e) => e.code,
              'code',
              'file_too_large',
            ),
          ),
        );
      },
    );

    test(
      'TranslationService traduz e trata HTTP 429 free_limit_reached',
      () async {
        var callCount = 0;
        server.listen((request) async {
          callCount++;
          if (callCount == 1) {
            request.response
              ..statusCode = 200
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({
                  'success': true,
                  'translation': 'Hello world',
                  'source_language': 'pt',
                  'target_language': 'en',
                  'model': 'openai/gpt-oss-20b',
                }),
              );
          } else {
            request.response
              ..statusCode = 429
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({
                  'detail': {
                    'code': 'free_limit_reached',
                    'message': 'Limite gratuito atingido.',
                  },
                }),
              );
          }
          await request.response.close();
        });

        final service = TranslationService(
          client: OnlineApiClient(
            baseUrl: baseUrl,
            credentials: _FakeCredentialStore(null),
          ),
        );

        await expectLater(
          () => service.translate(
            text: '   ',
            sourceLanguage: 'pt',
            targetLanguage: 'en',
          ),
          throwsA(
            isA<OnlineServiceException>().having(
              (e) => e.code,
              'code',
              'empty_text',
            ),
          ),
        );

        final translated = await service.translate(
          text: 'Olá mundo',
          sourceLanguage: 'pt',
          targetLanguage: 'en',
        );
        expect(translated, 'Hello world');

        await expectLater(
          () => service.translate(
            text: 'Novo texto',
            sourceLanguage: 'pt',
            targetLanguage: 'en',
          ),
          throwsA(
            isA<OnlineServiceException>().having(
              (e) => e.code,
              'code',
              'free_limit_reached',
            ),
          ),
        );
      },
    );
  });
}
