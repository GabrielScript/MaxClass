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

## Status Atual de Desenvolvimento

### Backend (API) — ~75% completo

| Funcionalidade | Status | Observações |
|----------------|--------|-------------|
| Autenticação (JWT + bcrypt) | ✅ Completo | Login, registro, refresh token |
| Upload por chunks (presigned URLs) | ✅ Completo | GCS com URLs pré-assinadas |
| Pipeline de transcrição (Whisper) | ✅ Completo | RunPod serverless + webhook |
| Geração de resumos (DeepSeek) | ✅ Completo | Markdown + JSON estruturado |
| Geração de flashcards (.apkg) | ✅ Completo | Formato Anki via genanki |
| Geração de mapa mental | ✅ Completo | Mermaid.js + HTML + fallback |
| WebSocket de status | ✅ Completo | Atualizações em tempo real |
| Notificações push (FCM) | ✅ Completo | Firebase Cloud Messaging |
| Docker Compose | ✅ Completo | postgres, redis, api, worker, beat |
| Paginação de sessões | ❌ Ausente | Limite fixo de 20 |
| Rate limiting | ❌ Ausente | Sem proteção contra brute force |
| Geração de SRT | ❌ Ausente | Coluna existe, nunca populada |
| Testes completos | ⚠️ Parcial | Apenas auth testado |

### Mobile (Flutter) — ~25% completo

| Funcionalidade | Status | Observações |
|----------------|--------|-------------|
| Splash + verificação de token | ✅ Completo | Navega automaticamente |
| Tela de login | ✅ Completo | Validação + erro via SnackBar |
| Gerenciamento de tokens | ✅ Completo | SecureStorage + refresh automático |
| Tema/design system | ✅ Completo | Gold/dark premium |
| Navegação (GoRouter) | ✅ Completo | 5 rotas configuradas |
| Tela de registro | ❌ Ausente | Botão existe, sem tela |
| Dashboard com dados reais | ❌ Ausente | Dados mock hardcoded |
| Gravação de áudio | ❌ Ausente | UI mockup sem implementação |
| Upload de áudio | ❌ Ausente | Não implementado |
| Visualização de resumos | ❌ Ausente | Tab placeholder |
| Flashcards interativos | ❌ Ausente | Tab placeholder |
| Mapa mental visual | ❌ Ausente | Tab placeholder |
| Repetição espaçada | ❌ Ausente | Botões mockup |
| Chatbot de consulta | ❌ Ausente | Não iniciado |
| Visualização de PDFs | ❌ Ausente | Não iniciado |
| Notificações push | ❌ Ausente | Firebase não inicializado |
| Modo offline | ❌ Ausente | Não planejado |

---

## Problemas Críticos Identificados

### 🔴 Segurança (P0 — Corrigir Imediatamente)

1. **Chaves de API expostas no `.env`** — DEEPSEEK_API_KEY, RUNPOD_API_KEY, JWT_SECRET e EMAIL_PASSWORD estão em texto plano e podem estar no histórico do git. **Revogar e regenerar todas as chaves.**

2. **`.gitignore` não exclui `.env`** — O arquivo de secrets pode ser commitado acidentalmente.

3. **CORS configurado como `allow_origins=["*"]`** — Qualquer site pode fazer requisições à API. Restringir para domínios autorizados.

4. **Bypass de autorização no upload** (`app/routers/upload.py`) — O endpoint de presigned URL não verifica se o `user_id` é dono da sessão. Um usuário pode fazer upload em sessões de outros.

5. **`firebase-credentials.json` exposto** — Credenciais do Firebase no repositório.

### 🟡 Bugs Funcionais (P1)

6. **Mismatch `s3_key` vs `gcs_key`** (`app/routers/upload.py:60`) — Schema usa `s3_key` mas o model espera `gcs_key`. Causa AttributeError no upload.

7. **Base URL hardcoded no Flutter** (`api_client.dart`) — Fixada em `http://10.0.2.2:8000` (emulador Android). Precisa de configuração por ambiente.

8. **Sync engine recriado por task** (`app/workers/tasks.py`) — Cada task Celery cria uma nova engine SQLAlchemy em vez de reusar pool. Desperdiça memória.

9. **Sem timeout nas tasks Celery** — Tasks podem travar indefinidamente sem `time_limit`.

10. **Webhook sem validação HMAC** — RunPod callbacks não são autenticados. Qualquer pessoa pode simular um callback.

### 🟢 Melhorias (P2)

11. **Sem rate limiting** — Endpoints `/register` e `/token` vulneráveis a brute force.
12. **Sem paginação** — `list_sessions` retorna máximo 20 sem offset.
13. **Sem indexes no banco** — Faltam índices em `created_at` e `(user_id, status)`.
14. **Mensagens de erro misturam PT/EN** — Usar códigos de erro em vez de strings.
15. **Sem logging estruturado** — Logs em string sem correlation ID.
16. **Sem testes para upload, sessions, webhooks e tasks** — Cobertura apenas de auth.

---

## O que Falta para Finalizar o App

### Mobile — Funcionalidades Core

- [ ] **Tela de registro** — Formulário com nome, email, senha + confirmação
- [ ] **Gravação de áudio real** — Integrar plugin `record`, permissões, timer funcional
- [ ] **Upload chunked** — Dividir áudio em chunks, obter presigned URLs, fazer upload para GCS
- [ ] **Dashboard dinâmico** — Consumir API `/sessions`, listar com status em tempo real (WebSocket)
- [ ] **Visualização de resumos** — Renderizar Markdown retornado pela API
- [ ] **Flashcards interativos** — Carousel com flip animation, importação .apkg
- [ ] **Mapa mental visual** — Renderizar Mermaid.js ou usar widget de árvore
- [ ] **Repetição espaçada** — Algoritmo SM-2, scheduling local, notificações push
- [ ] **Chatbot de consulta** — Interface de chat integrada com DeepSeek para consultar materiais
- [ ] **Visualização de PDFs** — Abrir/renderizar PDFs gerados pelo backend
- [ ] **Notificações push** — Configurar Firebase, enviar FCM token ao backend
- [ ] **Tela de perfil/configurações** — Gerenciar conta, preferências
- [ ] **Modo offline** — Cache local com Hive/Isar para materiais já baixados

### Backend — Ajustes Necessários

- [ ] Corrigir mismatch `s3_key`/`gcs_key`
- [ ] Adicionar rate limiting (`slowapi`)
- [ ] Restringir CORS para origens específicas
- [ ] Implementar validação HMAC no webhook
- [ ] Adicionar `time_limit` nas tasks Celery
- [ ] Criar engine sync global (não por task)
- [ ] Paginação em `list_sessions`
- [ ] Gerar SRT a partir dos segmentos do Whisper
- [ ] Endpoint de chatbot (RAG com embeddings dos materiais)
- [ ] Testes de integração para upload, sessions e webhooks

### DevOps & Infraestrutura

- [ ] Mover secrets para Secret Manager (GCP) ou variáveis de ambiente
- [ ] Adicionar `.env` ao `.gitignore` e limpar histórico git
- [ ] Healthcheck no serviço API (Docker Compose)
- [ ] CI/CD pipeline (GitHub Actions)
- [ ] Configuração de ambiente (dev/staging/prod) no Flutter
- [ ] Google Play Store — preparar assets, screenshots, privacy policy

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
