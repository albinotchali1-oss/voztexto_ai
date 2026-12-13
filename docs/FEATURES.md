# Funcionalidades — VozTexto AI 2.0

## Bloco 1 — Processamento local e offline

Funciona integralmente sem ligação à Internet.

### 1. Início e Navegação (`HomePage` e `MainNavigation`)
- Barra de navegação inferior com 4 destinos: **Início**, **Biblioteca**, **Conversor** e **Transcrição**.
- Estado persistente dos separadores com `IndexedStack`.
- Acesso rápido a **Definições** na barra superior.
- Cartão de **Reprodução atual** na `HomePage` e barra fixa `MiniPlayerBar` acima da navegação sempre que existe uma fila ativa.

### 2. Biblioteca Multimédia (`LibraryPage` e `MediaLibraryService`)
- Exploração de pastas via Android Storage Access Framework (SAF) com permissões persistentes.
- Identificação automática de ficheiros de áudio (`.aac`, `.aiff`, `.alac`, `.flac`, `.m4a`, `.mp3`, `.oga`, `.ogg`, `.opus`, `.wav`, `.wma`) e vídeo (`.3gp`, `.avi`, `.m4v`, `.mkv`, `.mov`, `.mp4`, `.mpeg`, `.mpg`, `.mts`, `.ts`, `.webm`).
- Armazenamento de referências (URIs SAF) em `SharedPreferences` sem duplicar ficheiros.
- Separadores: **Tudo**, **Favoritos** e **Playlists** (criação, adição direta a partir das faixas e eliminação).

### 3. Reprodutor Multimédia (`PlayerScreen` e `MediaPlaybackService`)
- Reprodução de ficheiros de áudio e vídeo, além de reprodução direta apenas da faixa de áudio de vídeos sem conversão permanente.
- Controlos: reproduzir, pausar, avançar 10 s, recuar 10 s, barra de progresso interativa, volume e fila de reprodução.
- Reprodução em segundo plano com controlos na notificação Android via `audio_service` e gestão de interrupções de áudio (`handleInterruptions: true`).
- Funcionalidades excluídas por definição de produto: legendas, alteração da velocidade de reprodução e histórico de reprodução.

### 4. Conversor Multimédia (`ConverterScreen`, `AudioConverterService`, `AudioStorageService`)
- Conversão local de **Vídeo MP4** (galeria ou ficheiros) e **Ficheiros de áudio** (`.aac`, `.aiff`, `.flac`, `.m4a`, `.mp3`, `.oga`, `.ogg`, `.opus`, `.wav`, `.wma`).
- Pré-visualização integrada do vídeo selecionado antes da conversão.
- Formatos de saída suportados:
  - **MP3** (`libmp3lame`, `128k`, `192k`, `320k`)
  - **OGG Vorbis** (`libvorbis`, `96k`, `128k`, `192k`)
  - **Opus** (`libopus`, `96k`, `128k`, `160k`)
- Escolha persistente da pasta de destino via Android SAF (ou seletor de diretório fora do Android).
- Barra de progresso baseada na duração lida por `FFprobeKit`, cancelamento seguro (`FFmpegKit.cancel`) e limpeza automática do ficheiro parcial em caso de cancelamento ou erro.
- Secção auxiliar para ouvir diretamente a faixa de áudio de pastas de vídeos sem criar novos ficheiros.

### 5. Definições (`SettingsPage`)
- Alternância persistente entre tema **Sistema**, **Claro** e **Escuro**.
- Configuração segura do token de acesso à API (`ApiCredentialStore`).
- Verificação em tempo real do estado do serviço online (`GET /health`).
- Consulta e alteração da pasta de destino do conversor.
- Informação de privacidade e identificação da aplicação.

---

## Bloco 2 — Serviços online

Requer ligação ao backend FastAPI configurado via `VOZTEXTO_API_BASE_URL`.

### 6. Transcrição Online (`TranscriptionScreen` e `TranscriptionService`)
- Seleção de ficheiros de áudio ou vídeo compatíveis (`.flac`, `.mp3`, `.mp4`, `.mpeg`, `.mpga`, `.m4a`, `.ogg`, `.wav`, `.webm`, máximo 25 MB).
- Envio em fluxo (`multipart/form-data`) sem carregar o ficheiro inteiro em memória no cliente Dart.
- Seleção de idioma (`pt` ou `en`) e encaminhamento ao modelo fixo `whisper-large-v3-turbo` na API Groq.
- Cópia para a área de transferência, exportação como `transcricao.txt` (`SharePlus`) e envio direto do texto para o separador **Tradução**.
- Tratamento explícito de erros e limites gratuitos (`HTTP 429` → `free_limit_reached`), preservando o ficheiro original sem simular resultados.

### 7. Tradução Online (`TranslationScreen` e `TranslationService`)
- Tradução bidirecional entre Português (`pt`) e Inglês (`en`) até 20 000 caracteres via `POST /api/translations` (modelo `openai/gpt-oss-20b` no backend Groq).
- Inversão rápida de idiomas, reutilização do texto transcrito, cópia e exportação como `traducao.txt`.

---

## Limitações conhecidas

- A compatibilidade de reprodução e conversão depende dos codecs incluídos no dispositivo Android e no pacote `ffmpeg_kit_flutter_new_audio` (`lame`, `libvorbis`, `opus`, etc.).
- Os ficheiros para transcrição online não podem exceder **25 MB** (limite imposto no cliente e no backend).
- A reprodução de vídeo no `PlayerScreen` utiliza `VideoPlayerController.networkUrl` sincronizado com `MediaPlaybackService` e requer validação manual em dispositivo Android real com URIs SAF `content://`.
