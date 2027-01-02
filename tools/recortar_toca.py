"""Recorta a toca gerada no Gemini (fundo magenta) e grava a arte da sala.
uso: recortar_toca.py <sala> <captura.jpg> [x0,y0,x1,y1 da imagem dentro da captura]
Grava assets/art/bichos/chama_mare_buraco_<sala>_placeholder.png (144 px de largura) e a borda da frente
(`tools/borda_toca.py <sala>` roda em seguida)."""
import subprocess
import sys

import numpy as np
from PIL import Image, ImageFilter

sala, arq = sys.argv[1], sys.argv[2]
caixa = tuple(int(v) for v in sys.argv[3].split(",")) if len(sys.argv) > 3 else (0, 0, 931, 698)
im = Image.open(arq).convert("RGB").crop(caixa)
a = np.asarray(im).astype(np.float32)
m = np.clip(np.minimum(a[..., 0], a[..., 2]) - a[..., 1], 0, None)
alpha = 1 - np.clip((m - 25) / 70, 0, 1)
from scipy import ndimage
rot, n = ndimage.label(ndimage.binary_opening(alpha > 0.5, iterations=4))   # abrir tira espinhos finos          # fica so a maior mancha (tira sombras e respingos soltos)
if n > 1:
    maior = 1 + int(np.argmax(ndimage.sum(np.ones_like(alpha), rot, range(1, n + 1))))
    alpha = alpha * ndimage.binary_dilation(rot == maior, iterations=2)
o = Image.fromarray(np.dstack([a, alpha * 255]).astype(np.uint8), "RGBA")
bb = o.getchannel("A").point(lambda v: 255 if v > 128 else 0).getbbox()
o = o.crop(bb)
cont = (np.asarray(o.getchannel("A")) > 128).sum(axis=1)      # tira a linha fina de sombra embaixo
util = np.nonzero(cont > 0.22 * o.width)[0]
o = o.crop((0, 0, o.width, int(util.max()) + 1))
w = 144
o = o.resize((w, max(1, round(o.height * w / o.width))), Image.LANCZOS)
r, g, b, al = o.split()
a2 = al.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.6))
arr = np.asarray(o).astype(np.float32)
borda = (np.asarray(al).astype(np.float32) < 250) | (np.asarray(a2).astype(np.float32) < 250)
for c in (0, 2):
    arr[..., c] = np.where(borda, np.minimum(arr[..., c], arr[..., 1] * 1.25 + 10), arr[..., c])
arr[..., 3] = np.asarray(a2)
p = f"assets/art/bichos/chama_mare_buraco_{sala}_placeholder.png"
Image.fromarray(arr.clip(0, 255).astype(np.uint8)).save(p)
print(p, o.size)
subprocess.run([sys.executable, "tools/borda_toca.py", sala], check=True)
