# ═══════════════════════════════════════════════════════════════════════════
# MaxClass — RunPod GPU Worker (Dockerfile)
# Imagem base com CUDA + Python, modelo carregado globalmente na VRAM.
# ═══════════════════════════════════════════════════════════════════════════

FROM runpod/pytorch:2.4.0-py3.11-cuda12.4.1-devel-ubuntu22.04

# FFmpeg é essencial para decode_audio do faster-whisper
RUN apt-get update && \
    apt-get install -y --no-install-recommends ffmpeg && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Requirements primeiro (Docker layer caching)
COPY infrastructure/runpod/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Código do handler
COPY infrastructure/runpod/runpod_handler.py .

# Pre-download do modelo large-v3-turbo durante o build (evita download no cold start)
RUN python -c "from faster_whisper import WhisperModel; WhisperModel('large-v3-turbo', device='cpu', compute_type='int8')" || true

# Iniciar o handler
CMD ["python", "-u", "runpod_handler.py"]
