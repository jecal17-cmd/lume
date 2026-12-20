#!/usr/bin/env python3
"""Curva de dificuldade: bichos por tela e o maior trecho sem Pouso, area por area.

  python tools/curva.py            tabela das areas
  python tools/curva.py mata       sala por sala
"""
import json
import os
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AREAS = ["raizes", "mangue", "grota", "mata", "mares", "sertao", "coracao"]


def ler(area):
    l = json.load(open(os.path.join(RAIZ, "data", area + "_layout.json"), encoding="utf-8"))

    def sala(o):
        x, y = (o.get("x", o.get("x1", 0)), o["y"]) if isinstance(o, dict) else o[:2]
        for s in l["salas"]:
            a, b, w, h = s["rect"]
            if a <= x < a + w and b <= y < b + h:
                return s["id"]
        return None

    bichos = [sala(b) for b in l.get("bichos", []) + l.get("morcegos", [])]
    pousos = {sala(p) for p in l.get("pousos", [])}
    saida = []
    for s in l["salas"]:
        telas = s["rect"][2] * s["rect"][3] / (1920 * 1080)
        saida.append((s["id"], telas, bichos.count(s["id"]), s["id"] in pousos))
    return saida


def main():
    if len(sys.argv) > 1:
        for nome, telas, n, pouso in ler(sys.argv[1]):
            print(f"{nome:5} {telas:4.1f} telas  {n:2} bichos  {'Pouso' if pouso else ''}")
        return
    print("area      telas  bichos  por tela  mais cheia        maior trecho sem Pouso")
    for area in AREAS:
        salas = ler(area)
        telas, n = sum(s[1] for s in salas), sum(s[2] for s in salas)
        cheia = max(salas, key=lambda s: s[2] / s[1])
        trecho = pior = 0.0
        for s in salas:
            trecho = 0.0 if s[3] else trecho + s[1]
            pior = max(pior, trecho)
        print(f"{area:9} {telas:5.1f}  {n:6}  {n / telas:8.2f}  {cheia[0]:4} ({cheia[2] / cheia[1]:.1f})        {pior:.1f} telas")


if __name__ == "__main__":
    main()
