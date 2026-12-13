# Testes e Verificação — VozTexto AI 2.0

## Cobertura automatizada

### 1. Testes unitários de serviços e modelos
- [test/services_test.dart](file:///home/tchali/Meus-projetos/voztexto_ai/test/services_test.dart):
  - Serialização e desserialização de `MediaTrack` com fallback seguro para `MediaKind.audio`.
  - Gestão persistente de favoritos e playlists em `MediaLibraryService` (com `SharedPreferences.setMockInitialValues`).
  - Mapeamento de codecs, extensões e MIME types em `AudioOutputFormat` (`mp3`, `ogg`, `opus`).
- [test/online_api_client_test.dart](file:///home/tchali/Meus-projetos/voztexto_ai/test/online_api_client_test.dart) (com `HttpServer` local em `127.0.0.1`):
  - Envio de autorização `Bearer` e resposta `GET /health` em `OnlineApiClient.getJson`.
  - Envio multipart em fluxo no `TranscriptionService.transcribe` e interpretação de `TranscriptionResult`.
  - Validação de ficheiro vazio (`empty_file`) e limite de tamanho (`file_too_large`) em `OnlineApiClient.postFile`.
  - Tradução via `TranslationService.translate`, validação de texto vazio (`empty_text`) e tratamento de `HTTP 429` (`free_limit_reached`).

### 2. Testes de widgets
- [test/widget_test.dart](file:///home/tchali/Meus-projetos/voztexto_ai/test/widget_test.dart):
  - Navegação principal com 4 destinos (`Início`, `Biblioteca`, `Conversor`, `Transcrição`) e ausência de `Histórico`.
  - Ecrã `Definições`: alternância de tema (`Sistema`, `Claro`, `Escuro`), persistência em `SharedPreferences`, estado do serviço online e pasta de destino do conversor.
  - Ecrã `Biblioteca`: separadores `Tudo`, `Favoritos`, `Playlists` e fluxo completo de criação de playlist sem erro de ciclo de vida do `TextEditingController`.
  - Ecrã `Conversor`: alternância entre `Vídeo MP4` (modal `Galeria`/`Arquivos`) e `Áudio` (`Selecionar ficheiro de áudio`), pasta de destino e secção de áudio direto de pasta de vídeos.
  - Ecrã `Transcrição`: separadores `Transcrição` e `Tradução` e presença dos controlos principais.

## Verificações executadas

| Verificação | Comando | Resultado observado |
| :--- | :--- | :--- |
| Análise estática Dart/Flutter | `flutter analyze` | Aprovado sem problemas (`No issues found!`) |
| Formatação Dart | `dart format lib/ test/` | Conforme em todos os ficheiros analisados |
| Suíte de testes Flutter | `flutter test` | 12 testes aprovados em `test/services_test.dart`, `test/online_api_client_test.dart` e `test/widget_test.dart` |
| Sintaxe do backend Python | `python3 -m py_compile backend/app/**/*.py` | Código de saída `0`, sem erros |
| Build Android Debug | `flutter build apk --debug` | Concluído com sucesso (`build/app/outputs/flutter-apk/app-debug.apk`) |

## Roteiro de validação manual em dispositivo Android (pendente do utilizador)

Os testes em ambiente desktop/VM não executam codecs nativos Android nem Android SAF real; valide num dispositivo Android físico:

1. **Biblioteca SAF**: importar uma pasta com áudios e vídeos, fechar e reabrir a app, confirmar manutenção das referências, marcar favoritos e criar/adicionar faixas a uma playlist.
2. **Reprodutor e segundo plano**: reproduzir áudio, vídeo e áudio direto de vídeos; bloquear o ecrã e verificar controlos na notificação Android e comportamento durante interrupções (ex.: chamada ou outro áudio).
3. **Conversor FFmpeg + SAF**:
   - Escolher pasta de destino SAF.
   - Converter um vídeo MP4 para **MP3**, **OGG Vorbis** e **Opus** com diferentes bitrates e abrir o ficheiro gerado.
   - Selecionar um ficheiro de áudio (ex.: WAV/M4A/FLAC) no modo **Áudio** e convertê-lo para MP3/OGG/Opus.
   - Cancelar uma conversão a meio e confirmar que o ficheiro parcial é removido da pasta SAF.
4. **Modo avião (Bloco 1)**: ativar modo avião e confirmar que Início, Biblioteca, Reprodutor, Conversor e Definições continuam operacionais.
5. **Serviços online (Bloco 2)**: com o backend FastAPI em execução e `VOZTEXTO_API_BASE_URL` configurado, testar **Verificar** estado em Definições, transcrever um áudio (`pt`/`en`), copiar/exportar, encaminhar para **Tradução** e inverter idiomas.
