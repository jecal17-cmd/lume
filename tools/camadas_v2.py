#!/usr/bin/env python3
"""Fundo em camadas de verdade (regra 18), piloto M2: separa a pintura da sala em
 FRENTE (chao, troncos, copas: o que a Lume pisa ou toca) e FUNDO (ceu, agua, arvores distantes), este em camadas
 que andam mais devagar que a camera. Grava em assets/art/cenas/<sala>/camadas/ e anota "camadas_v2" em cena.json.
Uso: python3 tools/camadas_v2.py m2
Parametros da sala em SALAS. Tudo sai da propria pintura (nada repintado); se a qualidade nao bastar, o Gemini pinta o fundo."""
import json
import sys
import numpy as np
from PIL import Image
import camadas_fundo as cf

Image.MAX_IMAGE_PIXELS = None
RAIZ = "assets/art/cenas"
VISTA = 1920
Q = 4          # segmentacao em 1/4
SAIDA = 2      # camadas gravadas em 1/2
SALAS = {"m2": {"chao": 211, "ceu_ate": 118, "agua_de": 85, "faixa_arv": (100, 200)}}


def rotular(m):
    """Componentes conexos (4 vizinhos) de uma mascara booleana pequena."""
    h, w = m.shape
    lab = np.zeros((h, w), np.int32)
    n = 0
    for y0, x0 in zip(*np.nonzero(m)):
        if lab[y0, x0]:
            continue
        n += 1
        pilha = [(y0, x0)]
        lab[y0, x0] = n
        while pilha:
            y, x = pilha.pop()
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                yy, xx = y + dy, x + dx
                if 0 <= yy < h and 0 <= xx < w and m[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    pilha.append((yy, xx))
    return lab, n


def fechar(m, r):
    a = cf.caixa(m.astype(np.float32), r) > 0.12
    return cf.caixa(a.astype(np.float32), r) > 0.5


def completa(a, b):
    """Preenche os vazios dentro de cada coluna entre o primeiro e o ultimo pixel (copa por dentro)."""
    return a


def gerar(sala):
    P = SALAS[sala]
    d = json.load(open(f"{RAIZ}/{sala}/cena.json"))
    W, H = d["tamanho"]
    cf.ESC = Q
    img = cf.juntar(sala)
    h, w, _ = img.shape
    g = img.mean(2)
    gy, gx = np.gradient(cf.caixa(g, 1))
    en = cf.caixa(np.hypot(gx, gy), 2)
    perto = fechar(en > 0.034, 5)
    copa = cf.caixa(np.hypot(gx, gy), 8) > 0.016     # folhagem: muito detalhe numa janela larga
    copa[P["chao"] - 60:] = False
    perto = fechar(perto | fechar(copa, 6), 12)
    # copa por dentro: entre o primeiro e o ultimo pixel de cada coluna, dentro de 40 linhas, tudo e frente
    for x in range(w):
        ys = np.nonzero(perto[:P["chao"], x])[0]
        if len(ys) > 1:
            for a, b in zip(ys[:-1], ys[1:]):
                if 1 < b - a < 40:
                    perto[a:b, x] = True
    perto[P["chao"]:] = True
    # pedacos de frente soltos (sem ligacao com o chao) sao restos de arvore distante: voltam para o fundo
    lab_p, n_p = rotular(perto)
    chao_labs = set(np.unique(lab_p[P["chao"] - 1:P["chao"] + 1]).tolist()) - {0}
    for k in range(1, n_p + 1):
        if k not in chao_labs:
            perto[lab_p == k] = False
    # arvores distantes: mais escuras que o entorno, fora da frente
    escuro = cf.caixa(g, 22) - g
    longe = (escuro > 0.018) & (~perto)
    longe[:P["faixa_arv"][0]] = False
    longe[P["faixa_arv"][1]:] = False
    longe = cf.caixa(longe.astype(np.float32), 2) > 0.35
    lab, n = rotular(longe)
    arvs = []
    for k in range(1, n + 1):
        ys, xs = np.nonzero(lab == k)
        bw, bh = xs.max() - xs.min() + 1, ys.max() - ys.min() + 1
        if ys.max() < 160 or bw < 20 or bh < 24 or bw > 60 or len(ys) < 0.35 * bw * bh:
            continue
        perto_ao_lado = perto[ys.min():ys.max() + 1, max(0, xs.min() - 14):xs.max() + 15].any()
        if perto_ao_lado and ys.max() < P["chao"] - 10:     # colada na arvore da frente: cortada, nao serve de recorte
            continue
        arvs.append((k, xs.min(), xs.max(), ys.min(), ys.max()))
    arvs.sort(key=lambda a: a[1])
    # --- ceu (linhas acima das arvores): colunas sem copa, espelhadas lado a lado
    topo = P["faixa_arv"][0]
    sujo = cf.caixa(perto[:P['ceu_ate']].any(0)[None, :].astype(np.float32), 14)[0] > 0
    runs, ini = [], None
    for x in range(w + 1):
        if x < w and not sujo[x]:
            ini = x if ini is None else ini
        elif ini is not None:
            if x - ini >= 150:
                runs.append((ini, x))
            ini = None
    print("trechos limpos do ceu (1/4):", runs, "arvores:", len(arvs))
    full = np.asarray(juntar_meia(sala, d), np.float32) / 255
    k = Q // SAIDA          # colunas 1/4 -> 1/2: x2
    def faixa(largura):
        fus = 320
        cur, i = None, 0
        while cur is None or cur.shape[1] < largura + fus:
            a, b = runs[i % len(runs)]
            p = full[:, a * k:b * k]
            if (i // len(runs)) % 2 == 1:
                p = p[:, ::-1]
            if cur is None:
                cur = p
            else:
                r = np.linspace(0, 1, fus)[None, :, None]
                mix = cur[:, -fus:] * (1 - r) + p[:, :fus] * r
                cur = np.concatenate([cur[:, :-fus], mix, p[:, fus:]], 1)
            i += 1
        return cur[:, :int(largura)]
    pasta = f"{RAIZ}/{sala}/camadas"
    import os
    os.makedirs(pasta, exist_ok=True)
    meia = lambda v: int(v * Q / SAIDA)   # linhas 1/4 -> 1/2
    f_ceu, f_agua = 0.25, 0.9
    V = VISTA
    def comprimento(f):
        return (W - V) * f + V
    Lc = int(comprimento(f_ceu) / SAIDA)
    ceu = faixa(Lc)[:meia(P["ceu_ate"])]
    al = np.ones(ceu.shape[:2], np.float32)
    ramp = meia(P["ceu_ate"] - P["agua_de"])
    al[-ramp:] = np.linspace(1, 0, ramp)[:, None]
    save_rgba(f"{pasta}/ceu_placeholder.png", ceu, al)
    # --- agua/horizonte: a propria pintura com as arvores e os troncos tirados (preenchido na horizontal, linha a linha)
    base = cf.caixa((longe | perto).astype(np.float32), 8) > 0
    refl = np.maximum.accumulate(longe[:P["chao"]], axis=0)        # reflexo e base: tudo abaixo da arvore, ate o chao
    base[:P["chao"]] |= cf.caixa(refl.astype(np.float32), 4) > 0
    suj = np.kron(base.astype(np.uint8), np.ones((k, k), np.uint8)).astype(bool)
    a0, a1 = meia(P["agua_de"]), meia(P["chao"] + 30)
    band = full[a0:a1].copy()
    sb = suj[a0:a1, :band.shape[1]]
    xs = np.arange(band.shape[1])
    for y in range(band.shape[0]):
        ok = ~sb[y]
        if ok.sum() > 10 and (~ok).any():
            for c in range(3):
                band[y, :, c] = np.interp(xs, xs[ok], band[y, ok, c])
    La = int(comprimento(f_agua) / SAIDA)
    band = np.asarray(Image.fromarray((band * 255).astype(np.uint8)).resize((La, band.shape[0]), Image.LANCZOS), np.float32) / 255
    al = np.ones(band.shape[:2], np.float32)
    ramp = meia(P["ceu_ate"] - P["agua_de"])
    al[:ramp] = np.linspace(0, 1, ramp)[:, None]
    save_rgba(f"{pasta}/agua_placeholder.png", band, al)
    # recortes das arvores
    fatores = [0.45, 0.62, 0.78]
    larg = [a[2] - a[1] for a in arvs]
    saida_arv = []
    mq = cf.caixa(longe.astype(np.float32), 1)
    for i, (k, x0, x1, y0, y1) in enumerate(arvs):
        pad = 8
        X0, X1, Y0, Y1 = max(0, x0 - pad), min(w, x1 + pad), max(0, y0 - pad), min(h, y1 + pad)
        alfa = np.kron(np.clip(mq[Y0:Y1, X0:X1] * 1.2, 0, 1), np.ones((Q // SAIDA, Q // SAIDA), np.float32))
        rgb = full[int(Y0 * Q / SAIDA):int(Y0 * Q / SAIDA) + alfa.shape[0], int(X0 * Q / SAIDA):int(X0 * Q / SAIDA) + alfa.shape[1]]
        alfa = alfa[:rgb.shape[0], :rgb.shape[1]]
        nome = f"arvore_{i}_placeholder.png"
        save_rgba(f"{pasta}/{nome}", rgb, alfa)
        f = fatores[i % 3]
        saida_arv.append({"arquivo": "camadas/" + nome, "x": int((X0 * Q) ), "y": int(Y0 * Q), "fator": f})
    # mascara da frente (1/4)
    fr = cf.caixa(perto.astype(np.float32), 1)
    Image.fromarray((fr * 255).astype(np.uint8)).save(f"{pasta}/frente_placeholder.png")
    d["camadas_v2"] = {"frente": "camadas/frente_placeholder.png", "ceu": {"arquivo": "camadas/ceu_placeholder.png", "fator": f_ceu},
                       "agua": {"arquivo": "camadas/agua_placeholder.png", "fator": f_agua, "y": a0 * SAIDA},
                       "arvores": saida_arv, "escala_camadas": SAIDA, "vista": V}
    d.pop("camadas", None)
    json.dump(d, open(f"{RAIZ}/{sala}/cena.json", "w"), indent=1)
    print("ok", len(saida_arv), "arvores")


def save_rgba(p, rgb, a):
    out = np.concatenate([rgb, a[..., None]], 2)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA").save(p)


def juntar_meia(sala, d):
    W, H = d["tamanho"]
    o = Image.new("RGB", (W // SAIDA + 1, H // SAIDA + 1))
    for p in d["fundo"]:
        im = Image.open(f"{RAIZ}/{sala}/{p['arquivo']}").convert("RGB")
        im = im.resize((im.width // SAIDA, im.height // SAIDA), Image.LANCZOS)
        o.paste(im, (p["x"] // SAIDA, p["y"] // SAIDA))
    return o


if __name__ == "__main__":
    for s in sys.argv[1:]:
        gerar(s)
