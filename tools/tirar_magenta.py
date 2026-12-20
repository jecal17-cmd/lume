"""Tira o resto rosado do fundo magenta em sprites ja recortados (patas finas, musgo, bordas).
uso: tirar_magenta.py arquivo.png ...   (grava por cima)"""
import sys

import numpy as np
from PIL import Image

for f in sys.argv[1:]:
    a = np.asarray(Image.open(f).convert("RGBA")).astype(np.float32)
    m = np.clip(np.minimum(a[..., 0], a[..., 2]) - a[..., 1], 0, None)   # quanto sobra de magenta
    for c in (0, 2):
        a[..., c] -= m * 0.92
    a[..., 3] *= 1.0 - np.clip((m - 40.0) / 120.0, 0, 0.7)      # quase puro: e fundo, nao bicho
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(f)
