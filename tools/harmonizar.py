#!/usr/bin/env python3
"""Harmoniza cor e brilho nas emendas entre salas pintadas (docs/10-coerencia-visual.md).

  python3 tools/harmonizar.py [--area raizes|mangue|grota] [--forca 0.8] [--rampa 1400] [--dry]

Para cada par de salas vizinhas, mede a media e o desvio por canal na faixa de 400 px de cada lado da emenda
(janela de 1080 px de altura acima do chao mais baixo), define um alvo no meio e puxa a pintura de cada sala para
ele, com peso 1 na borda e 0 a `rampa` px para dentro. So muda tom; o desenho e a fisica nao mudam.
Le sempre as pecas do HEAD do git (idempotente) e regrava as pecas em assets/art/cenas/<sala>/.
"""
import argparse
import io
import json
import os
import subprocess

import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARQ = "assets/art/cenas"
# pares que mudam de proposito (toca, interior): nao harmoniza
PULAR = {("m7", "m8"), ("m8", "m9"), ("r3", "r4"), ("r4", "r5")}
BANDA = 400


def git_bytes(rel):
    return subprocess.run(["git", "show", "HEAD:" + rel], cwd=RAIZ, check=True, capture_output=True).stdout


def carregar(sala):
    cj = json.loads(git_bytes(f"{ARQ}/{sala}/cena.json"))
    w, h = cj["tamanho"]
    esc = cj.get("escala", 1.0)
    tela = np.zeros((int(h / esc), int(w / esc), 3), np.uint8)
    for p in cj["fundo"]:
        im = np.asarray(Image.open(io.BytesIO(git_bytes(f"{ARQ}/{sala}/{p['arquivo']}"))).convert("RGB"))
        y, x = p["y"], p["x"]
        hh, ww = min(im.shape[0], tela.shape[0] - y), min(im.shape[1], tela.shape[1] - x)
        tela[y:y + hh, x:x + ww] = im[:hh, :ww]
    return cj, tela


def janela(tela, r, y_chao):
    """Linhas da pintura que correspondem a 1080 px do mundo acima de y_chao."""
    fim = int(y_chao - r[1])
    ini = max(0, fim - 1080)
    fim = min(tela.shape[0], max(fim, ini + 1))
    return ini, fim


def stats(faixa):
    f = faixa.reshape(-1, 3).astype(np.float32)
    return f.mean(0), f.std(0) + 1e-3


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--area", action="append")
    ap.add_argument("--forca", type=float, default=0.8)
    ap.add_argument("--rampa", type=int, default=1400)
    ap.add_argument("--dry", action="store_true")
    a = ap.parse_args()
    for nome, pre in (("raizes", "r"), ("mangue", "m"), ("grota", "g")):
        if a.area and nome not in a.area:
            continue
        lay = json.load(open(os.path.join(RAIZ, f"data/{nome}_layout.json"), encoding="utf-8"))
        rect = {s["id"]: s["rect"] for s in lay["salas"] if s.get("cena")}
        ids = [f"{pre}{i}" for i in range(1, 13) if f"{pre}{i}" in rect]
        cena = {i: carregar(i) for i in ids}
        tel = {i: cena[i][1].astype(np.float32) for i in ids}
        for x, y in zip(ids, ids[1:]):
            if (x, y) in PULAR:
                continue
            A, B = rect[x], rect[y]
            if abs(A[0] + A[2] - B[0]) > 5 or min(A[1] + A[3], B[1] + B[3]) - max(A[1], B[1]) < 300:
                continue  # so emendas laterais (as verticais nao entram)
            chao = min(A[1] + A[3], B[1] + B[3])
            ia = janela(cena[x][1], A, chao)
            ib = janela(cena[y][1], B, chao)
            fa = cena[x][1][ia[0]:ia[1], -BANDA:]
            fb = cena[y][1][ib[0]:ib[1], :BANDA]
            ma, sa = stats(fa)
            mb, sb = stats(fb)
            mt, st = (ma + mb) / 2, np.sqrt(sa * sb)
            print(f"{x}->{y} media {ma.astype(int)} / {mb.astype(int)} -> {mt.astype(int)}")
            for sala, lado, m0, s0 in ((x, "dir", ma, sa), (y, "esq", mb, sb)):
                im = tel[sala]
                larg = im.shape[1]
                ramp = min(a.rampa, larg // 2)
                if lado == "esq":
                    w = np.clip(1 - np.arange(larg, dtype=np.float32) / ramp, 0, 1)
                else:
                    w = np.clip(1 - (larg - 1 - np.arange(larg, dtype=np.float32)) / ramp, 0, 1)
                w = (w * w * (3 - 2 * w) * a.forca)[None, :, None]
                g = np.clip(st / s0, 0.75, 1.35)
                tr = (im - m0) * g + mt
                tel[sala] = im * (1 - w) + tr * w
        if a.dry:
            continue
        for i in ids:
            cj, _ = cena[i]
            tela = np.clip(tel[i], 0, 255).astype(np.uint8)
            for p in cj["fundo"]:
                ant = Image.open(io.BytesIO(git_bytes(f"{ARQ}/{i}/{p['arquivo']}")))
                ww, hh = ant.size
                novo = Image.fromarray(tela[p["y"]:p["y"] + hh, p["x"]:p["x"] + ww])
                novo.save(os.path.join(RAIZ, ARQ, i, p["arquivo"]), quality=92)


if __name__ == "__main__":
    main()
