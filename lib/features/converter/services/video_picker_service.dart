import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class SelectedVideo {
  const SelectedVideo({
    required this.path,
    required this.name,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final int sizeBytes;
}

class VideoAudioTrack {
  const VideoAudioTrack({required this.path, required this.name});

  final String path;
  final String name;
}

class VideoPickerService {
  VideoPickerService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;
  static const _channel = MethodChannel(
    'com.example.voztexto_ai/output_directory',
  );

  static const _videoExtensions = {
    '3gp',
    'avi',
    'm4v',
    'mkv',
    'mov',
    'mp4',
    'mpeg',
    'mpg',
    'mts',
    'ts',
    'webm',
  };

  Future<SelectedVideo?> pickFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video == null) return null;

    return SelectedVideo(
      path: video.path,
      name: video.name,
      sizeBytes: await video.length(),
    );
  }

  Future<SelectedVideo?> pickFromFiles() async {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['mp4'],
    );
    if (result == null) return null;

    final path = result.path;
    if (path == null) {
      throw Exception('Não foi possível acessar o vídeo selecionado.');
    }

    return SelectedVideo(
      path: path,
      name: result.name,
      sizeBytes: await File(path).length(),
    );
  }

  Future<List<VideoAudioTrack>?> pickVideoFolder() async {
    if (Platform.isAndroid) {
      final result = await _channel.invokeListMethod<Map<Object?, Object?>>(
        'pickVideoFolder',
      );
      if (result == null) return null;
      return result
          .map(
            (item) => VideoAudioTrack(
              path: item['uri']! as String,
              name: item['name']! as String,
            ),
          )
          .toList();
    }

    final directoryUri = await FilePicker.pickDirectory(
      dialogTitle: 'Escolha uma pasta com vídeos',
    );
    if (directoryUri == null) return null;

    final directory = Directory(directoryUri.toFilePath());
    final tracks = <VideoAudioTrack>[];
    await for (final entity in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is! File ||
          !_videoExtensions.contains(
            entity.path.split('.').last.toLowerCase(),
          )) {
        continue;
      }
      tracks.add(
        VideoAudioTrack(path: entity.path, name: entity.uri.pathSegments.last),
      );
    }
    tracks.sort(
      (first, second) =>
          first.name.toLowerCase().compareTo(second.name.toLowerCase()),
    );
    return tracks;
  }
}
