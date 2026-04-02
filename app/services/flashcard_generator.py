"""
MaxClass — Serviço Gerador de Flashcards Anki (.apkg) via genanki.
Task 4a do pipeline Celery.
Consome o JSON estruturado do DeepSeek e empacota no formato SQLite Anki.
"""

import os
import random
import logging
from typing import Optional

import genanki

logger = logging.getLogger(__name__)


# ── Modelo Anki do MaxClass ─────────────────────────────────────────────
# IDs fixos para consistência entre builds (genanki exige)
MAXCLASS_MODEL_ID = 1607392319
MAXCLASS_DECK_ID = 2059400110

MAXCLASS_MODEL = genanki.Model(
    MAXCLASS_MODEL_ID,
    "MaxClass Flashcard",
    fields=[
        {"name": "Front"},
        {"name": "Back"},
        {"name": "Tags"},
    ],
    templates=[
        {
            "name": "MaxClass Card",
            "qfmt": """
                <div class="card front">
                    <div class="question">{{Front}}</div>
                </div>
            """,
            "afmt": """
                <div class="card back">
                    <div class="question">{{Front}}</div>
                    <hr id="answer">
                    <div class="answer">{{Back}}</div>
                    <div class="tags">{{Tags}}</div>
                </div>
            """,
        },
    ],
    css="""
        .card {
            font-family: 'Inter', -apple-system, BlinkMacSystemFont, sans-serif;
            font-size: 18px;
            text-align: center;
            color: #f1f5f9;
            background: linear-gradient(135deg, #0f172a, #1e293b);
            padding: 30px;
            border-radius: 16px;
            min-height: 200px;
            display: flex;
            flex-direction: column;
            justify-content: center;
        }
        .question {
            font-size: 22px;
            font-weight: 600;
            color: #818cf8;
            margin-bottom: 20px;
        }
        .answer {
            font-size: 18px;
            color: #94a3b8;
            line-height: 1.6;
        }
        .tags {
            font-size: 12px;
            color: #475569;
            margin-top: 15px;
        }
        hr#answer {
            border: none;
            border-top: 2px solid #6366f1;
            margin: 20px 0;
        }
    """,
)


class FlashcardGeneratorService:
    """
    Gera pacotes .apkg (Anki) a partir do JSON estruturado do DeepSeek.
    O .apkg é SQLite comprimido, importável pelo AnkiDroid/AnkiMobile.
    """

    def generate_apkg(
        self,
        structured_data: dict,
        output_path: str,
        deck_name: Optional[str] = None,
    ) -> str:
        """
        Consome o dict {flashcards: [...]} e gera o .apkg.
        """
        flashcards = structured_data.get("flashcards", [])
        if not flashcards:
            logger.warning("Nenhum flashcard encontrado no JSON estruturado.")
            return ""

        title = deck_name or structured_data.get("title", "MaxClass - Aula")
        deck = genanki.Deck(MAXCLASS_DECK_ID, title)

        for fc in flashcards:
            front = fc.get("front", "")
            back = fc.get("back", "")
            raw_tags = fc.get("tags", [])

            if not front or not back:
                continue

            # Anki não permite espaços em tags — substituir por underscore
            tags = [t.replace(" ", "_") for t in raw_tags if t]

            note = genanki.Note(
                model=MAXCLASS_MODEL,
                fields=[front, back, ", ".join(raw_tags)],
                tags=tags,
            )
            deck.add_note(note)

        # Gerar pacote
        package = genanki.Package(deck)
        package.write_to_file(output_path)

        logger.info(
            f"APKG gerado: {output_path} | "
            f"{len(flashcards)} flashcards | Deck: {title}"
        )
        return output_path
