#!/usr/bin/env python3
"""Aplica ao jogo as edicoes feitas no editor de geometria do celular (docs/20-editor-geometria.md).

Uso: python3 tools/aplicar_geometria.py edicoes.json [--seco]
     (ou: pbpaste | python3 tools/aplicar_geometria.py -)

O texto vem do botao "Copiar" do editor. Os blocos, solidos e aguas sao casados pelo valor ORIGINAL ("orig"),
nao pelo indice; o que ja estava aplicado e ignorado (pode rodar duas vezes). As formas dos corpos (Lume e
bichos) vao para data/formas_geometria.json, que o jogo le sempre. --seco so mostra o que mudaria.
"""
import json
import os
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOL = 0.51


def igual(a, b):
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(igual(x, y) for x, y in zip(a, b))
    return abs(float(a) - float(b)) <= TOL


def rect(b):
    return [b["x"], b["y"], b["w"], b["h"]]


def num(v):
    v = round(float(v))
    return int(v)


def aplicar_rects(lista, edicoes, nome, log):
    for e in edicoes:
        for i, b in enumerate(lista):
            r = rect(b)
            if igual(r, e["orig"]):
                if e["novo"] is None:
                    lista.pop(i)
                    log.append(f"{nome}: apagado {e['orig']}")
                else:
                    b["x"], b["y"], b["w"], b["h"] = [num(v) for v in e["novo"]]
                    log.append(f"{nome}: {e['orig']} -> {e['novo']}")
                break
            if e["novo"] is not None and igual(r, e["novo"]):
                log.append(f"{nome}: {e['novo']} ja aplicado")
                break
        else:
            log.append(f"{nome}: NAO ENCONTRADO {e['orig']} (o layout mudou?)")


def aplicar_solidos(layout, ed, log):
    lista = layout.setdefault("solidos", [])
    for e in ed.get("solidos", []):
        for i, so in enumerate(lista):
            if igual(so["pontos"], e["orig"]) or (e["novo"] is not None and igual(so["pontos"], e["novo"])):
                if e["novo"] is None:
                    lista.pop(i)
                    log.append("solido: apagado")
                else:
                    so["pontos"] = [[num(x), num(y)] for x, y in e["novo"]]
                    if "vazado" in e:
                        so["vazado"] = e["vazado"]
                    log.append(f"solido: {len(e['novo'])} pontos")
                break
        else:
            log.append(f"solido: NAO ENCONTRADO {str(e['orig'])[:60]}")
    for e in ed.get("solidos_novos", []):
        pts = [[num(x), num(y)] for x, y in e["pontos"]]
        if any(igual(so["pontos"], pts) for so in lista):
            log.append("solido novo: ja aplicado")
            continue
        lista.append({"pontos": pts, "vazado": e.get("vazado", False)})
        log.append(f"solido novo: {len(pts)} pontos")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    seco = "--seco" in sys.argv
    if not args:
        print(__doc__)
        return 1
    ed = json.load(sys.stdin if args[0] == "-" else open(args[0], encoding="utf-8"))
    log = []
    layout_rel = ed.get("layout", "").replace("res://", "")
    caminho = os.path.join(RAIZ, layout_rel)
    if layout_rel and os.path.exists(caminho):
        layout = json.load(open(caminho, encoding="utf-8"))
        aplicar_rects(layout.get("blocos", []), ed.get("blocos", []), "bloco", log)
        aplicar_rects(layout.get("aguas", []), ed.get("aguas", []), "agua", log)
        aplicar_solidos(layout, ed, log)
        if not seco:
            with open(caminho, "w", encoding="utf-8") as f:
                json.dump(layout, f, indent=1, ensure_ascii=False)
                f.write("\n")
    elif ed.get("blocos") or ed.get("solidos") or ed.get("aguas") or ed.get("solidos_novos"):
        log.append(f"layout {layout_rel!r} nao existe aqui")
    formas = ed.get("formas", {})
    if formas:
        destino = os.path.join(RAIZ, "data", "formas_geometria.json")
        atual = json.load(open(destino, encoding="utf-8")) if os.path.exists(destino) else {}
        for k, f in formas.items():
            atual[k] = {"tam": [round(f["tam"][0], 1), round(f["tam"][1], 1)],
                        "pos": [round(f["pos"][0], 1), round(f["pos"][1], 1)]}
            log.append(f"forma {k}: {atual[k]['tam']} em {atual[k]['pos']}")
        if not seco:
            with open(destino, "w", encoding="utf-8") as f:
                json.dump(atual, f, indent=1, ensure_ascii=False)
                f.write("\n")
    print("\n".join(log) if log else "Nada a aplicar.")
    print("(simulacao: nada gravado)" if seco else "Gravado.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
