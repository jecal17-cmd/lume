#!/usr/bin/env python3
"""Quadros PLACEHOLDER da garca (ave branca dos ecos) por recoloracao em codigo.
Usado so enquanto nao ha folha desenhada no Gemini (cota acabou em 25/12). Mantem pose, tamanho, pega e eixo
exatos da Lume (mesmo quadro, so a cor muda): penas escuras viram brancas com sombra azulada; lanterna e cajado ficam.
Uso: python3 tools/garca_placeholder.py gancho lume_giro lume_balanco  (nomes de arquivos sem numero e sem _placeholder)
Troque pelos desenhos do Gemini quando houver cota (prompt em docs/19-fluidez.md ou na thread do gancho)."""
import sys, glob, os
import numpy as np
from PIL import Image
pasta = sys.argv[1]
for pref in sys.argv[2:]:
    for f in sorted(glob.glob(f"assets/art/{pasta}/{pref}_[0-9][0-9]_placeholder.png")):
        a = np.asarray(Image.open(f).convert("RGBA")).astype(float)
        r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
        lum = 0.3 * r + 0.59 * g + 0.11 * b
        sat = (np.max(a[..., :3], axis=2) - np.min(a[..., :3], axis=2))
        marrom = (r > b + 25) & (r > g)          # cajado
        ciano = (g > r + 25) & (b > r + 15)       # lanterna e brilho
        olho = lum > 215
        pena = ~(marrom | ciano | olho)
        v = np.clip(244.0 - lum * 0.85, 150.0, 246.0)      # escuro vira claro, o relevo fica (invertido e suave)
        out = a.copy()
        out[..., 0] = np.where(pena, v - 6.0, r)
        out[..., 1] = np.where(pena, v + 2.0, g)
        out[..., 2] = np.where(pena, v + 8.0, b)
        out[..., 3] = al
        n = os.path.basename(f).replace("lume_", "garca_")
        Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"assets/art/garca/{n}")
        print(n)
