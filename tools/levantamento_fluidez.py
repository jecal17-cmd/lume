#!/usr/bin/env python3
"""Levantamento de fluidez (regra de movimento, docs/01): para cada bicho, os ciclos que o codigo toca
(quadros e quadros por segundo) e os desenhos que existem na pasta de arte.
Uso: python3 tools/levantamento_fluidez.py"""
import re, glob, os, collections
raiz = os.path.join(os.path.dirname(__file__), "..")
def arte(nome):
    r = collections.defaultdict(set)
    for pasta in glob.glob(f"{raiz}/assets/art/bichos*"):
        for f in glob.glob(f"{pasta}/{nome}_*_placeholder.png"):
            b = os.path.basename(f)[len(nome) + 1:-len("_placeholder.png")]
            m = re.match(r"(?:[a-z]+_)?(?!\d)(.*?)_?(\d+)$", b)
            if m and m.group(1): r[m.group(1)].add(int(m.group(2)))
            else: r[b].add(1)
    return r
print(f"{'bicho':11} ciclos no codigo (pose: quadros @qps)  |  poses so com 1 desenho")
for f in sorted(glob.glob(f"{raiz}/scripts/enemies/*.gd")):
    nome = os.path.basename(f)[:-3]
    src = open(f, encoding="utf-8").read()
    ciclos = []
    for m in re.finditer(r'"(\w+?)_%d"\s*%\s*\(?_quadro\(([^,]+),\s*(\d+),\s*([\d.]+)\)', src):
        ciclos.append(f"{m.group(1)}:{m.group(3)}@{m.group(4)}")
    for m in re.finditer(r'"(\w+?)_%d"\s*%\s*\(1 \+ int\(_?\w*\s*\*\s*([\d.]+)\)\s*%\s*(\d+)\)', src):
        ciclos.append(f"{m.group(1)}:{m.group(3)}@{m.group(2)}")
    a = arte(nome)
    unicas = sorted(p for p, q in a.items() if len(q) == 1)
    ciclos_arte = sorted(f"{p}x{len(q)}" for p, q in a.items() if len(q) > 1)
    print(f"{nome:11} {' '.join(ciclos) or '-'}  |  arte: {' '.join(ciclos_arte) or '-'}  | 1 desenho: {' '.join(unicas) or '-'}")
