enum MediaKind { audio, video }

class MediaTrack {
  const MediaTrack({
    required this.uri,
    required this.title,
    required this.kind,
  });

  final String uri;
  final String title;
  final MediaKind kind;

  Map<String, Object?> toJson() => {
    'uri': uri,
    'title': title,
    'kind': kind.name,
  };

  factory MediaTrack.fromJson(Map<String, dynamic> json) => MediaTrack(
    uri: json['uri'] as String,
    title: json['title'] as String,
    kind: MediaKind.values.firstWhere(
      (kind) => kind.name == json['kind'],
      orElse: () => MediaKind.audio,
    ),
  );
}
