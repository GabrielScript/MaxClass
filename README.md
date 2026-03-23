# MaxClass - Transforme Áudio em Aprendizado Ativo

**MaxClass** é um SaaS mobile (Android) que transforma áudios de aulas, reuniões e pesquisas em materiais de estudo completos: transcrições, resumos, flashcards, mapas mentais e repetição espaçada — tudo alimentado por IA.

---

## Arquitetura do Sistema

```
┌─────────────────┐     ┌──────────────────────────────────────────────┐
│  Flutter App     │     │              Backend (FastAPI)               │
│  (Android)       │────▶│                                              │
│                  │     │  ┌─────────┐  ┌─────────┐  ┌────────────┐  │
│  • Login/Registro│     │  │ Auth    │  │ Upload  │  │ Sessions   │  │
│  • Gravação      │     │  │ Router  │  │ Router  │  │ Router     │  │
│  • Dashboard     │     │  └────┬────┘  └────┬────┘  └─────┬──────┘  │
│  • Estudo        │     │       │            │              │         │
│  • Flashcards    │     │  ┌────▼────────────▼──────────────▼──────┐  │
│  • Mapa Mental   │     │  │         PostgreSQL (asyncpg)         │  │
│  • Rep. Espaçada │     │  └──────────────────────────────────────┘  │
└─────────────────┘     └──────────────┬───────────────────────────────┘
                                       │
                        ┌──────────────▼───────────────┐
                        │     Celery Pipeline (Redis)   │
                        │                               │
                        │  Task 1: Pré-processamento    │
                        │  Task 2: Transcrição (RunPod) │
                        │  Task 3: NLP/Resumo (DeepSeek)│
                        │  Task 4: Assets (Flashcards,  │
                        │          Mapa Mental, PDF)     │
                        │  Task 5: Notificação (FCM)    │
                        └───────────────────────────────┘
```

### Stack Tecnológico

| Camada | Tecnologia |
|--------|------------|
| **Mobile** | Flutter 3.x + Dart ≥3.3, Riverpod, GoRouter, Dio |
| **API** | FastAPI + Uvicorn (async) |
| **Banco de Dados** | PostgreSQL + SQLAlchemy 2.0 (asyncpg) |
| **Fila de Tarefas** | Celery 5.3 + Redis |
| **Storage** | Google Cloud Storage (presigned URLs) |
| **Transcrição** | Whisper-large-v3 via RunPod Serverless |
| **NLP/Resumo** | DeepSeek API |
| **Notificações** | Firebase Cloud Messaging (FCM) |
| **Deploy** | Docker Compose (5 serviços) |

---

## Estrutura do Projeto

```
SaaS Startup/
├── app/                          # Backend FastAPI
│   ├── main.py                   # Entry point + CORS + lifespan
│   ├── config.py                 # Settings (Pydantic BaseSettings)
│   ├── database.py               # Async engine + session factory
│   ├── models/
│   │   ├── user.py               # User ORM (bcrypt password hash)
│   │   └── session.py            # AudioSession, AudioChunk, SessionReport
│   ├── schemas/
│   │   └── auth_schemas.py       # Pydantic schemas (register/login)
│   ├── routers/
│   │   ├── auth.py               # /register, /token, /refresh, /me
│   │   ├── upload.py             # Presigned URL + chunk upload
│   │   ├── sessions.py           # CRUD de sessões de áudio
│   │   ├── webhooks.py           # Callback do RunPod
│   │   ├── sync.py               # Sincronização de relatórios
│   │   └── ws_status.py          # WebSocket para status em tempo real
│   ├── services/
│   │   ├── auth.py               # JWT + bcrypt
│   │   ├── storage.py            # Google Cloud Storage
│   │   ├── notification.py       # Firebase FCM
│   │   ├── deepseek_summarizer.py # Geração de resumos via IA
│   │   ├── flashcard_generator.py # Geração de .apkg (Anki)
│   │   ├── mindmap_generator.py  # Mapa mental (Mermaid.js)
│   │   └── audio_enhancer.py     # Pré-processamento de áudio
│   └── workers/
│       ├── celery_app.py         # Configuração Celery + filas
│       └── tasks.py              # Pipeline de 5 tarefas
├── maxclass_app/                 # App Flutter (Android)
│   └── lib/
│       ├── main.dart             # Entry point
│       ├── app.dart              # MaterialApp + tema
│       ├── core/
│       │   ├── network/          # Dio client + interceptor de auth
│       │   ├── router/           # GoRouter (5 rotas)
│       │   ├── storage/          # FlutterSecureStorage (tokens)
│       │   └── theme/            # Design system (gold/dark)
│       ├── features/
│       │   ├── auth/             # Login (data + presentation + providers)
│       │   ├── home/             # Dashboard
│       │   ├── recording/        # Gravação de áudio
│       │   ├── study/            # Visualização de materiais
│       │   └── splash/           # Splash screen
│       └── shared/widgets/       # GoldButton, GoldTextField
├── alembic/                      # Migrações do banco
├── infrastructure/               # Scripts de infra
├── tests/                        # Testes (pytest-asyncio)
├── docker-compose.yml            # 5 serviços containerizados
├── Dockerfile.api                # Build da API
└── requirements.txt              # Dependências Python
```

---


## Como Executar

### Backend

```bash
# 1. Configurar variáveis de ambiente
cp .env.example .env
# Editar .env com suas chaves

# 2. Subir com Docker Compose
docker-compose up --build

# 3. Acessar
# API:     http://localhost:8000
# Docs:    http://localhost:8000/docs
# Flower:  http://localhost:5555
```

### Mobile (Flutter)

```bash
cd maxclass_app

# 1. Instalar dependências
flutter pub get

# 2. Configurar Firebase
flutterfire configure

# 3. Rodar no emulador Android
flutter run
```

### Testes

```bash
# Backend
pytest tests/ -v --asyncio-mode=auto

# Flutter
cd maxclass_app && flutter test
```

---

## Estrutura do Pipeline de Processamento

```
Áudio gravado pelo usuário
    │
    ▼
[Upload Chunked] ──▶ Google Cloud Storage
    │
    ▼
[Task 1: Pré-processamento]
    • Download dos chunks
    • Reassembly do áudio
    • Noise reduction + normalização
    • Re-upload do áudio limpo
    │
    ▼
[Task 2: Transcrição]
    • Envio para RunPod (Whisper-large-v3)
    • Aguarda webhook de conclusão
    │
    ▼
[Task 3: NLP/Resumo]
    • Envio da transcrição para DeepSeek
    • Geração de relatório Markdown
    • Extração de tópicos e conceitos-chave
    │
    ▼
[Task 4: Geração de Assets]
    • Flashcards (.apkg formato Anki)
    • Mapa Mental (Mermaid.js → HTML)
    • PDF do resumo
    │
    ▼
[Task 5: Notificação]
    • Push notification via FCM
    • Broadcast via WebSocket
    │
    ▼
Materiais prontos para estudo!
```

---

## Licença

Projeto proprietário. Todos os direitos reservados.
