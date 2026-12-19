# Abre a passagem pintada na saida da sala 2 (x 9380-9600 do mundo): chao de pedra continua e um oco escuro
import numpy as np, sys
from PIL import Image, ImageDraw, ImageFilter
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB')        # tile local x0 = 4096 (mundo 3840+4096 = 7936)
OX = 7936
def X(x): return x - OX
a = np.asarray(im).astype(np.float32)
# 1) oco escuro sob o tronco: elipse cortada pelo chao, com borda suave
m = Image.new('L', im.size, 0); d = ImageDraw.Draw(m)
d.ellipse([X(9370), 770, X(9830), 1190], fill=255)
d.rectangle([0, 975, im.size[0], 1230], fill=0)
m = m.filter(ImageFilter.GaussianBlur(14))
k = np.asarray(m).astype(np.float32)[..., None] / 255.0
yy = np.arange(im.size[1])[:, None, None]
fundo = np.array([14, 24, 30], np.float32) + np.clip((yy - 820) / 160.0, 0, 1) * np.array([10, 16, 18], np.float32)
a = a * (1 - k * 0.97) + fundo * (k * 0.97)
# 2) chao: copia a faixa de pedra de 9050-9250 para 9330-9600 (mistura nas bordas)
faixa = np.asarray(im).astype(np.float32)[925:1010, X(9050):X(9330)]
w = faixa.shape[1]
for x0 in (X(9330), X(9330) + w - 60):
    x1 = min(x0 + w, a.shape[1])
    seg = faixa[:, :x1 - x0]
    r = np.ones(seg.shape[1], np.float32); n = 40
    r[:n] = np.linspace(0, 1, n); r[-n:] = np.minimum(r[-n:], np.linspace(1, 0, n))
    v = np.ones(seg.shape[0], np.float32); v[:12] = np.linspace(0, 1, 12); v[-25:] = np.linspace(1, 0, 25)
    al = (r[None, :] * v[:, None])[..., None]
    sombra = 0.55 + 0.45 * (1 - np.clip((np.arange(x0, x1) - X(9420)) / 180.0, 0, 1))[None, :, None]
    a[925:1010, x0:x1] = a[925:1010, x0:x1] * (1 - al) + seg * sombra * al
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(out, quality=93)
