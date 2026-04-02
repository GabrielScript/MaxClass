FROM python:3.11-slim

# FFmpeg para conversão de áudio (caso necessário)
RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Pré-download do modelo — DEVE ser feito com HF_HOME explícito
# e SEM || true para falhar o build se o download falhar.
ENV MODEL_SIZE=small
ENV HF_HOME=/app/.cache/huggingface
RUN python -c "\
import os; \
os.environ['HF_HOME'] = '/app/.cache/huggingface'; \
from faster_whisper import WhisperModel; \
m = WhisperModel('small', device='cpu', compute_type='int8'); \
print('Modelo small cacheado com sucesso'); \
" && ls -la /app/.cache/huggingface/hub/

COPY handler.py .

# Cloud Run usa a variável PORT (default 8080)
ENV PORT=8080

EXPOSE 8080

CMD ["python", "handler.py"]
