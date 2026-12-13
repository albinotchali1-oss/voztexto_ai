# Arquitetura — VozTexto AI 2.0

## Visão geral

O **VozTexto AI** segue uma arquitetura modular dividida em dois blocos funcionais independentes, ligados a uma camada nativa Android (SAF e `audio_service`) e a um backend HTTP separado em FastAPI:

```text
+-------------------------------------------------------------------+
|                        VozTextoApp (Flutter)                      |
|  MainNavigation (4 destinos + MiniPlayerBar + SettingsPage)       |
+-------------------------------+-----------------------------------+
|     Bloco 1 — Local/Offline   |     Bloco 2 — Serviços Online     |
|  - home/                      |  - transcription/                 |
|  - library/ (SAF + prefs)     |  - translation/                   |
|  - player/ (just_audio +      |  - OnlineApiClient                |
|    audio_service + video)     |  - ApiCredentialStore             |
|  - converter/ (FFmpegKit +    |                                   |
|    AudioStorageService)       |                                   |
|  - settings/                  |                                   |
+-------------------------------+-----------------------------------+
|                   Camada Nativa Android                           |
|  MainActivity (AudioServiceActivity) + MethodChannel SAF          |
+-------------------------------------------------------------------+
                                |
                                v HTTP(S) + Bearer Token
+-------------------------------------------------------------------+
|                    Backend FastAPI (backend/)                     |
|  /health  |  /api/transcriptions  |  /api/translations            |
|  Groq API: whisper-large-v3-turbo | openai/gpt-oss-20b            |
+-------------------------------------------------------------------+
```

## Estrutura de pastas (`lib/`)

- `lib/main.dart`: ponto de entrada `VozTextoApp`, gestão e persistência do `ThemeMode` em `SharedPreferences` (`'theme_mode'`).
- `lib/core/`:
  - `constants/app_colors.dart`: paleta cinematográfica azul (`AppColors`).
  - `config/app_theme.dart`: temas Material 3 `AppTheme.light` e `AppTheme.dark`.
  - `services/online_api_client.dart`: cliente HTTP com suporte a GET/POST JSON, upload multipart em fluxo (`file.openRead()`, limite de 25 MB), cabeçalho Bearer opcional e mapeamento de erros (`OnlineServiceException`).
  - `services/api_credential_store.dart`: persistência segura do token da API através de `flutter_secure_storage`.
- `lib/shared/`:
  - `main_navigation.dart`: `Scaffold` com `IndexedStack` para 4 destinos (`Início`, `Biblioteca`, `Conversor`, `Transcrição`), `MiniPlayerBar` permanente quando há reprodução e acesso às `Definições`.
  - `models/app_section.dart`: metadados e ícones das secções.
- `lib/features/`:
  - `home/presentation/home_page.dart`: ecrã inicial com identidade, estado da reprodução atual (quando ativa) e atalhos para os módulos.
  - `library/`: `MediaLibraryService` (importação SAF recursiva com permissões persistentes, favoritos e playlists) e `LibraryPage`.
  - `player/`: `MediaTrack`, `MediaPlaybackService` (`BaseAudioHandler` + `QueueHandler` + `SeekHandler` com `AudioPlayer` de `just_audio`), `PlayerScreen` (áudio e vídeo sincronizado) e `MiniPlayerBar`.
  - `converter/`: `AudioConverterService` (`FFmpegKit` / `FFprobeKit`), `AudioStorageService` (criação, abertura e remoção via SAF/diretório local), `VideoPickerService` (galeria, ficheiros e pasta de vídeos) e `ConverterScreen`.
  - `transcription/`: `TranscriptionPage` (separadores `Transcrição` e `Tradução`), `TranscriptionScreen`, `TranscriptionService` e `TranscriptionResult`.
  - `translation/`: `TranslationScreen` e `TranslationService`.
  - `settings/`: `SettingsPage` (tema, token seguro, verificação `/health` e pasta de destino do conversor).

## Integração Android nativa

- [MainActivity.kt](file:///home/tchali/Meus-projetos/voztexto_ai/android/app/src/main/kotlin/com/example/voztexto_ai/MainActivity.kt) estende `AudioServiceActivity` e expõe o `MethodChannel` `'com.example.voztexto_ai/output_directory'`:
  - `pickOutputDirectory` / `getDirectoryName`: `Intent.ACTION_OPEN_DOCUMENT_TREE` com permissões persistentes de leitura e escrita.
  - `createOutputDocument` / `deleteOutputDocument` / `openOutputDocument`: gestão de ficheiros de saída via `DocumentsContract`.
  - `pickMediaFolder` / `pickVideoFolder`: listagem recursiva em thread secundária de documentos de áudio e vídeo com `takePersistableUriPermission`.
- [AndroidManifest.xml](file:///home/tchali/Meus-projetos/voztexto_ai/android/app/src/main/AndroidManifest.xml) declara `INTERNET`, `WAKE_LOCK`, `FOREGROUND_SERVICE` e `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, bem como `AudioService` e `MediaButtonReceiver`.
- [build.gradle.kts](file:///home/tchali/Meus-projetos/voztexto_ai/android/app/build.gradle.kts) define `minSdk = 24`.
- O tráfego HTTP não cifrado (`usesCleartextTraffic`) está desativado em release (`false`) e ativo apenas em debug ([debug/AndroidManifest.xml](file:///home/tchali/Meus-projetos/voztexto_ai/android/app/src/debug/AndroidManifest.xml)) para desenvolvimento local.

## Segurança

- A chave `GROQ_API_KEY` nunca é incluída no código Flutter nem no APK; reside apenas no ambiente do backend (`backend/.env`).
- O token opcional de acesso ao backend (`VOZTEXTO_API_TOKEN`) é guardado no dispositivo via `flutter_secure_storage` e nunca em `SharedPreferences`.
- Os ficheiros enviados para transcrição não são guardados permanentemente pelo backend.
