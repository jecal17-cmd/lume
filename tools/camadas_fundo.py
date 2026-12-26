#!/usr/bin/env python3
"""Separa a pintura de cada sala em FRENTE (mascara) e FUNDO distante (ceu por linha, que anda em outra velocidade).
Uso: python3 tools/camadas_fundo.py m2 [m3 ...]   (grava em assets/art/cenas/<sala>/ e anota "camadas" em cena.json)
A mascara (gradiente local da pintura, em 1/8 da escala) diz o que e frente (chao, tronco, folhagem = 1) e o que e fundo
distante (ceu, neblina = 0). Nada e repintado: a frente continua sendo a pintura de hoje, so vira mascara."""
import json
import sys
import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
RAIZ = "assets/art/cenas"
ESC = 8


def caixa(a, r):
    """Desfoque de caixa por soma acumulada, raio r (px)."""
    k = 2 * r + 1
    p = np.pad(a, r, mode="edge")
    c = np.cumsum(np.cumsum(p, 0), 1)
    c = np.pad(c, ((1, 0), (1, 0)))
    s = c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]
    return s / (k * k)


def juntar(sala):
    d = json.load(open(f"{RAIZ}/{sala}/cena.json"))
    w, h = d["tamanho"]
    out = np.zeros((h // ESC + 1, w // ESC + 1, 3), np.float32)
    for p in d["fundo"]:
        im = Image.open(f"{RAIZ}/{sala}/{p['arquivo']}").convert("RGB")
        im = im.resize((max(1, im.width // ESC), max(1, im.height // ESC)), Image.BILINEAR)
        a = np.asarray(im, np.float32) / 255
        x, y = p["x"] // ESC, p["y"] // ESC
        hh, ww = min(a.shape[0], out.shape[0] - y), min(a.shape[1], out.shape[1] - x)
        out[y:y + hh, x:x + ww] = a[:hh, :ww]
    return out


def fechar_embaixo(m, vazio=9):
    """Chao e agua: de baixo para cima tudo e frente, ate um vazio de `vazio` linhas (72 px) sem desenho."""
    h, w = m.shape
    out = m.copy()
    for x in range(w):
        col = m[:, x]
        run = 0
        for y in range(h - 1, -1, -1):
            if col[y] < 0.5:
                run += 1
                if run >= vazio:
                    break
            else:
                run = 0
            out[y, x] = 1.0
    return caixa(out, 1)


def mascara(img):
    g = img.mean(2)
    gy, gx = np.gradient(caixa(g, 1))
    en = caixa(np.hypot(gx, gy), 5)
    escuro = np.clip((0.5 - caixa(g, 4)) / 0.3, 0, 1)
    m = np.clip((en - 0.0025) / 0.008, 0, 1)
    m = np.maximum(m, escuro * np.clip((en - 0.0015) / 0.004, 0, 1))
    m = caixa(m, 2)
    m = np.clip((m - 0.38) / 0.3, 0, 1)
    return fechar_embaixo(m)


def ceu(img, m):
    """Cor do fundo distante por linha: mediana do que a mascara deixou transparente, suavizada na vertical."""
    h = img.shape[0]
    cor = np.zeros((h, 3), np.float32)
    ok = np.zeros(h, bool)
    for y in range(h):
        sel = m[y] < 0.15
        if sel.sum() > 20:
            cor[y] = np.median(img[y][sel], axis=0)
            ok[y] = True
    ys = np.arange(h)
    for c in range(3):
        cor[:, c] = np.interp(ys, ys[ok], cor[ok, c]) if ok.any() else 0.5
    for _ in range(3):
        for c in range(3):
            cor[:, c] = caixa(cor[:, c][:, None], 4)[:, 0]
    return cor


def gerar(sala):
    img = juntar(sala)
    m = mascara(img)
    pasta = f"{RAIZ}/{sala}"
    Image.fromarray((m * 255).astype(np.uint8)).save(f"{pasta}/mascara_placeholder.png")
    c = ceu(img, m)
    Image.fromarray((np.repeat(c[:, None, :], 4, 1) * 255).astype(np.uint8)).save(f"{pasta}/ceu_placeholder.png")
    d = json.load(open(f"{pasta}/cena.json"))
    d["camadas"] = {"mascara": "mascara_placeholder.png", "ceu": "ceu_placeholder.png",
                    "transparente": round(float((m < 0.5).mean()), 3)}
    json.dump(d, open(f"{pasta}/cena.json", "w"), indent=1)
    return img, m, c


if __name__ == "__main__":
    for sala in sys.argv[1:]:
        img, m, c = gerar(sala)
        vis = img * m[..., None] + (1 - m[..., None]) * c[:, None, :]
        Image.fromarray((vis * 255).astype(np.uint8)).save(f"/tmp/cam/{sala}_vis.png")
