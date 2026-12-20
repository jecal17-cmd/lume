#!/usr/bin/env python3
"""Sala pintada a partir de UMA composicao (docs/06-cenas-pintadas.md), para cenas com uma coisa so que
atravessa varios paineis (a arvore da M9). A IA pinta primeiro a sala inteira numa imagem 4:3; depois cada
painel e repintado com mais detalhe por cima do recorte dela.

  python tools/composicao.py partir   <sala> <composicao> <x,y,w,h do mundo>   -> entrada_<i>_<j>.jpg
  python tools/composicao.py igualar  <sala> <composicao> <x,y,w,h> <painel> <pintado.png>
      Grava pintado_<painel>.jpg com a luz e a cor da composicao (so as manchas largas), alinhado a ela.

  python tools/composicao.py colar    <sala> <painel> <editado.png> <x,y,w,h do mundo>
      Leva um pedaco editado de um painel para todos os paineis que mostram o mesmo lugar.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def recorte(comp, mundo, rect, tam):
    k = comp.size[0] / mundo[2]
    x, y = (rect[0] - mundo[0]) * k, (rect[1] - mundo[1]) * k
    return comp.transform(tam, Image.AFFINE, (rect[2] * k / tam[0], 0, x, 0, rect[3] * k / tam[1], y), Image.BICUBIC)


def deslocamento(a, b, m=24):
    """Quanto mover b para casar com a (correlacao de fase nos cinzas sem as manchas largas)."""
    def p(i):
        g = i.convert("L")
        v = np.asarray(g, np.float32) - np.asarray(g.filter(ImageFilter.GaussianBlur(12)), np.float32)
        return np.fft.fft2(v * np.outer(np.hanning(v.shape[0]), np.hanning(v.shape[1])))
    c = p(a) * np.conj(p(b))
    r = np.real(np.fft.ifft2(c / np.maximum(np.abs(c), 1e-3)))
    r = np.roll(r, (m, m), (0, 1))[:2 * m + 1, :2 * m + 1]
    j, i = np.unravel_index(np.argmax(r), r.shape)
    return int(i - m), int(j - m)


def colar(sala, painel, arq, caixa):
    pasta = os.path.join(RAIZ, "docs", "arte", "cenas", sala)
    ps = json.load(open(os.path.join(pasta, "paineis.json"), encoding="utf-8"))["paineis"]
    org = next(p["rect"] for p in ps if "%d_%d" % (p["i"], p["j"]) == painel)
    novo = Image.open(arq).convert("RGB")
    for p in ps:
        r = p["rect"]
        nome = os.path.join(pasta, "pintado_%d_%d.jpg" % (p["i"], p["j"]))
        im = Image.open(nome).convert("RGB")
        k = im.size[0] / r[2]
        a = [(caixa[0] - r[0]) * k, (caixa[1] - r[1]) * k]
        b = [a[0] + caixa[2] * k, a[1] + caixa[3] * k]
        if b[0] <= 0 or b[1] <= 0 or a[0] >= im.size[0] or a[1] >= im.size[1]:
            continue
        masc = Image.new("L", im.size, 0)
        ImageDraw.Draw(masc).rectangle([a[0] + 10, a[1] + 10, b[0] - 10, b[1] - 10], fill=255)
        im.paste(recorte(novo, org, r, im.size), (0, 0), masc.filter(ImageFilter.GaussianBlur(5)))
        im.save(nome, quality=95)
        print("colado em", os.path.basename(nome))


def main():
    if sys.argv[1] == "colar":
        return colar(sys.argv[2], sys.argv[3], sys.argv[4], [float(v) for v in sys.argv[5].split(",")])
    cmd, sala, arq, mundo = sys.argv[1:5]
    mundo = [float(v) for v in mundo.split(",")]
    pasta = os.path.join(RAIZ, "docs", "arte", "cenas", sala)
    info = json.load(open(os.path.join(pasta, "paineis.json"), encoding="utf-8"))
    comp = Image.open(arq).convert("RGB")
    for p in info["paineis"]:
        nome = "%d_%d" % (p["i"], p["j"])
        if cmd == "partir":
            e = recorte(comp, mundo, p["rect"], (1152, 864))
            e.save(os.path.join(pasta, "entrada_%s.jpg" % nome), quality=93)
            print("entrada", nome)
        elif nome == sys.argv[5]:
            novo = Image.open(sys.argv[6]).convert("RGB")
            base = recorte(comp, mundo, p["rect"], novo.size)
            dx, dy = deslocamento(base, novo)
            if (dx, dy) != (0, 0):
                a = np.pad(np.asarray(novo), ((32, 32), (32, 32), (0, 0)), "edge")
                h, w = novo.size[1], novo.size[0]
                novo = Image.fromarray(a[32 - dy:32 - dy + h, 32 - dx:32 - dx + w])
            s = ImageFilter.GaussianBlur(novo.size[0] / 14)
            f = lambda i: np.asarray(i, np.float32)
            fim = f(novo) + f(base.filter(s)) - f(novo.filter(s))
            Image.fromarray(fim.clip(0, 255).astype(np.uint8)).save(os.path.join(pasta, "pintado_%s.jpg" % nome), quality=95)
            print("pintado", nome, "deslocado", dx, dy)


if __name__ == "__main__":
    main()
