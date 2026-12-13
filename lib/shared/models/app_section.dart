import 'package:material_ui/material_ui.dart';

enum AppSection {
  home,
  library,
  converter,
  transcription,
  translation,
  history;

  String get title => switch (this) {
    AppSection.home => 'Início',
    AppSection.library => 'Biblioteca',
    AppSection.converter => 'Conversor',
    AppSection.transcription => 'Transcrição',
    AppSection.translation => 'Tradução',
    AppSection.history => 'Histórico',
  };

  String get subtitle => switch (this) {
    AppSection.home => 'O seu espaço multimédia',
    AppSection.library => 'Os seus ficheiros e favoritos',
    AppSection.converter => 'Conversão local de áudio e vídeo',
    AppSection.transcription => 'Transforme áudio em texto online',
    AppSection.translation => 'Tradução de textos',
    AppSection.history => 'Trabalhos anteriores',
  };

  IconData get icon => switch (this) {
    AppSection.home => Icons.home_rounded,
    AppSection.library => Icons.video_library_rounded,
    AppSection.converter => Icons.swap_horiz_rounded,
    AppSection.transcription => Icons.graphic_eq_rounded,
    AppSection.translation => Icons.translate_rounded,
    AppSection.history => Icons.history_rounded,
  };

  String get description => switch (this) {
    AppSection.home => 'O seu espaço multimédia.',
    AppSection.library => subtitle,
    AppSection.converter => subtitle,
    AppSection.transcription => subtitle,
    AppSection.translation => subtitle,
    AppSection.history => subtitle,
  };

  Color get color => const Color(0xFF2563EB);
}
