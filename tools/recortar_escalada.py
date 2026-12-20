#!/usr/bin/env python3
"""Recorta uma folha de escalada da Lume (fundo magenta) em quadros com transparência.

uso: python3 tools/recortar_escalada.py folha.png saida/ cols linhas prefixo escala [--inverter]
- tira o magenta (#FF00FF) e o resto de magenta das bordas (sem halo roxo);
- ancora cada quadro no eixo de agarrar (pontas dos pés), para a Lume não "escorregar" de lado no cipó;
- --inverter grava a ordem de trás para a frente (descida provisória a partir da subida).
Nomes de saída levam _placeholder (regra 4 do CLAUDE.md).
"""
import os, sys
import numpy as np
from PIL import Image

args = [a for a in sys.argv[1:] if not a.startswith("--")]
inverter = "--inverter" in sys.argv
folha, pasta, cols, rows, pref, esc = args[0], args[1], int(args[2]), int(args[3]), args[4], float(args[5])
im = np.asarray(Image.open(folha).convert("RGB")).astype(float)
R, G, B = im[..., 0], im[..., 1], im[..., 2]
mag = np.minimum(R, B) - G              # fundo ~255, personagem <= ~40
a = 1.0 - np.clip((mag - 25.0) / 90.0, 0, 1)
bg = np.array([255.0, 0.0, 255.0])
cor = np.clip((im - (1 - a)[..., None] * bg) / np.maximum(a, 1e-3)[..., None], 0, 255)
fr = (a < 0.999) | (mag > 5)            # borda: R não passa de G+10, B não passa de G+35
cor[..., 0] = np.where(fr, np.minimum(cor[..., 0], cor[..., 1] + 10), cor[..., 0])
cor[..., 2] = np.where(fr, np.minimum(cor[..., 2], cor[..., 1] + 35), cor[..., 2])
out = np.dstack([cor, a * 255]).astype(np.uint8)
H, W = a.shape
qs = []
for j in range(rows):
    for i in range(cols):
        x0, x1, y0, y1 = i * W // cols, (i + 1) * W // cols, j * H // rows, (j + 1) * H // rows
        sub = out[y0:y1, x0:x1]
        ys, xs = np.where(sub[..., 3] > 128)
        qs.append((sub, xs.min(), xs.max(), ys.min(), ys.max()))
GRIP = 12                                # eixo de agarrar: 12 px (da folha) para dentro da ponta direita
esq = max((q[2] - GRIP) - q[1] for q in qs) + 12   # o quanto o corpo passa do eixo, para a esquerda
alt = max(q[4] - q[3] for q in qs) + 24
cw, ch = 2 * esq, alt                              # canvas simétrico: o eixo fica no centro (o flip_h espelha certo)
ordem = list(range(len(qs)))[::-1] if inverter else list(range(len(qs)))
os.makedirs(pasta, exist_ok=True)
for n, k in enumerate(ordem, 1):
    sub, x0, x1, y0, y1 = qs[k]
    ax, cy = x1 - GRIP, (y0 + y1) // 2
    can = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    crop = Image.fromarray(sub).crop((x0 - 12, y0 - 12, x1 + 13, y1 + 13))
    can.paste(crop, (esq - (ax - (x0 - 12)), ch // 2 - (cy - (y0 - 12))), crop)
    can = can.resize((round(cw * esc), round(ch * esc)), Image.LANCZOS)
    can.save(f"{pasta}/{pref}_{n:02d}_placeholder.png")
print("quadros", len(qs), "canvas", can.size, "eixo no centro")
