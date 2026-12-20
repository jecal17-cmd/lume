#!/usr/bin/env python3
"""Auditoria de coerencia: a fisica e os objetos do layout desenhados por cima da pintura de cada sala.

  python tools/auditar.py mangue m12 [x0 y0 largura altura] saida.jpg [escala]

Vermelho: topo onde se pisa (cheio = macico, tracejado = vazado). Laranja: solidos livres. Azul: agua.
Magenta: nos do gancho. Verde: cipos. Amarelo: bichos, itens e portas. Grade a cada 200 px, com coordenada da sala.
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def pintura(l, sala):
    r = next(s for s in l["salas"] if s["id"] == sala)
    im = Image.new("RGB", (r["rect"][2], r["rect"][3]), (40, 40, 46))
    pasta = os.path.join(RAIZ, "assets", "art", "cenas", r.get("cena") or "")
    arq = os.path.join(pasta, "cena.json")
    if r.get("cena") and os.path.exists(arq):
        cena = json.load(open(arq, encoding="utf-8"))
        k = r["rect"][2] / cena["tamanho"][0]
        for p in cena["fundo"]:
            peca = Image.open(os.path.join(pasta, p["arquivo"])).convert("RGB")
            if abs(k - 1) > 0.001:
                peca = peca.resize((round(peca.width * k), round(peca.height * k)))
            im.paste(peca, (round(p["x"] * k), round(p["y"] * k)))
    return r["rect"], im


def desenhar(area, sala):
    l = json.load(open(os.path.join(RAIZ, "data", area + "_layout.json"), encoding="utf-8"))
    (X, Y, W, H), im = pintura(l, sala)
    d = ImageDraw.Draw(im, "RGBA")
    f = ImageFont.load_default(26)
    for x in range(0, W, 200):
        d.line([x, 0, x, H], fill=(255, 255, 255, 45))
        d.text((x + 3, 2), str(x), fill=(255, 255, 255, 200), font=f)
        d.text((x + 3, H - 30), str(x), fill=(255, 255, 255, 200), font=f)
    for y in range(0, H, 200):
        d.line([0, y, W, y], fill=(255, 255, 255, 45))
        for x in range(0, W, 1920):
            d.text((x + 3, y + 2), str(y), fill=(255, 255, 255, 200), font=f)
    for a in l.get("aguas", []):
        d.rectangle([a["x"] - X, a["y"] - Y, a["x"] - X + a["w"], a["y"] - Y + a["h"]], fill=(60, 120, 255, 70))
    for b in l["blocos"]:
        x, y, w, h = b["x"] - X, b["y"] - Y, b["w"], b["h"]
        if x > W or y > H or x + w < 0 or y + h < 0:
            continue
        d.rectangle([x, y, x + w, y + h], fill=(255, 0, 0, 40), outline=(255, 0, 0, 150))
        if b.get("vazado"):
            for t in range(x, x + w, 40):
                d.line([t, y, min(t + 22, x + w), y], fill=(255, 60, 0, 255), width=8)
        else:
            d.line([x, y, x + w, y], fill=(255, 0, 0, 255), width=8)
    for s in l.get("solidos", []):
        p = [(a - X, b - Y) for a, b in s["pontos"]]
        d.polygon(p, fill=(255, 150, 0, 70), outline=(255, 170, 0, 255), width=5)
    for c in l.get("cipos", []):
        x, y, h = c["x"] - X, c["y"] - Y, c.get("altura", 288)
        d.rectangle([x - 20, y - h / 2, x + 20, y + h / 2], outline=(0, 255, 0, 255), width=5)
    for n in l.get("nos", []):
        x, y = n["x"] - X, n["y"] - Y
        d.ellipse([x - 40, y - 40, x + 40, y + 40], outline=(255, 0, 255, 255), width=6)
    for k in ("bichos", "morcegos", "itens", "ecos", "murais", "cururus", "portas", "pousos", "bolhas"):
        for o in l.get(k, []):
            x, y = o.get("x", -1e9) - X, o.get("y", 0) - Y
            if 0 <= x <= W and 0 <= y <= H:
                d.ellipse([x - 12, y - 12, x + 12, y + 12], fill=(255, 230, 0, 255), outline=(0, 0, 0, 255))
                d.text((x + 14, y - 34), o.get("tipo") or o.get("id") or k[:-1], fill=(255, 240, 80, 255), font=f,
                       stroke_width=3, stroke_fill=(0, 0, 0, 255))
    return im


def main():
    area, sala, *r = sys.argv[1:]
    im = desenhar(area, sala)
    if len(r) >= 5:
        x, y, w, h = map(int, r[:4])
        im = im.crop((x, y, x + w, y + h))
        r = r[4:]
    if len(r) > 1:
        e = float(r[1])
        im = im.resize((round(im.width * e), round(im.height * e)), Image.LANCZOS)
    im.save(r[0], quality=88)


if __name__ == "__main__":
    main()
