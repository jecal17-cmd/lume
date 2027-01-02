#!/usr/bin/env python3
"""Refaz os moldes da M11 (Atalho das escoras) como galho alto sobre o vazio.

Mantem a fisica (topo do galho = polilinha do solido do layout) e desenha o corpo do galho
mais grosso para baixo, o tronco oco no fim e ceu/neblina embaixo (sem agua, sem raizes de apoio).
Uso: python3 tools/molde_m11_galho.py   (depois de `cena.py molde m11`)
"""
import json
import numpy as np
from PIL import Image, ImageDraw

LAY = "data/mangue_layout.json"
PAS = "docs/arte/cenas/m11/paineis.json"
AR, SOL, TOPO, PASSAGEM = (120, 128, 140), (52, 36, 24), (255, 220, 60), (255, 0, 200)
ESC = 0.8  # px do molde por px do mundo (1920 -> 1536)
TRONCO_X0 = 66760.0


def topo_do_galho(lay):
    for s in lay["solidos"]:
        p = s["pontos"]
        if 59000 < p[0][0] < 60000 and p[0][1] < 2200:
            xs = [q for q in p if q[1] < 2090][: len(p) // 2 + 1]
            xs.sort()
            return [(float(a), float(b)) for a, b in xs]
    raise SystemExit("solido da M11 nao achado")


def espessura(x):
    if x < 60400:
        return 190.0
    if x > 66200:
        return 190.0 + (x - 66200) * 0.1
    return 190.0 - 40.0 * min(1.0, (x - 60400) / 1500.0) if x < 61900 else 150.0


def main():
    lay = json.load(open(LAY))
    pts = topo_do_galho(lay)
    xs = np.array([p[0] for p in pts])
    ys = np.array([p[1] for p in pts])
    pan = json.load(open(PAS))
    for p in pan["paineis"]:
        x0, y0, w, h = p["rect"]
        im = Image.new("RGB", (round(w * ESC), round(h * ESC)), AR)
        d = ImageDraw.Draw(im)

        def m(x, y):
            return ((x - x0) * ESC, (y - y0) * ESC)

        gx = np.arange(59520, 67201, 40.0)
        topo = np.interp(gx, xs, ys)
        base = [m(x, t + espessura(x)) for x, t in zip(gx, topo)]
        cima = [m(x, t) for x, t in zip(gx, topo)]
        d.polygon(cima + base[::-1], fill=SOL)
        d.line(cima, fill=TOPO, width=4)
        # tronco oco no fim: desce ate o fim da pintura
        d.rectangle([*m(TRONCO_X0, 1080), *m(67200, 2310)], fill=SOL)
        d.rectangle([*m(66923, 1880), *m(67123, 2050)], fill=PASSAGEM)
        im.save(f"docs/arte/cenas/m11/molde_{p['i']}_{p['j']}.jpg", quality=92)
    # molde da sala inteira (miniatura 4x menor)
    full = Image.new("RGB", (7680, 1230), AR)
    d = ImageDraw.Draw(full)
    gx = np.arange(59520, 67201, 40.0)
    topo = np.interp(gx, xs, ys)
    cima = [(x - 59520, t - 1080) for x, t in zip(gx, topo)]
    base = [(x - 59520, t + espessura(x) - 1080) for x, t in zip(gx, topo)]
    d.polygon(cima + base[::-1], fill=SOL)
    d.line(cima, fill=TOPO, width=6)
    d.rectangle([TRONCO_X0 - 59520, 0, 7680, 1230], fill=SOL)
    d.rectangle([66923 - 59520, 800, 67123 - 59520, 970], fill=PASSAGEM)
    full.resize((2400, 384)).save("docs/arte/cenas/m11/molde_sala.jpg", quality=92)


if __name__ == "__main__":
    main()
