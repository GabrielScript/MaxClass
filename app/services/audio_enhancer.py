"""
MaxClass — Serviço de Enhancemento de Áudio (Task 1 do Celery).
Adaptado do script original audio_enhancer.py para operação stateless em workers.
Processa o áudio com filtro passa-banda + redução de ruído + normalização.
"""

import os
import time
import numpy as np
import soundfile as sf
import noisereduce as nr
from scipy.signal import butter, sosfilt

import logging

logger = logging.getLogger(__name__)


class AudioEnhancerService:
    """
    Pipeline de melhoramento de áudio para transcrição.
    Stateless: pode ser instanciada em qualquer worker Celery sem estado compartilhado.

    Pipeline:
      1. Carrega áudio via FFmpeg (suporta MP3, WAV, M4A, OGG)
      2. Converte para mono 16kHz
      3. Filtro passa-banda (80Hz–7500Hz) — remove ruído grave/agudo
      4. Redução de ruído espectral (noisereduce)
      5. Normalização de volume (-3dB)
      6. Salva áudio melhorado como WAV 16-bit
    """

    def __init__(self, target_sr: int = 16000):
        self.target_sr = target_sr

    def enhance(self, audio_filepath: str, output_path: str = None) -> str:
        """
        Recebe um arquivo de áudio ruidoso e retorna o caminho de um arquivo limpo.
        Tolerante a falhas: se qualquer etapa falhar, retorna o áudio original.
        """
        if not os.path.exists(audio_filepath):
            raise FileNotFoundError(f"Arquivo de áudio não encontrado: {audio_filepath}")

        if output_path is None:
            base, _ = os.path.splitext(audio_filepath)
            output_path = f"{base}_enhanced.wav"

        try:
            logger.info(f"Iniciando enhacement: {audio_filepath}")
            start_time = time.time()

            # 1. Carregar áudio via FFmpeg (faster-whisper decode_audio)
            from faster_whisper import decode_audio
            audio = decode_audio(audio_filepath, sampling_rate=self.target_sr)
            sr = self.target_sr
            original_duration = len(audio) / sr
            logger.info(f"Áudio carregado: {original_duration:.1f}s, {sr}Hz, mono")

            # 2. Garantir mono
            if audio.ndim > 1:
                audio = np.mean(audio, axis=1)

            # 3. Filtro passa-banda (80Hz – 7500Hz)
            audio = self._bandpass_filter(audio, sr, lowcut=80, highcut=7500)
            logger.info("Filtro passa-banda aplicado (80Hz–7500Hz)")

            # 4. Redução de ruído espectral
            audio = nr.reduce_noise(
                y=audio,
                sr=sr,
                stationary=False,
                prop_decrease=0.75,
                n_fft=2048,
                win_length=2048,
                hop_length=512,
                freq_mask_smooth_hz=500,
                time_mask_smooth_ms=50,
            )
            logger.info("Redução de ruído aplicada")

            # 5. Normalização de pico (-3dB)
            audio = self._normalize(audio, target_db=-3.0)

            # 6. Salvar WAV limpo
            sf.write(output_path, audio, sr)

            elapsed = time.time() - start_time
            logger.info(
                f"Enhancement concluído em {elapsed:.1f}s | "
                f"Duração: {original_duration:.1f}s | Output: {output_path}"
            )
            return output_path

        except Exception as e:
            logger.error(f"Erro no enhacement: {e}. Usando áudio original como fallback.")
            return audio_filepath

    def _bandpass_filter(self, audio, sr, lowcut=80, highcut=7500, order=5):
        """Filtro Butterworth passa-banda para manter apenas frequências de fala."""
        nyquist = sr / 2.0
        low = lowcut / nyquist
        high = min(highcut / nyquist, 0.99)
        sos = butter(order, [low, high], btype="bandpass", output="sos")
        return sosfilt(sos, audio).astype(np.float32)

    def _normalize(self, audio, target_db=-3.0):
        """Normalização de pico: ajusta volume máximo para target_db."""
        peak = np.max(np.abs(audio))
        if peak == 0:
            return audio
        target_amplitude = 10 ** (target_db / 20.0)
        return (audio * (target_amplitude / peak)).astype(np.float32)
