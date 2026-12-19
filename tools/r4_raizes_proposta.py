# Parede de raizes da passagem "raizes_canto" (sala 4) feita com as raizes da propria pintura
import json, sys
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

R = __import__('os').path.dirname(__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from importlib.machinery import SourceFileLoader
c = json.load(open(R + '/assets/art/cenas/r4/cena.json'))
W, H = c['tamanho']
pint = Image.new('RGB', (W, H))
for p in c['fundo']:
    pint.paste(Image.open(f"{R}/assets/art/cenas/r4/{p['arquivo']}").convert('RGB'), (p['x'], p['y']))
SX, SY = 12480, -1080
# fonte: o feixe de raizes grossas a direita do canto (mundo 12880-12990, 830-1030)
src = pint.crop((12880 - SX, 830 - SY, 12990 - SX, 1030 - SY))
w, h = 110, 200
out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
a = np.asarray(src, np.float32)
lum = a.mean(2)
# raiz = marrom (vermelho > azul); a pedra azulada do fundo fica de fora
marrom = np.clip(((a[..., 0] - a[..., 2]) - 4) / 14, 0, 1)
alfa = Image.fromarray((marrom * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))
img = src.convert('RGBA'); img.putalpha(alfa)
out.alpha_composite(img, (0, 0))
out.alpha_composite(img.transpose(Image.FLIP_LEFT_RIGHT), (-20, 0))
# miolo escuro entre as raizes, para ler como parede fechada
m = np.asarray(out, np.float32)
fundo = np.array([24, 20, 16], np.float32)
k = (1 - m[..., 3:4] / 255.0) * 0.7
v = np.ones((h, 1, 1), np.float32); v[:20, 0, 0] = np.linspace(0, 1, 20)
hx = np.ones((1, w, 1), np.float32); hx[0, :14, 0] = np.linspace(0, 1, 14); hx[0, -14:, 0] = np.linspace(1, 0, 14)
k = k * v * hx
m[..., :3] = m[..., :3] * (1 - k) + fundo * k
m[..., 3] = np.maximum(m[..., 3], k[..., 0] * 255 / 0.85 * 0.95)
ell = Image.new('L', (w, h), 0); ImageDraw.Draw(ell).rounded_rectangle([8, 18, w - 8, h + 30], radius=40, fill=255)
ell = np.asarray(ell.filter(ImageFilter.GaussianBlur(7)), np.float32) / 255.0
m[..., 3] *= ell
Image.fromarray(np.clip(m, 0, 255).astype(np.uint8), 'RGBA').save(R + '/assets/art/cenas/r4/obj_raizes_canto_placeholder.png')
c.setdefault('objetos', {})['raizes_canto'] = {"arquivo": "obj_raizes_canto_placeholder.png", "x": 12795 - SX, "y": 830 - SY}
json.dump(c, open(R + '/assets/art/cenas/r4/cena.json', 'w'), indent=1)
print('ok')
