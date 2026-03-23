"""
MaxClass — Serviço Gerador de Mapas Mentais (Mermaid.js).
Task 4b do pipeline Celery.
Extrai a sintaxe Mermaid.js do JSON estruturado do DeepSeek
e a valida/formata para renderização no Flutter.
"""

import re
import logging

logger = logging.getLogger(__name__)


class MindmapGeneratorService:
    """
    Processa e valida a sintaxe Mermaid.js gerada pelo DeepSeek.
    O Flutter renderizará o mermaid_syntax diretamente via WebView + mermaid-js CDN.
    """

    def extract_and_validate(self, structured_data: dict) -> str:
        """
        Extrai o campo mindmap_mermaid do JSON e valida a sintaxe básica.
        Se ausente ou inválido, gera um mapa básico a partir dos topics.
        """
        mermaid = structured_data.get("mindmap_mermaid", "")

        if mermaid and self._is_valid_mermaid(mermaid):
            logger.info("Mermaid.js syntax extraída e válida do DeepSeek.")
            return mermaid

        # Fallback: gerar mapa a partir dos tópicos
        logger.warning("Mermaid.js ausente ou inválido. Gerando a partir dos tópicos...")
        return self._generate_from_topics(structured_data)

    def _is_valid_mermaid(self, syntax: str) -> bool:
        """Validação básica da sintaxe Mermaid.js."""
        valid_starts = ["graph ", "flowchart ", "mindmap", "classDiagram", "sequenceDiagram"]
        stripped = syntax.strip()
        return any(stripped.startswith(s) for s in valid_starts)

    def _generate_from_topics(self, structured_data: dict) -> str:
        """
        Gera um grafo Mermaid.js automaticamente a partir dos tópicos e subtópicos.
        Cria um graph TD (Top-Down) com nós centrais e ramificações.
        """
        title = structured_data.get("title", "Tema Central")
        topics = structured_data.get("topics", [])
        key_concepts = structured_data.get("key_concepts", [])

        lines = ["graph TD"]
        # Sanitizar label para Mermaid
        safe_title = self._sanitize_label(title)
        lines.append(f'    ROOT["{safe_title}"]')

        for i, topic in enumerate(topics):
            topic_id = f"T{i}"
            topic_name = self._sanitize_label(topic.get("name", f"Tópico {i+1}"))
            lines.append(f'    ROOT --> {topic_id}["{topic_name}"]')

            subtopics = topic.get("subtopics", [])
            for j, sub in enumerate(subtopics):
                sub_id = f"T{i}S{j}"
                sub_name = self._sanitize_label(sub)
                lines.append(f'    {topic_id} --> {sub_id}["{sub_name}"]')

        # Adicionar conceitos-chave como nós destacados
        if key_concepts:
            lines.append(f'    ROOT --> KC["Conceitos-Chave"]')
            for k, concept in enumerate(key_concepts[:8]):  # Limitar a 8
                kc_id = f"KC{k}"
                safe_concept = self._sanitize_label(concept)
                lines.append(f'    KC --> {kc_id}(["{safe_concept}"])')

        mermaid = "\n".join(lines)
        logger.info(f"Mermaid.js gerado com {len(topics)} tópicos e {len(key_concepts)} conceitos")
        return mermaid

    def _sanitize_label(self, label: str) -> str:
        """Remove caracteres que quebram a sintaxe Mermaid.js."""
        label = label.replace('"', "'")
        label = label.replace("[", "(").replace("]", ")")
        label = label.replace("{", "(").replace("}", ")")
        return label[:80]  # Limitar tamanho para legibilidade

    def generate_html_preview(self, mermaid_syntax: str) -> str:
        """
        Gera um HTML standalone para preview do mapa mental.
        Útil para debug e para gerar screenshot para thumbnails.
        """
        return f"""<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <script src="https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.min.js"></script>
    <style>
        body {{
            background: #0f172a;
            display: flex;
            justify-content: center;
            align-items: center;
            min-height: 100vh;
            margin: 0;
        }}
        .mermaid {{
            font-family: 'Inter', sans-serif;
        }}
    </style>
</head>
<body>
    <div class="mermaid">
{mermaid_syntax}
    </div>
    <script>
        mermaid.initialize({{
            startOnLoad: true,
            theme: 'dark',
            themeVariables: {{
                primaryColor: '#6366f1',
                primaryTextColor: '#f1f5f9',
                lineColor: '#818cf8',
                secondaryColor: '#1e293b',
                tertiaryColor: '#334155'
            }}
        }});
    </script>
</body>
</html>"""
