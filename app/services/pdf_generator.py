"""
MaxClass — Serviço de Geração de PDF.
Converte relatórios Markdown em documentos PDF prontos para download.
"""

import logging
import markdown
from fpdf import FPDF

logger = logging.getLogger(__name__)

class PDFGeneratorService:
    """
    Serviço que converte textos formatados em Markdown para PDF estruturado.
    Usa fpdf2 para renderizar HTML base resultante do Markdown.
    """
    def __init__(self):
        pass

    def generate_pdf_from_markdown(self, markdown_text: str, output_path: str) -> bool:
        """
        Converte o relatório Markdown em um arquivo PDF e o salva fisicamente
        no caminho especificado (output_path). Retorna True se sucesso.
        """
        if not markdown_text:
            return False
            
        try:
            # Converter Markdown para HTML preservando listas e tabelas básicas
            html_text = markdown.markdown(
                markdown_text, 
                extensions=['tables', 'fenced_code', 'sane_lists']
            )
            
            # Construir o PDF
            # A classe FPDF nativa do fpdf2 suporta write_html()
            pdf = FPDF()
            pdf.add_page()
            
            # Margens (15mm esquerda/direita)
            pdf.set_left_margin(15)
            pdf.set_right_margin(15)
            
            # Fonte padrao (fpdf2 usa helvetica nativamente de forma eficaz)
            # Para renderizar caracteres Unicode corretamente caso a Helvetica interna falhe,
            # em producao recomendariamos adicionar uam fonte TTF. Mas para padrao,
            # fpdf2 tenta mapear para windows-1252 o maximo possivel (cobre pt-br).
            pdf.set_font("helvetica", size=11)
            
            # Transforma as tags basicas do markdown (h1, h2, ul, li, p, strong)
            pdf.write_html(html_text)
            
            pdf.output(output_path)
            
            logger.info(f"PDF gerado com sucesso em {output_path}")
            return True
            
        except Exception as e:
            logger.error(f"Erro ao gerar PDF a partir de Markdown: {e}")
            return False
