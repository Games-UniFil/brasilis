"""Gera os efeitos sonoros do jogo (assets/sons/*.wav) por síntese simples.

Sons próprios, sem licença de terceiros. Rodar de novo só se quiser mudar
algum timbre:  python3 tools/gerar_sons.py
"""
import math
import struct
import wave
from pathlib import Path

TAXA = 22050
DESTINO = Path(__file__).resolve().parent.parent / "assets" / "sons"


def nota(freq, dur, vol=0.5, ataque=0.005, harmonicos=(1.0, 0.35, 0.12), queda=6.0):
    n = int(TAXA * dur)
    amostras = []
    for i in range(n):
        t = i / TAXA
        env = min(1.0, t / ataque) * math.exp(-queda * t)
        s = sum(a * math.sin(2 * math.pi * freq * (k + 1) * t) for k, a in enumerate(harmonicos))
        amostras.append(vol * env * s / sum(harmonicos))
    return amostras


def silencio(dur):
    return [0.0] * int(TAXA * dur)


def mixar(*faixas):
    tam = max(len(f) for f in faixas)
    return [sum(f[i] for f in faixas if i < len(f)) for i in range(tam)]


def deslocar(amostras, atraso):
    return silencio(atraso) + amostras


def deslize(f0, f1, dur, vol=0.4, queda=5.0):
    n = int(TAXA * dur)
    out, fase = [], 0.0
    for i in range(n):
        t = i / TAXA
        f = f0 + (f1 - f0) * (i / n)
        fase += 2 * math.pi * f / TAXA
        env = min(1.0, t / 0.006) * math.exp(-queda * t)
        # onda levemente "quadrada" (soma de ímpares) para soar mais de jogo
        s = math.sin(fase) + 0.3 * math.sin(3 * fase) + 0.12 * math.sin(5 * fase)
        out.append(vol * env * s / 1.42)
    return out


def salvar(nome, amostras):
    DESTINO.mkdir(parents=True, exist_ok=True)
    pico = max(1e-9, max(abs(a) for a in amostras))
    escala = min(1.0, 0.9 / pico)
    with wave.open(str(DESTINO / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes(b"".join(struct.pack("<h", int(a * escala * 32767)) for a in amostras))
    print("gerado:", nome)


DO5, MI5, SOL5, DO6, MI6, SOL6 = 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0

salvar("clique", nota(880, 0.07, 0.35, queda=45))
salvar("acerto", mixar(nota(MI6, 0.32, 0.45, queda=9), deslocar(nota(SOL6, 0.4, 0.45, queda=8), 0.08)))
salvar("erro", mixar(deslize(330, 196, 0.32, 0.45, 6), deslocar(deslize(247, 147, 0.3, 0.3, 7), 0.06)))
salvar("tique", nota(1200, 0.05, 0.25, harmonicos=(1.0, 0.2), queda=60))
salvar("vitoria", mixar(
    nota(DO5, 0.5, 0.35, queda=5),
    deslocar(nota(MI5, 0.5, 0.35, queda=5), 0.11),
    deslocar(nota(SOL5, 0.5, 0.35, queda=5), 0.22),
    deslocar(nota(DO6, 0.9, 0.42, queda=3.2), 0.33),
    deslocar(nota(MI6, 0.9, 0.2, queda=3.2), 0.33),
))
salvar("conquista", mixar(nota(SOL5, 0.25, 0.4, queda=8), deslocar(nota(DO6, 0.25, 0.4, queda=8), 0.09),
                          deslocar(nota(MI6, 0.5, 0.4, queda=5), 0.18)))
