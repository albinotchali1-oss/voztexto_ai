import 'dart:async';

import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit_config.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';

/// Formatos de áudio suportados para conversão local.
enum AudioOutputFormat {
  mp3('MP3', 'mp3', 'libmp3lame', 'audio/mpeg'),
  ogg('OGG Vorbis', 'ogg', 'libvorbis', 'audio/ogg'),
  opus('Opus', 'opus', 'libopus', 'audio/opus');

  const AudioOutputFormat(
    this.label,
    this.extension,
    this.codec,
    this.mimeType,
  );

  final String label;
  final String extension;
  final String codec;
  final String mimeType;
}

/// Exceção lançada quando a conversão é cancelada pelo utilizador.
class ConversionCancelledException implements Exception {
  const ConversionCancelledException();
}

/// Serviço responsável pela extração e conversão local de áudio com FFmpeg.
class AudioConverterService {
  int? _activeSessionId;
  bool _cancelRequested = false;

  /// Solicita o cancelamento seguro da sessão FFmpeg em curso.
  Future<void> cancel() async {
    _cancelRequested = true;
    final sessionId = _activeSessionId;
    if (sessionId != null) await FFmpegKit.cancel(sessionId);
  }

  /// Converte um ficheiro de vídeo ou áudio para o formato e qualidade escolhidos.
  Future<void> convertToAudio({
    required String inputPath,
    required String outputPath,
    required void Function(double? progress) onProgress,
    AudioOutputFormat format = AudioOutputFormat.mp3,
    String bitrate = '192k',
  }) async {
    _cancelRequested = false;
    _activeSessionId = null;

    try {
      final resolvedInput = inputPath.startsWith('content://')
          ? (await FFmpegKitConfig.getSafParameterForRead(inputPath)) ??
                inputPath
          : inputPath;

      final informationSession = await FFprobeKit.getMediaInformation(
        resolvedInput,
      );
      if (_cancelRequested) {
        throw const ConversionCancelledException();
      }
      final durationSeconds = double.tryParse(
        informationSession.getMediaInformation()?.getDuration() ?? '',
      );

      final completed = Completer<dynamic>();
      final runningSession = await FFmpegKit.executeWithArgumentsAsync(
        [
          '-y',
          '-i',
          resolvedInput,
          '-vn',
          '-c:a',
          format.codec,
          '-b:a',
          bitrate,
          outputPath,
        ],
        (session) {
          if (!completed.isCompleted) completed.complete(session);
        },
        null,
        (statistics) {
          final duration = durationSeconds;
          final progress = duration != null && duration > 0
              ? (statistics.getTime() / 1000 / duration).clamp(0.0, 1.0)
              : null;
          onProgress(progress);
        },
      );

      _activeSessionId = runningSession.getSessionId();
      if (_cancelRequested && _activeSessionId != null) {
        await FFmpegKit.cancel(_activeSessionId);
      }

      final session = await completed.future;
      final returnCode = await session.getReturnCode();
      if (_cancelRequested || ReturnCode.isCancel(returnCode)) {
        throw const ConversionCancelledException();
      }

      if (ReturnCode.isSuccess(returnCode)) {
        onProgress(1);
        return;
      }

      final logs = await session.getLogs();
      final details = logs.isNotEmpty
          ? logs.last.getMessage()
          : 'Sem detalhes disponíveis.';
      throw Exception('A conversão falhou. $details');
    } finally {
      _activeSessionId = null;
      _cancelRequested = false;
    }
  }
}
