import '../../../core/services/online_api_client.dart';

class TranslationService {
  TranslationService({String? baseUrl, OnlineApiClient? client})
    : _client = client ?? OnlineApiClient(baseUrl: baseUrl);

  final OnlineApiClient _client;

  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    if (text.trim().isEmpty) {
      throw const OnlineServiceException(
        'Introduza o texto que pretende traduzir.',
        code: 'empty_text',
      );
    }
    final payload = await _client.postJson('/api/translations', {
      'text': text,
      'source_language': sourceLanguage,
      'target_language': targetLanguage,
    });
    final translation = payload['translation'];
    if (translation is! String || translation.trim().isEmpty) {
      throw const OnlineServiceException(
        'O serviço devolveu uma tradução inválida.',
        code: 'invalid_response',
      );
    }
    return translation;
  }
}
