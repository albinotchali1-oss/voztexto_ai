# VozTexto AI

Aplicativo Flutter multimédia com funcionamento local (biblioteca SAF, reprodutor em segundo plano e conversor FFmpeg) e serviços online (transcrição e tradução via FastAPI + Groq). O desenvolvimento prioritário é para Android.

## Estado atual

- Sistema visual azul cinematográfico com temas claro, escuro e automático do sistema persistentes.
- Navegação principal com quatro destinos (**Início**, **Biblioteca**, **Conversor** e **Transcrição**), mini-reprodutor fixo e **Definições**.
- Biblioteca multimédia local baseada em Android Storage Access Framework (SAF) com favoritos e playlists.
- Reprodutor centralizado de áudio, vídeo e áudio direto de vídeos com fila e notificação Android em segundo plano.
- Conversor local de vídeo MP4 e áudio para **MP3**, **OGG Vorbis** e **Opus**, com seleção de bitrate e cancelamento seguro.
- Transcrição online (`whisper-large-v3-turbo`) por envio em fluxo, exportação/cópia e tradução online (`openai/gpt-oss-20b`) através de FastAPI + Groq.
- Não há fallback automático entre fornecedores nem transcrição local.

## Documentação técnica

- [Arquitetura](docs/ARCHITECTURE.md)
- [Funcionalidades](docs/FEATURES.md)
- [Sistema visual](docs/DESIGN_SYSTEM.md)
- [Plano de implementação](docs/IMPLEMENTATION_PLAN.md)
- [Testes e verificação](docs/TESTING.md)

## Organização

- `lib/core/`: tema, paleta de cores, cliente HTTP em fluxo e armazenamento seguro de token.
- `lib/features/home/`: página inicial com acesso aos módulos e estado da reprodução atual.
- `lib/features/library/`: biblioteca multimédia SAF, favoritos e playlists.
- `lib/features/player/`: reprodutor centralizado, fila, reprodução em segundo plano e mini-reprodutor.
- `lib/features/converter/`: seleção de vídeo MP4 / áudio, pré-visualização, FFmpeg e armazenamento SAF.
- `lib/features/transcription/` e `lib/features/translation/`: transcrição e tradução online.
- `lib/features/settings/`: definições de tema, token da API, estado do serviço online e pasta de destino.
- `lib/shared/`: navegação principal e modelos partilhados.
- `backend/`: API FastAPI separada do aplicativo Flutter.

## Backend FastAPI

Consulte `backend/README.md` para os detalhes completos.

Dependências Python:

```text
fastapi
uvicorn[standard]
groq
python-multipart
python-dotenv
pydantic
pydantic-settings
```

Instalação e execução no Parrot OS:

```bash
cd /home/tchali/Meus-projetos/voztexto_ai/backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements.txt
cp -n .env.example .env
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Configure `GROQ_API_KEY` apenas no ficheiro local `backend/.env`. O ficheiro
`.env` está protegido pelo `.gitignore`.

Verificação básica:

```bash
curl http://127.0.0.1:8000/health
curl -F "file=@/caminho/para/audio.mp3" -F "language=pt" http://127.0.0.1:8000/api/transcriptions
```

## Aplicativo Flutter

Para o Android emulado:

```bash
cd /home/tchali/Meus-projetos/voztexto_ai
flutter pub get
flutter run --dart-define=VOZTEXTO_API_BASE_URL=http://10.0.2.2:8000
```

Para um telefone físico na mesma rede do Parrot OS:

```bash
cd /home/tchali/Meus-projetos/voztexto_ai
flutter pub get
flutter run --dart-define=VOZTEXTO_API_BASE_URL=http://IP_DO_PARROT:8000
```

Descubra o IP no Parrot OS com `hostname -I` e use um endereço da rede local.

## Segurança e limites

- A chave da Groq nunca fica no Flutter.
- Os ficheiros são enviados apenas ao backend próprio e encaminhados à Groq.
- Os ficheiros não são guardados permanentemente pelo backend.
- HTTP 429 é apresentado como `free_limit_reached`.
- Ao atingir o limite gratuito, a aplicação informa para aguardar a renovação;
  não tenta outro fornecedor nem repete automaticamente o pedido.