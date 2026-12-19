#!/usr/bin/env python3
"""Recorta a ponta da asa da presa solta (assets/art/rouxinol_preso_solto_placeholder.png) numa peca a parte,
para o jogo bater a asa de verdade em vez de pular como uma foto. O corpo e o desenho inteiro original.
A peca gira em torno do ombro (PIVO) no fenda_luta.gd. Uso: python3 tools/rouxinol_asa.py (da raiz do repo)."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTE = os.path.join(RAIZ, "assets", "art")
ASA = [(56, 17), (66, 12), (82, 13), (84, 22), (93, 31), (93, 37), (80, 43), (72, 47), (60, 45), (54, 36)]
PIVO = (56, 32)   # ombro: a ponta da asa gira em volta deste ponto (o resto da arte fica parado)

def main():
    img = Image.open(os.path.join(ARTE, "rouxinol_preso_solto_placeholder.png")).convert("RGBA")
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).polygon(ASA, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(0.6))
    a = np.asarray(img.split()[3], np.float32) * np.asarray(m, np.float32) / 255.0
    asa = img.copy()
    asa.putalpha(Image.fromarray(a.astype(np.uint8)))
    box = asa.getbbox()
    asa = asa.crop(box)
    pivo_na_asa = (PIVO[0] - box[0], PIVO[1] - box[1])
    print("asa", asa.size, "pivo na asa", pivo_na_asa)
    asa.save(os.path.join(ARTE, "rouxinol_preso_solto_asa_placeholder.png"))

if __name__ == "__main__":
    main()
