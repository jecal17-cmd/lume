"""Tira a franja rosa que o fundo magenta deixa nas bordas finas dos recortes.
uso: tirar_franja.py quadro.png [...]   (mexe so na beirada de 4 px, onde vermelho e azul passam do verde)"""
import sys, glob
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
for p in [f for a in sys.argv[1:] for f in glob.glob(a)]:
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float).copy()
    dentro = ndi.distance_transform_edt(np.pad(a[..., 3] > 128, 1))[1:-1, 1:-1]
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    sobra = np.clip(np.minimum(r - 4, b + 6) - g, 0, None) * (dentro <= 4)
    a[..., 0] = r - sobra * 0.85
    a[..., 2] = b - sobra
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(p)
