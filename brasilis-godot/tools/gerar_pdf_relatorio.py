"""
Gera o PDF de status de desenvolvimento do Desafio Brasilis para entrega
à professora (Terceira Entrega: Práticas de Extensão II: Desenvolvimento).

Uso: python3 tools/gerar_pdf_relatorio.py
"""
from pathlib import Path
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import cm
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, Image,
    ListFlowable, ListItem, HRFlowable, PageBreak, KeepTogether
)
from reportlab.lib.enums import TA_CENTER, TA_LEFT

RAIZ = Path(__file__).resolve().parent.parent

VERDE = colors.HexColor("#1b4332")
VERDE_CLARO = colors.HexColor("#2d6a4f")
DOURADO = colors.HexColor("#d4a017")
CINZA = colors.HexColor("#444444")

OUT = str(RAIZ / "Relatorio_Desafio_Brasilis.pdf")

styles = getSampleStyleSheet()
styles.add(ParagraphStyle("TituloCapa", parent=styles["Title"], fontSize=24,
                           textColor=VERDE, spaceAfter=4, alignment=TA_CENTER))
styles.add(ParagraphStyle("SubtituloCapa", parent=styles["Normal"], fontSize=13,
                           textColor=CINZA, alignment=TA_CENTER, spaceAfter=2))
styles.add(ParagraphStyle("H1", parent=styles["Heading1"], fontSize=15,
                           textColor=VERDE, spaceBefore=16, spaceAfter=8,
                           borderPadding=0))
styles.add(ParagraphStyle("H2", parent=styles["Heading2"], fontSize=12,
                           textColor=VERDE_CLARO, spaceBefore=10, spaceAfter=6))
styles.add(ParagraphStyle("Corpo", parent=styles["Normal"], fontSize=10.3,
                           leading=15, alignment=TA_LEFT, spaceAfter=6))
styles.add(ParagraphStyle("Item", parent=styles["Normal"], fontSize=10.3,
                           leading=14.5, leftIndent=0))
styles.add(ParagraphStyle("Legenda", parent=styles["Normal"], fontSize=8.5,
                           textColor=CINZA, alignment=TA_CENTER, spaceBefore=3))
styles.add(ParagraphStyle("Mono", parent=styles["Normal"], fontName="Courier",
                           fontSize=9, leading=13, textColor=colors.HexColor("#1b1b1b"),
                           backColor=colors.HexColor("#f2f2f2"), borderPadding=6,
                           leftIndent=4))
styles.add(ParagraphStyle("LinkBox", parent=styles["Normal"], fontSize=10.5,
                           leading=16, textColor=colors.HexColor("#1b4332")))

def h1(txt):
    return [HRFlowable(width="100%", thickness=1, color=DOURADO, spaceBefore=2, spaceAfter=2),
            Paragraph(txt, styles["H1"])]

def h2(txt):
    return Paragraph(txt, styles["H2"])

def p(txt):
    return Paragraph(txt, styles["Corpo"])

def bullets(items):
    return ListFlowable(
        [ListItem(Paragraph(i, styles["Item"]), bulletColor=VERDE_CLARO) for i in items],
        bulletType="bullet", start="•", leftIndent=14, spaceBefore=2, spaceAfter=8,
    )

story = []

# ---------- Capa ----------
story.append(Spacer(1, 1.5 * cm))
story.append(Paragraph("DESAFIO BRASILIS", styles["TituloCapa"]))
story.append(Paragraph("Relatório de Estágio de Desenvolvimento", styles["SubtituloCapa"]))
story.append(Spacer(1, 0.4 * cm))
story.append(Paragraph("Projeto de Extensão — UniFil", styles["SubtituloCapa"]))
story.append(Paragraph("Terceira Entrega: Práticas de Extensão II — Desenvolvimento",
                        styles["SubtituloCapa"]))
story.append(Spacer(1, 0.3 * cm))
story.append(Paragraph("24 de agosto de 2026", styles["SubtituloCapa"]))
story.append(Spacer(1, 0.25 * cm))
story.append(Paragraph(
    "Integrantes: Henan Heiiji Shirahige, Mateus Henrique", styles["SubtituloCapa"]))
story.append(Spacer(1, 1 * cm))

link_table = Table([
    [Paragraph("<b>Link do repositório GitHub (atualizado)</b><br/>"
               "https://github.com/pikachuzinn/Brasilis", styles["LinkBox"])],
    [Paragraph("<b>Link da versão jogável</b><br/>"
               "https://pikachuzinn.github.io/Brasilis/<br/>"
               "<font size=8.5 color='#666666'>(publicado via GitHub Pages a partir da pasta "
               "/docs deste repositório)</font>",
               styles["LinkBox"])],
], colWidths=[16 * cm])
link_table.setStyle(TableStyle([
    ("BOX", (0, 0), (-1, -1), 0.8, VERDE_CLARO),
    ("INNERGRID", (0, 0), (-1, -1), 0.8, VERDE_CLARO),
    ("BACKGROUND", (0, 0), (-1, -1), colors.HexColor("#f4f9f6")),
    ("TOPPADDING", (0, 0), (-1, -1), 10),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 10),
    ("LEFTPADDING", (0, 0), (-1, -1), 12),
    ("RIGHTPADDING", (0, 0), (-1, -1), 12),
]))
story.append(link_table)
story.append(PageBreak())

# ---------- 1. Objetivo e contexto ----------
story += h1("1. Objetivo e contexto")
story.append(p(
    "O <b>Desafio Brasilis</b> é um quiz educativo sobre cultura, história e geografia do "
    "Brasil, desenvolvido como Projeto de Extensão (UniFil). Esta entrega corresponde à "
    "<b>Terceira Entrega: Práticas de Extensão II — Desenvolvimento</b>, cujo objetivo é "
    "apresentar uma versão funcional do jogo, com as mecânicas essenciais implementadas e "
    "navegação completa entre as telas."
))
story.append(p(
    "<b>Mudança de tecnologia nesta etapa:</b> o protótipo desenvolvido anteriormente "
    "(Node.js/Express + MongoDB no back-end, HTML/CSS/JS no front-end) foi identificado como "
    "incompatível com as diretrizes oficiais do documento <i>\"[CUBO] Orientações do Projeto "
    "de Extensão — JOGOS\"</i>, que exigem: motor <b>Godot Engine</b>, jogo <b>2D</b>, "
    "<b>100% client-side</b> (sem servidor, banco de dados ou APIs externas), exportado para "
    "<b>HTML5/Web</b> e hospedado via GitHub Pages ou equivalente. O protótipo anterior "
    "dependia de um servidor Express e de um banco MongoDB para login, cadastro e ranking — "
    "requisitos que a extensão explicitamente não permite."
))
story.append(p(
    "Diante disso, o jogo foi <b>reconstruído do zero em Godot 4.x</b>, reaproveitando o "
    "banco de perguntas e o fluxo de telas já projetados, e substituindo login/cadastro/"
    "ranking online por equivalentes 100% locais (nome do jogador salvo no dispositivo, "
    "ranking local). Essa decisão foi tomada em conjunto com o desenvolvedor responsável "
    "por esta etapa, após o diagnóstico da incompatibilidade."
))

# ---------- 2. Estágio atual ----------
story += h1("2. Estágio atual do desenvolvimento")
story.append(p(
    "O jogo está <b>funcional e jogável de ponta a ponta</b>: da tela inicial até o "
    "resultado de uma rodada, passando por todas as telas do fluxo. A versão foi exportada "
    "para HTML5/Web e validada em navegador, com testes automatizados cobrindo lógica, "
    "clicabilidade real dos botões e o build final exportado (detalhes no README)."
))
story.append(h2("Tecnologia"))
story.append(bullets([
    "Motor: <b>Godot Engine 4.x</b> (GDScript), testado nas versões 4.3-stable e 4.7.2-stable.",
    "100% client-side: sem servidor, sem banco de dados, sem chamadas de rede.",
    "Persistência local via <font face='Courier'>user://brasilis_save.json</font> "
    "(nome do jogador, pontuação, streak, ranking).",
    "Conteúdo do jogo (perguntas e categorias) em JSON, separado do código.",
]))

# ---------- 3. Funcionalidades implementadas ----------
story += h1("3. Funcionalidades implementadas")
story.append(h2("Mecânicas essenciais"))
story.append(bullets([
    "Quiz de múltipla escolha (4 alternativas), rodadas de 5 perguntas.",
    "3 categorias temáticas — Geografia, História e Folclore — mais o modo <b>Mix</b> "
    "(perguntas de todas as categorias).",
    "59 perguntas no banco de dados (45 somente texto + 14 com imagem: bandeiras, mapas, "
    "monumentos e personalidades históricas).",
    "Timer de 30 segundos por pergunta, com <b>bônus de pontuação por velocidade de "
    "resposta</b> (100 pontos base + até 50 de bônus).",
    "Feedback visual imediato de acerto/erro e avanço automático para a próxima pergunta.",
    "Sistema de <b>streak</b> de dias consecutivos jogando (mesmo dia mantém a contagem, "
    "dia seguinte soma 1, dia(s) pulado(s) reseta para 1).",
    "Ranking local com as melhores pontuações salvas no dispositivo.",
    "Perfil do jogador com estatísticas (partidas, pontos totais, melhor streak) e um "
    "sistema de 6 conquistas desbloqueáveis.",
    "Nome do jogador definido localmente no primeiro acesso (sem conta, login ou senha — "
    "não há servidor).",
]))
story.append(h2("Navegação completa entre telas"))
story.append(p(
    "Todas as 6 telas do jogo estão implementadas e conectadas, com botões de "
    "\"Voltar\" funcionais em todas as telas secundárias:"
))
fluxo_box = Table([[Paragraph(
    "<b>Início</b> \u2192 Categorias \u2192 Quiz (5 perguntas) \u2192 Resultado \u2192 "
    "Ranking \u2192 volta ao Início<br/>"
    "&nbsp;&nbsp;\u2022&nbsp;a partir do Resultado também é possível jogar de novo "
    "(volta direto para Categorias)<br/>"
    "&nbsp;&nbsp;\u2022&nbsp;a partir do Início também dá para ir direto para Ranking ou Perfil",
    styles["Corpo"])]], colWidths=[16 * cm])
fluxo_box.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, -1), colors.HexColor("#f2f2f2")),
    ("BOX", (0, 0), (-1, -1), 0.5, colors.HexColor("#cccccc")),
    ("TOPPADDING", (0, 0), (-1, -1), 8), ("BOTTOMPADDING", (0, 0), (-1, -1), 8),
    ("LEFTPADDING", (0, 0), (-1, -1), 10),
]))
story.append(fluxo_box)
story.append(Spacer(1, 0.3 * cm))
story.append(p(
    "Toda a navegação passa por um ponto único (<font face='Courier'>GameData.ir_para()</font>), "
    "e o estado do jogo é centralizado num singleton (<i>autoload</i>) chamado "
    "<font face='Courier'>GameData</font> — as telas não se comunicam diretamente entre si."
))

story.append(Spacer(1, 0.6 * cm))
story.append(HRFlowable(width="100%", thickness=0.6, color=colors.HexColor("#cccccc")))
story.append(Spacer(1, 0.2 * cm))
story.append(Paragraph(
    "Documentação técnica completa (estrutura do projeto, convenções de código, "
    "checklist de testes, publicação e limitações) disponível em "
    "<font face='Courier'>brasilis-godot/README.md</font>, no repositório.",
    styles["Legenda"]
))

doc = SimpleDocTemplate(OUT, pagesize=A4,
                         topMargin=1.8 * cm, bottomMargin=1.8 * cm,
                         leftMargin=2 * cm, rightMargin=2 * cm,
                         title="Desafio Brasilis — Relatório de Desenvolvimento")
doc.build(story)
print(f"PDF gerado em {OUT}")
