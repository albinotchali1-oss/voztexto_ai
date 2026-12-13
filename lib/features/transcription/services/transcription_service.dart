import 'dart:io';

import '../../../core/services/online_api_client.dart';
import '../models/transcription_result.dart';

class TranscriptionException implements Exception {
  const TranscriptionException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class TranscriptionService {
  TranscriptionService({String? baseUrl, OnlineApiClient? client})
    : _client = client ?? OnlineApiClient(baseUrl: baseUrl);

  final OnlineApiClient _client;

  Future<TranscriptionResult> transcribe({
    required File file,
    required String language,
  }) async {
    try {
      final payload = await _client.postFile(
        '/api/transcriptions',
        file: file,
        fields: {'language': language},
      );
      return TranscriptionResult.fromJson(payload);
    } on OnlineServiceException catch (error) {
      throw TranscriptionException(error.message, code: error.code);
    }
  }
}
