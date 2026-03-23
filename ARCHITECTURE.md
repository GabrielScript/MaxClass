# MaxClass - Arquitetura do Sistema

Bem-vindo à documentação oficial da arquitetura do projeto **MaxClass**. Este documento detalha como os componentes da nossa aplicação (mobile e backend) interagem, bem como a infraestrutura de processamento de áudio com inteligência artificial.

## 1. Visão de Alto Nível

O sistema opera sob o modelo Cliente-Servidor com uma camada de fila assíncrona robusta.

- **Cliente Mobile (Flutter)**: Aplicativo primário (Android), focado em usabilidade, performance nativa e design premium (Gold/Dark).
- **API Server (FastAPI)**: Interface REST assíncrona responsável pela autenticação, persistência estruturada e roteamento.
- **Worker & Filas (Celery + Redis)**: Processamento pesado e tarefas não-bloqueantes.
- **Microserviços Externos de IA**: Whisper (RunPod Serverless) e LLMs (DeepSeek API) para processamento cognitivo.

## 2. Fluxo de Dados e Integrações

### Autenticação e Autorização
Utilizamos JWT (JSON Web Tokens) com assinaturas secretas `HS256` e hash de senha via `bcrypt`.
- O cliente armazena os tokens de forma segura (`FlutterSecureStorage`).
- Rotas protegidas exigem o token no header `Authorization: Bearer <token>`.

### Upload Seguro (Presigned URLs)
Para evitar gargalos de memória e banda na nossa API, a transferência de mídia é delegada diretamente ao Storage.
1. O Mobile solicita permissão de upload para um arquivo/chunk específico (via `/upload/presigned_url`).
2. O Backend valida o JWT e gera uma URL assinada do Google Cloud Storage.
3. O Mobile faz upload do binário para a URL (direto do aparelho pro Google Cloud).

### Pipeline de Processamento (Worker Automático)
Ao finalizar o upload de uma gravação, o backend engatilha o Celery:
1. **Pré-Processador**: Junta os chunks de gravação. Aplica redução de ruídos e normalização.
2. **Transcrição**: O áudio limpo vai para o Runpod (GPU Provider). Lá o Whisper-v3 o transforma em texto exato + timestamps (SRT/VTT).
3. **Resumo e Insights**: O texto transcrito é enviado ao DeepSeek, que com um prompt de "professor", extrai conceitos, formata em Markdown estruturado e mapeia relações.
4. **Geradores Locais**: 
   - `flashcard_generator`: Cria um `.apkg` (padrão Anki) para importação.
   - `mindmap_generator`: Gera a sintaxe Mermaid e converte num diagrama renderizável.
5. **Notificação Push**: O FCM sinaliza ao aplicativo no smartphone do usuário que a aula processada está "Pronta para Estudo".

## 3. Modelo de Dados

- `User`: Identidade (ID, email, hashed pwd).
- `AudioSession`: Agrega todo o material (status do pipeline).
- `AudioChunk`: Registro de cada parcela de gravação upada.
- `SessionReport`: Relatório final com Transcrição, Flashcards, Markdown e metadados.

## 4. Por que estas ferramentas? (Design Rationale)
- **FastAPI**: Escalabilidade assíncrona com anotação de tipos de Python moderna.
- **Celery**: Robusto e tolerante a falhas. Essencial já que a transcrição de um áudio de 1 hora leva minutos. A requisição HTTP original precisaria de timeouts impossíveis para esperar a resposta sincrona.
- **RunPod**: Transcrição via Whisper exige VRAM monstruosa, que é cara de manter ligada `24/7`. Usando o Serverless v2, pagamos por segundo apenas quando há processamento.
- **DeepSeek API**: Alta eficiência em NLP cognitivo para extração educacional.

Ao operar sob essas lentes, mantemos os custos incrivelmente baixos e a performance altíssima e descentralizada.
