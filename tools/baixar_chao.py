#!/usr/bin/env python3
"""Baixa o chao pisavel do Mangue para o meio do caminho pintado (pedido do Jean, 25/12/2026).

A fisica estava na borda de cima da faixa pintada; a Lume tem de andar no meio dela.
Medido sala a sala nas pinturas (faixa de terra clara acima da terra escura):
  m1 24 a 32 px (encosta) | m2, m3 32 | m4 a m9 e m13 38 (M10 e M12 ja estavam certas e nao mudam) | m11 (tronco fino) 22.
Roda uma vez sobre o layout antigo (guarda o deslocamento aplicado em "chao_baixado"; recusa repetir).
Uso: python3 tools/baixar_chao.py [--ver]
"""
import json, sys, os

CAMINHO = os.path.join(os.path.dirname(__file__), "..", "data", "mangue_layout.json")
L = json.load(open(CAMINHO))

# (primeiro ponto do solido) -> lista de (x, deslocamento); entre os pontos interpola
SOLIDOS = {
    (0, 1398): [(0, 24), (2400, 32), (3840, 32)],
    (3840, 1959): [(3840, 32), (13440, 32)],
    (13440, 1957): [(13440, 32), (14605, 32)],
    (14790, 1990): [(14790, 32), (15725, 32)],
    (15955, 1992): [(15955, 32), (16710, 32)],
    (17120, 2060): [(17120, 32), (17840, 32)],
    (18070, 2050): [(18070, 32), (18800, 32), (19200, 38)],
    (19200, 2014): [(19200, 38), (24960, 38)],
    (24960, 2058): [(24960, 38), (25905, 38)],
    (27430, 2100): [(27430, 38), (28325, 38)],
    (29615, 2100): [(29615, 38), (31255, 38)],
    (32745, 2100): [(32745, 38), (34560, 38)],
    (34560, 2060): [(34560, 38), (38400, 38)],
    (38400, 2058): [(38400, 38), (39355, 38)],
    (41880, 2075): [(41880, 38), (42600, 38)],
    (44040, 2098): [(44040, 38), (44860, 38)],
    (48690, 2110): [(48690, 38), (49920, 38)],
    (55680, 3123): [(55680, 38), (57030, 38)],
    (58630, 3240): [(58630, 38), (58950, 38), (59520, 0)],   # emenda com a M10, que ja estava certa
    (59520, 2070): [(59520, 22), (67200, 22)],   # tronco fino do atalho das escoras: meio do tronco
}
# solidos que ficam como estao: arcos de raiz, rochas, plataformas finas (vazado) e reflexos
# blocos "chao" por sala (x inicial) -> deslocamento
BLOCOS = {
    (49920, 2047): 38, (53780, 2047): 38, (52160, 2582): 38, (49920, 3123): 38,
    (44000, 3140): 38,   # M10 e M12 (Jean, 25/12): ja andavam na linha certa, ficam como estavam
}
TIPOS_DE_CHAO_NO_AR = ("maruim", "baiacu", "aranha", "medusa", "lacraia")


def interp(tab, x):
    if x <= tab[0][0]:
        return tab[0][1]
    for (xa, ya), (xb, yb) in zip(tab, tab[1:]):
        if xa <= x <= xb:
            return ya + (yb - ya) * (x - xa) / (xb - xa) if xb != xa else yb
    return tab[-1][1]


def _mais_perto(y, atual, ye):
    """Entre chaos empilhados na mesma coluna (salas de cima e de baixo), o mais perto da entidade."""
    return (y < atual) if ye is None else abs(y - ye) < abs(atual - ye)


def topo_antigo(x, ye=None):
    """y do topo do chao antigo em x (solidos e blocos que vamos baixar) e o deslocamento ali."""
    melhor = None
    for so in L["solidos"]:
        k = tuple(so["pontos"][0])
        if k not in SOLIDOS:
            continue
        pts = so["pontos"]
        xs = [p[0] for p in pts]
        if not (min(xs) <= x <= max(xs)):
            continue
        for a, b in zip(pts, pts[1:] + pts[:1]):
            if a[0] != b[0] and min(a[0], b[0]) <= x <= max(a[0], b[0]):
                y = a[1] + (x - a[0]) / (b[0] - a[0]) * (b[1] - a[1])
                if melhor is None or _mais_perto(y, melhor[0], ye):
                    melhor = (y, interp(SOLIDOS[k], x))
    for b in L["blocos"]:
        k = (b["x"], b["y"])
        if k in BLOCOS and b["x"] <= x <= b["x"] + b["w"]:
            if melhor is None or _mais_perto(b["y"], melhor[0], ye):
                melhor = (b["y"], BLOCOS[k])
    return melhor


def main():
    if L.get("chao_baixado"):
        sys.exit("ja aplicado (chao_baixado)")
    log = []
    # 1. entidades primeiro (usam o chao antigo)
    def baixa(e, tipo=None, chave_y="y"):
        if tipo in TIPOS_DE_CHAO_NO_AR:
            return
        t = topo_antigo(e["x"], e[chave_y])
        if t is None:
            return
        y0, off = t
        if y0 - 40 <= e[chave_y] <= y0 + 14:
            log.append((tipo or "?", e.get("id", ""), e["x"], e[chave_y], round(off)))
            e[chave_y] = round(e[chave_y] + off)
            return True
    for e in L["bichos"]:
        if baixa(e, e["tipo"]) and "bloco" in e:
            pass
    for k in ("pousos", "portas", "itens"):
        for e in L[k]:
            baixa(e, k)
    for e in L.get("ecos", []):
        baixa(e, "eco")
    for e in L.get("cururus", []):
        if baixa(e, "cururu") and "olha" in e:
            pass
    baixa(L["raiz_mestra"], "raiz_mestra")
    sp = {"x": L["spawn"][0], "y": L["spawn"][1]}
    if baixa(sp, "spawn"):
        L["spawn"] = [sp["x"], sp["y"]]
    # 2. solidos
    for so in L["solidos"]:
        k = tuple(so["pontos"][0])
        if k not in SOLIDOS:
            continue
        tab = SOLIDOS[k]
        pts = so["pontos"]
        ymax = max(p[1] for p in pts)
        novos = []
        for p in pts:
            if p[1] >= ymax - 5 and p[1] > min(q[1] for q in pts) + 60:   # borda de baixo fica
                novos.append([p[0], p[1]])
            else:
                novos.append([p[0], round(p[1] + interp(tab, p[0]))])
        # a borda de baixo nunca pode ficar acima do novo topo
        topo = max(p[1] for p in novos if p[1] != ymax)
        if topo >= ymax - 10:
            ymax2 = topo + 40
            novos = [[p[0], ymax2] if p[1] == ymax and p in pts else p for p in novos]
        so["pontos"] = novos
    # 3. blocos
    for b in L["blocos"]:
        k = (b["x"], b["y"])
        if k in BLOCOS and b.get("tipo") == "chao":
            off = BLOCOS[k]
            b["y"] += off
            b["h"] -= off
    # cipo que sobe ao chao da toca (M8): o topo acompanha o chao, o pe fica onde estava
    for c in L["cipos"]:
        if c["x"] == 53650:
            c["y"] += 19
            c["altura"] -= 38
    L["chao_baixado"] = True
    json.dump(L, open(CAMINHO, "w"), indent=1, ensure_ascii=False)
    for l in log:
        print("desce", *l)


main()
