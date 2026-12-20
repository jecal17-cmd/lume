#!/usr/bin/env python3
"""Nos do gancho pintados dentro de uma sala pronta (docs/06, "Pintar dentro de uma pintura pronta").

  python tools/nos.py recorte <sala> <x0> <id,id,...> <saida.jpg>   recorte 1640x1230 do mundo com aros magenta
  <x0> e o x do mundo; em sala alta use <x0,y0>.
  python tools/nos.py colar   <sala> <x0> <id,id,...> <editado.png> cola so os nos e os cipos, marca "pintado"
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H, TAM = 1640, 1230, (1152, 864)


def achar_layout(sala):
    for nome in sorted(os.listdir(os.path.join(RAIZ, "data"))):
        if nome.endswith("_layout.json"):
            caminho = os.path.join(RAIZ, "data", nome)
            if any(s["id"] == sala for s in json.load(open(caminho, encoding="utf-8")).get("salas", [])):
                return caminho
    raise SystemExit("sala sem layout: " + sala)


def abrir(sala):
    pasta = os.path.join(RAIZ, "assets", "art", "cenas", sala)
    cena = json.load(open(os.path.join(pasta, "cena.json"), encoding="utf-8"))
    im = Image.new("RGB", tuple(cena["tamanho"]))
    for p in cena["fundo"]:
        im.paste(Image.open(os.path.join(pasta, p["arquivo"])).convert("RGB"), (p["x"], p["y"]))
    return pasta, cena, im


def main():
    acao, sala, x0, ids, arq = sys.argv[1:]
    LAYOUT = achar_layout(sala)
    canto, ids = [int(v) for v in x0.split(",")], ids.split(",")
    x0 = canto[0]
    texto = open(LAYOUT, encoding="utf-8").read()
    l = json.loads(texto)
    rect = next(s["rect"] for s in l["salas"] if s["id"] == sala)
    y0 = canto[1] if len(canto) > 1 else rect[1]
    nos = [n for n in l["nos"] if n["id"] in ids]
    assert len(nos) == len(ids)
    pasta, cena, im = abrir(sala)
    caixa = (x0 - rect[0], y0 - rect[1], x0 - rect[0] + W, y0 - rect[1] + H)
    k = TAM[0] / W
    if acao == "recorte":
        c = im.crop(caixa).resize(TAM, Image.LANCZOS)
        d = ImageDraw.Draw(c)
        for n in nos:
            x, y, r = (n["x"] - x0) * k, (n["y"] - y0) * k, 24
            d.ellipse([x - r, y - r, x + r, y + r], outline=(255, 0, 255), width=8)
        c.save(arq, quality=95)
        return
    antes = im.crop(caixa)
    depois = Image.open(arq).convert("RGB").resize((W, H), Image.LANCZOS)
    a = np.asarray(antes.filter(ImageFilter.GaussianBlur(2)), np.float32)
    b = np.asarray(depois.filter(ImageFilter.GaussianBlur(2)), np.float32)
    muda = Image.fromarray(((np.abs(a - b).max(2) > 16) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(13))
    lugar = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(lugar)
    for n in nos:
        x, y = n["x"] - x0, n["y"] - y0
        d.rectangle([x - 70, 0, x + 70, y], fill=255)
        d.ellipse([x - 75, y - 75, x + 75, y + 95], fill=255)
    m = np.minimum(np.asarray(muda), np.asarray(lugar))
    im.paste(depois, caixa[:2], Image.fromarray(m).filter(ImageFilter.GaussianBlur(4)))
    for p in cena["fundo"]:
        nome = os.path.join(pasta, p["arquivo"])
        w, h = Image.open(nome).size
        if p["x"] < caixa[2] and p["x"] + w > caixa[0] and p["y"] < caixa[3] and p["y"] + h > caixa[1]:
            im.crop((p["x"], p["y"], p["x"] + w, p["y"] + h)).save(nome, quality=88)
    for n in nos:
        n["pintado"] = True
    with open(LAYOUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(l, ensure_ascii=False, indent=1) + ("\n" if texto.endswith("\n") else ""))


if __name__ == "__main__":
    main()
