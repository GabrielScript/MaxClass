"""
MaxClass — RunPod Serverless Worker Handler.
Este script roda dentro do container Docker na GPU RunPod.

REGRA CRÍTICA: O modelo faster-whisper é carregado UMA VEZ no escopo global.
Isso evita cold starts de 30-60s a cada job.
O container já acorda com o modelo na VRAM.
"""

import os
import time
import tempfile
import logging

import runpod
import httpx

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("runpod_handler")

# ═══════════════════════════════════════════════════════════════════════════
# CARREGAMENTO GLOBAL DO MODELO (Cold Start Prevention)
# O modelo é carregado UMA VEZ quando o container inicia.
# Todos os jobs subsequentes reutilizam o modelo já na VRAM.
# ═══════════════════════════════════════════════════════════════════════════

logger.info("🧠 Carregando faster-whisper large-v3-turbo na VRAM (INT8)...")
load_start = time.time()

import torch
from faster_whisper import WhisperModel, BatchedInferencePipeline

# Limpar cache CUDA antes de carregar o modelo (evita "unknown error" por VRAM fragmentada)
torch.cuda.empty_cache()

# DIRETRIZ OBRIGATÓRIA: INT8_FLOAT16 para otimização de VRAM
MODEL = WhisperModel(
    "large-v3-turbo",
    device="cuda",
    compute_type="int8_float16",
)

# Pipeline de inferência em lotes (maximiza throughput na GPU)
PIPELINE = BatchedInferencePipeline(model=MODEL)

load_elapsed = time.time() - load_start
logger.info(f"✅ Modelo carregado em {load_elapsed:.1f}s. Pronto para inferência.")


# ═══════════════════════════════════════════════════════════════════════════
# HANDLER
# ═══════════════════════════════════════════════════════════════════════════

def handler(job: dict) -> dict:
    """
    Handler do RunPod Serverless.
    Input esperado:
    {
        "audio": "https://s3.../master_enhanced.wav",
        "model": "large-v3",
        "language": "pt",
        "beam_size": 5,
        "transcription": "plain text"
    }
    """
    job_input = job.get("input", {})
    audio_url = job_input.get("audio")

    if not audio_url:
        return {"error": "Campo 'audio' não fornecido no input."}

    logger.info(f"📥 Processando áudio: {audio_url}")
    start = time.time()

    try:
        # 1. Baixar áudio do S3 (presigned URL)
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
            tmp_path = tmp.name
            response = httpx.get(audio_url, timeout=300.0)
            response.raise_for_status()
            tmp.write(response.content)

        # 2. Executar inferência
        language = job_input.get("language", "pt")
        beam_size = job_input.get("beam_size", 5)

        segments, info = PIPELINE.transcribe(
            tmp_path,
            batch_size=16,
            beam_size=beam_size,
            language=language,
            vad_filter=True,
            without_timestamps=False,  # Manter timestamps para SRT
            vad_parameters={
                "threshold": 0.5,
                "min_speech_duration_ms": 100,
                "min_silence_duration_ms": 1000,
            },
        )

        # 3. Coletar resultados
        full_text = []
        srt_entries = []
        for i, segment in enumerate(segments):
            full_text.append(segment.text)
            srt_entries.append({
                "index": i + 1,
                "start": segment.start,
                "end": segment.end,
                "text": segment.text.strip(),
            })

        elapsed = time.time() - start
        transcription = " ".join(full_text)

        duration = info.duration or 0
        duration_after_vad = info.duration_after_vad or duration

        logger.info(
            f"✅ Transcrição concluída em {elapsed:.1f}s | "
            f"Duração total: {duration:.0f}s | Após VAD: {duration_after_vad:.0f}s | "
            f"Speed: {duration/elapsed:.1f}x real-time"
        )

        return {
            "transcription": transcription,
            "srt_segments": srt_entries,
            "duration_seconds": duration,
            "duration_after_vad_seconds": duration_after_vad,
            "processing_time_seconds": elapsed,
            "model_used": "large-v3-turbo",
            "compute_type": "int8_float16",
        }

    except Exception as e:
        logger.error(f"❌ Erro na transcrição: {e}")
        return {"error": str(e)}

    finally:
        # Cleanup do arquivo temporário
        if 'tmp_path' in locals() and os.path.exists(tmp_path):
            os.remove(tmp_path)


# ── Iniciar worker RunPod ───────────────────────────────────────────────
runpod.serverless.start({"handler": handler})
