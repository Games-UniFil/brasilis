"""
Playthrough real no build Web exportado: digita nome, joga uma rodada e
percorre ranking e perfil — tudo via teclado/clique de verdade no canvas,
capturando uma screenshot de cada tela.

Serve tanto como teste de fumaça do artefato final quanto como gerador das
imagens usadas na documentação.

Uso:  cd web-build && python3 -m http.server 8934 &
      python3 tools/test_web_playthrough.py
"""
from pathlib import Path
import time
from playwright.sync_api import sync_playwright

RAIZ = Path(__file__).resolve().parent.parent

URL = "http://localhost:8934/index.html"
SAIDA = str(RAIZ / "capturas")
LARGURA, ALTURA = 720, 1280

# Posições em coordenadas do jogo (o viewport do navegador tem o mesmo tamanho
# do viewport do projeto, então o mapeamento é 1:1).
CENTRO_X = LARGURA // 2

erros = []


def foto(page, nome):
    page.screenshot(path=f"{SAIDA}/{nome}.png")
    print(f"  → {nome}.png")


with sync_playwright() as p:
    browser = p.chromium.launch(
        args=["--use-gl=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"])
    page = browser.new_page(viewport={"width": LARGURA, "height": ALTURA})
    page.on("pageerror", lambda exc: erros.append(str(exc)))
    page.goto(URL, wait_until="load", timeout=30000)

    print("Aguardando boot do motor...")
    time.sleep(11)
    foto(page, "01-primeiro-acesso")

    # O campo de nome já está focado; Enter confirma (text_submitted).
    # Usar o teclado em vez de clicar em coordenada fixa deixa o teste imune
    # a mudanças de layout.
    page.keyboard.type("Henan")
    time.sleep(0.4)
    page.keyboard.press("Enter")
    time.sleep(1.2)
    foto(page, "02-home")

    print("JOGAR...")
    page.mouse.click(CENTRO_X, 700)
    time.sleep(1.6)
    foto(page, "03-categorias")

    print("Escolhendo categoria...")
    page.mouse.click(CENTRO_X, 330)
    time.sleep(1.8)
    foto(page, "04-quiz")

    print("Respondendo (alternativa A)...")
    page.mouse.click(CENTRO_X, 700)
    time.sleep(0.9)
    foto(page, "05-quiz-feedback")

    # deixa a rodada terminar sozinha (timer de 30s por pergunta é longo
    # demais; responde as restantes clicando na primeira alternativa)
    # Responde o restante da rodada. Cliques durante a pausa de feedback são
    # ignorados pelo jogo (botões travados), então em vez de tentar adivinhar o
    # ritmo, clicamos em cadência curta: o primeiro clique de cada pergunta nova
    # é o que vale. Isso torna a captura determinística.
    # A altura das alternativas muda conforme a pergunta tenha imagem ou não,
    # então varremos as posições possíveis: o primeiro clique que cair sobre
    # uma alternativa responde, e os demais são ignorados (botões travados).
    print("Concluindo a rodada...")
    # Exatamente uma varredura por pergunta restante: se continuarmos clicando
    # depois da última, os cliques caem na tela de Resultado e iniciam outra
    # rodada.
    ALTURAS = [505, 560, 605, 660, 700, 760, 800, 855]
    for _ in range(4):
        for y in ALTURAS:
            page.mouse.click(CENTRO_X, y)
            time.sleep(0.06)
        time.sleep(2.4)
    time.sleep(4.0)
    foto(page, "06-resultado")

    print("Ranking...")
    page.mouse.click(CENTRO_X, 1034)   # "Ver ranking"
    time.sleep(2.5)
    foto(page, "07-ranking")

    print("Perfil...")
    page.mouse.click(88, 54)           # Voltar -> Home
    time.sleep(2.2)
    page.mouse.click(CENTRO_X, 952)    # Perfil
    time.sleep(2.5)
    foto(page, "08-perfil")

    browser.close()

print(f"\nErros JS de página: {len(erros)}")
for e in erros:
    print(f"  ✘ {e}")
print("Playthrough concluído.")
