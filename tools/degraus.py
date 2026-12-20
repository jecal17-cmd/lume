#!/usr/bin/env python3
"""Fluidez: degraus no caminho de quem anda. Acha onde dois chaos encostados tem alturas diferentes, e as
emendas entre salas.  python tools/degraus.py [areas...]   (o passo automatico da Lume vence ate PASSO px)"""
import json
import os
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASSO = 46          # player.gd, DEGRAU: o pe sobe sozinho ate aqui


def chaos(l):
    s = []
    for b in l["blocos"]:
        if b["tipo"] != "teto":
            s.append((b["x"], b["y"], b["x"] + b["w"], b["y"], bool(b.get("vazado")), b["y"] + b["h"]))
    for o in l.get("solidos", []):
        p = o["pontos"]
        n = len(p)
        for i in range(n):
            (x0, y0), (x1, y1) = p[i], p[(i + 1) % n]
            if x1 > x0 and abs(y1 - y0) <= (x1 - x0) * 1.3:
                s.append((x0, y0, x1, y1, bool(o.get("vazado")), max(a[1] for a in p)))
    return s


def topo(s, x, perto, lim=200):
    """chao mais alto em x que nao esteja acima da cabeca de quem vem na altura `perto`"""
    c = []
    for x0, y0, x1, y1, v, _ in s:
        if x0 <= x <= x1:
            y = y0 + (y1 - y0) * (x - x0) / max(1, x1 - x0)
            if abs(y - perto) <= lim:
                c.append(y)
    return c


def achar(a):
    l = json.load(open(os.path.join(RAIZ, "data", a + "_layout.json"), encoding="utf-8"))
    s = chaos(l)
    salas = l["salas"]
    nome = lambda x, y: next((r["id"] for r in salas if r["rect"][0] <= x < r["rect"][0] + r["rect"][2] and r["rect"][1] <= y <= r["rect"][1] + r["rect"][3]), "?")
    vis = set()
    for t in s:
        for x, y in ((t[2], t[3]), (t[0], t[1])):
            dir_ = 1 if x == t[2] else -1
            if any(abs(y - z) < 3 for z in topo(s, x + 6 * dir_, y)):
                continue
            if any(z < y - 3 and z > y - 400 and b > y for x0, z, x1, _, v, b in s if x0 <= x - 6 * dir_ <= x1 and not v and (x0, z) != (t[0], t[1])):
                continue   # enterrado em outro bloco
            viz = [z for z in topo(s, x + 6 * dir_, y, 135)]
            if not viz:
                continue
            z = min(viz, key=lambda q: abs(q - y))
            emenda = any(abs(x - e) < 12 for r in salas for e in (r["rect"][0], r["rect"][0] + r["rect"][2]))
            k = (round(x / 12), round(min(y, z) / 8))
            if k in vis:
                continue
            vis.add(k)
            R = next((r["rect"] for r in salas if r["id"] == nome(x - 3 * dir_, y - 3)), [0, 0])
            yield nome(x - 3 * dir_, y - 3), round(x - R[0]), round(y - R[1]), round(z - y), emenda


if __name__ == "__main__":
    for a in sys.argv[1:] or ["raizes", "mangue", "grota", "mata", "mares", "sertao", "coracao"]:
        for sala, x, y, d, e in achar(a):
            print(f"{a:8} {sala:4} x={x:5} y={y:5} degrau {d:+4d}", "EMENDA DE SALAS" if e else "", "" if abs(d) <= PASSO else "(pulo)")
