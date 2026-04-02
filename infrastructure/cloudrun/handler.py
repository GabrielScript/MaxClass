"""
MaxClass — Cloud Run Transcription Service (CPU).
Faster Whisper Medium rodando em CPU para uso econômico no MVP.

Modelo carregado UMA VEZ no escopo global (mesmo padrão do RunPod handler).
Cloud Run mantém a instância quente entre requests, então o modelo
fica em memória e não precisa recarregar a cada chamada.
"""

import os
import time
import tempfile
import logging

from flask import Flask, request, jsonify

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("cloudrun_handler")

# ═══════════════════════════════════════════════════════════════════════════
# CARREGAMENTO GLOBAL DO MODELO (Cold Start ~15-20s, warm requests ~0s)
# ═══════════════════════════════════════════════════════════════════════════

MODEL_SIZE = os.environ.get("MODEL_SIZE", "small")
MODEL = None
MODEL_LOADING = False

# Garantir HF_HOME correto (modelo pré-cacheado no build Docker)
os.environ["HF_HOME"] = "/app/.cache/huggingface"

MODEL_LOAD_ERROR = None

def _load_model():
    global MODEL, MODEL_LOADING, MODEL_LOAD_ERROR
    MODEL_LOADING = True
    try:
        logger.info(f"Carregando faster-whisper {MODEL_SIZE} em CPU (int8)...")
        load_start = time.time()
        from faster_whisper import WhisperModel
        MODEL = WhisperModel(
            MODEL_SIZE,
            device="cpu",
            compute_type="int8",
            cpu_threads=2,
        )
        load_elapsed = time.time() - load_start
        logger.info(f"Modelo carregado em {load_elapsed:.1f}s. Pronto para inferência CPU.")
    except Exception as e:
        MODEL_LOAD_ERROR = str(e)
        logger.error(f"FALHA ao carregar modelo: {e}", exc_info=True)
    finally:
        MODEL_LOADING = False

# Carregar modelo ANTES do Flask para logs claros e startup probe mais confiável
logger.info("Iniciando carregamento síncrono do modelo...")
_load_model()
logger.info(f"Carregamento concluído. MODEL={MODEL is not None}, ERROR={MODEL_LOAD_ERROR}")

# ═══════════════════════════════════════════════════════════════════════════
# FLASK APP
# ═══════════════════════════════════════════════════════════════════════════

app = Flask(__name__)


@app.route("/health", methods=["GET"])
def health():
    if MODEL_LOAD_ERROR:
        return jsonify({"status": "error", "error": MODEL_LOAD_ERROR, "model": MODEL_SIZE}), 500
    if MODEL is None:
        return jsonify({"status": "loading", "model": MODEL_SIZE, "device": "cpu"}), 200
    return jsonify({"status": "ok", "model": MODEL_SIZE, "device": "cpu"})


@app.route("/transcribe", methods=["POST"])
def transcribe():
    """
    Recebe JSON com:
    {
        "audio_url": "https://storage.../master_enhanced.wav",
        "language": "pt",
        "beam_size": 5
    }
    Retorna a transcrição completa + segmentos SRT.
    """
    data = request.get_json(silent=True) or {}
    audio_url = data.get("audio_url")

    if not audio_url:
        return jsonify({"error": "Campo 'audio_url' obrigatório."}), 400

    if MODEL is None:
        return jsonify({"error": "Modelo ainda carregando. Tente novamente em alguns segundos."}), 503

    # Validar token de autorização
    auth_token = os.environ.get("TRANSCRIPTION_API_TOKEN", "")
    if auth_token:
        provided = request.headers.get("Authorization", "").removeprefix("Bearer ").strip()
        if provided != auth_token:
            return jsonify({"error": "Token inválido."}), 401

    logger.info(f"Processando áudio: {audio_url}")
    start = time.time()

    tmp_path = None
    try:
        # 1. Baixar áudio da presigned URL
        import httpx
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
            tmp_path = tmp.name
            response = httpx.get(audio_url, timeout=300.0, follow_redirects=True)
            response.raise_for_status()
            tmp.write(response.content)

        # 2. Transcrever
        language = data.get("language", "pt")
        beam_size = data.get("beam_size", 5)

        # Tentar com VAD params customizados; fallback para default se a API mudar
        try:
            segments, info = MODEL.transcribe(
                tmp_path,
                beam_size=beam_size,
                language=language,
                vad_filter=True,
                without_timestamps=False,
                vad_parameters=dict(
                    min_silence_duration_ms=1000,
                ),
            )
        except TypeError as vad_err:
            logger.warning(f"VAD params incompatíveis ({vad_err}), usando defaults.")
            segments, info = MODEL.transcribe(
                tmp_path,
                beam_size=beam_size,
                language=language,
                vad_filter=True,
                without_timestamps=False,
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
            f"Transcrição concluída em {elapsed:.1f}s | "
            f"Duração: {duration:.0f}s | Após VAD: {duration_after_vad:.0f}s | "
            f"Speed: {duration/elapsed:.1f}x real-time" if elapsed > 0 else "instant"
        )

        return jsonify({
            "transcription": transcription,
            "srt_segments": srt_entries,
            "duration_seconds": duration,
            "duration_after_vad_seconds": duration_after_vad,
            "processing_time_seconds": elapsed,
            "model_used": MODEL_SIZE,
            "compute_type": "int8_cpu",
        })

    except Exception as e:
        logger.error(f"Erro na transcrição: {e}")
        return jsonify({"error": str(e)}), 500

    finally:
        if tmp_path and os.path.exists(tmp_path):
            os.remove(tmp_path)


# ═══════════════════════════════════════════════════════════════════════════
# ENTRYPOINT
# ═══════════════════════════════════════════════════════════════════════════

if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8080))
    # Em produção, Cloud Run usa gunicorn. Em dev, Flask direto.
    app.run(host="0.0.0.0", port=port)
