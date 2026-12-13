# Plano de Implementação — VozTexto AI 2.0

## Estado das fases

| Fase | Âmbito | Estado | Resumo do realizado |
| :--- | :--- | :--- | :--- |
| **Fase 0** | Auditoria | Concluída | Inventário de código, `pubspec.yaml`, configuração Android, backend e estado Git. |
| **Fase 1** | Sistema visual e navegação | Concluída | Paleta azul (`AppColors`, `AppTheme`), temas claro/escuro/sistema persistentes, `MainNavigation` (4 destinos), `HomePage` com estado da reprodução atual e `SettingsPage`. |
| **Fase 2** | Biblioteca multimédia | Concluída | Exploração SAF recursiva em thread secundária (`MainActivity.kt`), `MediaLibraryService`, favoritos e playlists persistentes, associação imediata ao criar primeira playlist. |
| **Fase 3** | Reprodutor multimédia | Concluída | `MediaPlaybackService` (`just_audio` + `audio_service`), `PlayerScreen` com fila/volume/progresso/vídeo, `MiniPlayerBar`, reprodução em segundo plano e notificação Android. |
| **Fase 4** | Conversor multimédia | Concluída | Seleção de Vídeo MP4 e Áudio em `ConverterScreen`, formatos `MP3`/`OGG Vorbis`/`Opus`, escolha de bitrate, progresso `FFprobeKit`, cancelamento seguro `FFmpegKit.cancel`, proteção na limpeza SAF e listagem de pasta de vídeos em thread secundária. |
| **Fase 5** | Serviços online e ajustes | Concluída | Envio em fluxo (`OnlineApiClient.postFile`), verificação de saúde (`getJson('/health')`), transcrição Groq (`whisper-large-v3-turbo`), tradução Groq (`openai/gpt-oss-20b`), armazenamento seguro de token (`flutter_secure_storage`) e alinhamento visual azul em `TranscriptionScreen`. |
| **Fase 6** | Testes, build e documentação | Em conclusão | Testes unitários (`test/services_test.dart`), testes de widgets (`test/widget_test.dart`), análise estática, build Android APK debug e documentação técnica em `docs/` e `README.md`. |

## Requisitos Android e dependências principais

- `minSdk = 24` (necessário para `ffmpeg_kit_flutter_new_audio` e recursos modernos de `audio_service` / SAF).
- Permissões no manifesto: `INTERNET`, `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`.
- Validação manual pendente em dispositivo físico Android: reprodução SAF `content://` para vídeo/áudio em primeiro e segundo plano, conversão real para MP3/OGG/Opus em pasta SAF e ligação ao backend em rede local.
