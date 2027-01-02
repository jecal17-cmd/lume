"""Gera a borda da frente da toca de uma sala (desenhada por cima do caranguejo que afunda).
uso: borda_toca.py <sala>   le assets/art/bichos/chama_mare_buraco_<sala>_placeholder.png
e grava chama_mare_buraco_borda_<sala>_placeholder.png: so os pixels abaixo do labio da frente do buraco
(o labio e a linha mais baixa da abertura escura em cada coluna; fora da abertura segue a ponta mais proxima)."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

sala = sys.argv[1]
d = "assets/art/bichos/chama_mare_%s_" + sala + "_placeholder.png"
im = Image.open(d % "toca").convert("RGBA")
a = np.asarray(im).astype(np.float32)
lum = 0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]
H, W = lum.shape
escuro = (lum < 75) & (a[..., 3] > 128)
rot, n = ndimage.label(escuro)
# a abertura: a mancha escura maior perto do centro
cy, cx = int(H * 0.4), W // 2
melhor, ms = 0, 0
for i in range(1, n + 1):
    ys, xs = np.nonzero(rot == i)
    if len(ys) < 30:
        continue
    d2 = np.hypot(ys.mean() - cy, xs.mean() - cx)
    sc = len(ys) / (1.0 + d2)
    if sc > ms:
        melhor, ms = i, sc
ab = rot == melhor
cols = np.nonzero(ab.any(axis=0))[0]
labio = np.full(W, np.nan)
for x in cols:
    labio[x] = np.nonzero(ab[:, x])[0].max()
x0, x1 = cols.min(), cols.max()
for x in range(W):
    if np.isnan(labio[x]):
        labio[x] = labio[x0] if x < x0 else labio[x1]
labio = ndimage.uniform_filter1d(labio, 5, mode="nearest")
yy = np.arange(H)[:, None]
m = (yy > labio[None, :] + 1).astype(np.float32)
m = ndimage.gaussian_filter(m, 0.7)
out = a.copy()
out[..., 3] = a[..., 3] * m
Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(d % "borda")
print("abertura x", x0, x1, "labio y", labio.min(), labio.max(), "de", H)
