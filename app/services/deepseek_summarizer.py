"""
MaxClass — Serviço de Sumarização via DeepSeek (Task 3 do Celery).
Adaptado do summarizer.py original para gerar TANTO relatórios Markdown
QUANTO JSON estruturado para consumo nativo pelo Flutter.
"""

import os
import re
import json
import logging
from typing import Optional

from openai import OpenAI
from app.config import get_settings

logger = logging.getLogger(__name__)

settings = get_settings()


class DeepSeekSummarizerService:
    """
    Serviço NLP que consome a transcrição e gera:
    1. Relatório Markdown (longo, detalhado, com LaTeX se necessário)
    2. JSON estruturado com {summary, topics, flashcards, mindmap, spaced_repetition}
    """

    def __init__(self):
        self.client = OpenAI(
            api_key=settings.DEEPSEEK_API_KEY,
            base_url="https://api.deepseek.com",
        )
        self.model = "deepseek-chat"

    def generate_full_report(self, transcription_text: str) -> str:
        """
        Gera o relatório Markdown detalhado (igual ao summarizer.py original).
        """
        prompt = f"""
Você é um especialista em educação estruturada, elaboração de atas executivas e formatação avançada de conteúdos complexos.

Abaixo está a transcrição (gerada por IA) de uma gravação. Sua tarefa é analisar o contexto dessa gravação e gerar um relatório organizando perfeitamente a transcrição de forma fluida. O relatório deve ser EXTREMAMENTE extenso e detalhado.

## PASSO 1: ANÁLISE DE CONTEXTO
Antes de iniciar o relatório, identifique sobre o que a transcrição se trata e escolha UMA das duas abordagens abaixo:

### ABORDAGEM A: Exatas, Engenharia e Computação (Modo Matemático)
Se o áudio contiver equações, matemática de nível médio/superior, programação, física ou teorias exatas:
1. **TODAS** as fórmulas, equações e expressões matemáticas devem MANDATORIAMENTE usar notação LaTeX.
2. Identifique e converta matrizes, sistemas, derivadas, integrais.
3. Se o professor disser uma fórmula por extenso, converta-a para FórmulaTeX formal.
4. Estruture como a "Apostila Definitiva" sobre a matéria.

### ABORDAGEM B: Humanidades, Teoria, Direito e Reuniões corporativas (Modo Orgânico)
Se o áudio for sobre ciências sociais, negócios, literatura, leis ou uma reunião:
1. **NÃO FORCE fórmulas matemáticas**.
2. Foque em **fluidez de leitura**.
3. Se for reunião: Metas, responsabilidades, prazos, deliberações.
4. Se for aula teórica: Argumentos, fatos, exemplos práticos.

## REGRAS GERAIS:
- Organize por tópicos e subtópicos usando # e ##.
- Use **negrito** para conceitos-chave.
- Use > (blockquote) para citações diretas.
- NÃO omita detalhes cruciais.

Transcrição Bruta:
-------------------------
{transcription_text}
-------------------------

Por favor, forneça o relatório final bem estruturado em português.
"""
        try:
            logger.info("Enviando transcrição ao DeepSeek para relatório Markdown...")
            response = self.client.chat.completions.create(
                model=self.model,
                messages=[
                    {
                        "role": "system",
                        "content": (
                            "Você é um assistente educacional especialista em criar resumos "
                            "super detalhados e didáticos. Quando o conteúdo envolve matemática, "
                            "você SEMPRE usa notação LaTeX."
                        ),
                    },
                    {"role": "user", "content": prompt},
                ],
                max_tokens=8000,
                temperature=0.3,
            )
            report = response.choices[0].message.content
            logger.info(f"Relatório Markdown gerado: {len(report)} caracteres")
            return report
        except Exception as e:
            logger.error(f"Erro ao gerar relatório via DeepSeek: {e}")
            return f"Erro ao gerar resumo: {e}"

    def generate_structured_json(self, transcription_text: str) -> dict:
        """
        Gera JSON estruturado para consumo nativo pelo Flutter.
        Contém: summary, topics, flashcards, mindmap_mermaid, spaced_repetition.
        """
        prompt = f"""
Analise a transcrição abaixo e retorne EXCLUSIVAMENTE um JSON válido (sem texto adicional, sem markdown, sem blocos de código)
com a seguinte estrutura:

{{
  "title": "Título inferido da aula/reunião",
  "summary": "Resumo executivo de 3-5 parágrafos",
  "topics": [
    {{
      "name": "Nome do tópico principal",
      "description": "Descrição detalhada",
      "subtopics": ["subtópico 1", "subtópico 2"]
    }}
  ],
  "key_concepts": ["conceito 1", "conceito 2"],
  "flashcards": [
    {{
      "front": "Pergunta para o flashcard (lado da frente)",
      "back": "Resposta detalhada (lado de trás)",
      "difficulty": "easy|medium|hard",
      "tags": ["tag1", "tag2"]
    }}
  ],
  "mindmap_mermaid": "graph TD\\n    A[Tema Central] --> B[Subtema 1]\\n    A --> C[Subtema 2]",
  "spaced_repetition": [
    {{
      "question": "Pergunta de revisão",
      "answer": "Resposta esperada",
      "interval_days": [1, 3, 7, 14, 30]
    }}
  ],
  "action_items": [
    {{
      "task": "Descrição da tarefa",
      "responsible": "Responsável (se mencionado)",
      "deadline": "Prazo (se mencionado)"
    }}
  ]
}}

REGRAS RÍGIDAS:
- Gere pelo menos 10 flashcards relevantes.
- O mermaid_mermaid deve ser sintaxe Mermaid.js válida (graph TD).
- Gere pelo menos 5 perguntas de spaced_repetition.
- Retorne APENAS o JSON, sem nenhum texto antes ou depois.

Transcrição Bruta:
-------------------------
{transcription_text}
-------------------------
"""
        try:
            logger.info("Gerando JSON estruturado via DeepSeek...")
            response = self.client.chat.completions.create(
                model=self.model,
                messages=[
                    {
                        "role": "system",
                        "content": (
                            "Você é um motor de extração de conhecimento. "
                            "Retorne APENAS JSON válido, sem nenhum texto adicional, "
                            "sem blocos de código markdown. Apenas o JSON puro."
                        ),
                    },
                    {"role": "user", "content": prompt},
                ],
                max_tokens=8000,
                temperature=0.2,
            )
            raw = response.choices[0].message.content.strip()

            # Limpar possíveis wrappers de markdown (```json ... ```)
            if raw.startswith("```"):
                raw = re.sub(r"^```(?:json)?\s*", "", raw)
                raw = re.sub(r"\s*```$", "", raw)

            parsed = json.loads(raw)
            logger.info(
                f"JSON estruturado gerado: {len(parsed.get('flashcards', []))} flashcards, "
                f"{len(parsed.get('topics', []))} tópicos"
            )
            return parsed

        except json.JSONDecodeError as e:
            logger.error(f"Falha no parse do JSON do DeepSeek: {e}")
            return {"error": str(e), "raw_response": raw[:500]}
        except Exception as e:
            logger.error(f"Erro ao gerar JSON estruturado: {e}")
            return {"error": str(e)}

    def split_by_token_limit(
        self, text: str, max_tokens: int = 6000, overlap_tokens: int = 200
    ) -> list[str]:
        """
        Divide transcrições longas em janelas de tokens sobrepostas,
        para evitar ultrapassar o limite de contexto do DeepSeek.
        Estimativa: ~4 chars por token.
        """
        chars_per_token = 4
        max_chars = max_tokens * chars_per_token
        overlap_chars = overlap_tokens * chars_per_token

        if len(text) <= max_chars:
            return [text]

        chunks = []
        start = 0
        while start < len(text):
            end = start + max_chars
            chunks.append(text[start:end])
            start = end - overlap_chars

        logger.info(f"Transcrição dividida em {len(chunks)} janelas de tokens")
        return chunks
