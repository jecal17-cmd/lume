#!/usr/bin/env python3
"""Toca do chama-mare com a terra de cada sala (pedido do Jean, 24/12).

O caranguejo cava onde esta (poses entrar_1, entrar_2, toca, sair); o monte de lama dessas poses
ganha a cor da terra pintada da sala, medida logo abaixo do chao onde ele vive. So a terra muda:
o caranguejo e separado por cor (paletas da pose 'toca', so terra, e das poses 'parado'/'andando',
so caranguejo).

  python3 tools/toca_solo.py mangue [--folha docs/arte/revisao/.../toca_solo.jpg]

Grava assets/art/bichos/chama_mare_<pose>_<sala>_placeholder.png. Rode de novo quando a pintura
de uma sala mudar. Sala sem pintura fica com as poses padrao.
"""
import argparse, json, os
import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BICHOS = os.path.join(RAIZ, "assets", "art", "bichos")
POSES = ["entrar_1", "entrar_2", "toca", "sair"]


def lab(rgb):
    c = rgb / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def rgb(lb):
    fy = (lb[..., 0] + 16) / 116
    fx = fy + lb[..., 1] / 500
    fz = fy - lb[..., 2] / 200
    f = np.stack([fx, fy, fz], -1)
    xyz = np.where(f ** 3 > 0.008856, f ** 3, (f - 16 / 116) / 7.787) * np.array([0.95047, 1.0, 1.08883])
    m = np.array([[3.2406, -1.5372, -0.4986], [-0.9689, 1.8758, 0.0415], [0.0557, -0.2040, 1.0570]])
    c = xyz @ m.T
    c = np.where(c > 0.0031308, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - 0.055, 12.92 * c)
    return np.clip(c * 255, 0, 255)


def kmeans(p, k, it=20, semente=1):
    r = np.random.default_rng(semente)
    c = p[r.choice(len(p), k, replace=False)]
    for _ in range(it):
        d = ((p[:, None] - c[None]) ** 2).sum(-1)
        g = d.argmin(1)
        c = np.array([p[g == i].mean(0) if (g == i).any() else c[i] for i in range(k)])
    return c


def pose(nome):
    return np.asarray(Image.open(os.path.join(BICHOS, "chama_mare_%s_placeholder.png" % nome)).convert("RGBA")).astype(float)


def chao_em(layout, x, y):
    """Topo do chao (bloco ou solido) logo abaixo de (x, y)."""
    melhor = None
    for b in layout.get("blocos", []):
        if b.get("tipo") in ("teto", "parede"):
            continue
        if b["x"] <= x <= b["x"] + b["w"] and b["y"] >= y - 20:
            melhor = b["y"] if melhor is None else min(melhor, b["y"])
    for s in layout.get("solidos", []):
        p = s["pontos"]
        for i in range(len(p)):
            (x1, y1), (x2, y2) = p[i], p[(i + 1) % len(p)]
            if min(x1, x2) <= x <= max(x1, x2) and x1 != x2:
                yy = y1 + (y2 - y1) * (x - x1) / (x2 - x1)
                if yy >= y - 20:
                    melhor = yy if melhor is None else min(melhor, yy)
    return melhor


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("area")
    ap.add_argument("--folha", default="")
    a = ap.parse_args()
    layout = json.load(open(os.path.join(RAIZ, "data", "%s_layout.json" % a.area), encoding="utf-8"))
    salas = {s["id"]: s for s in layout["salas"]}
    # paletas: terra (pose toca) e caranguejo (poses sem terra)
    terra = pose("toca")
    pt = lab(terra[..., :3][terra[..., 3] > 200])
    pc = np.concatenate([lab(q[..., :3][q[..., 3] > 200]) for q in (pose("parado_1"), pose("andando_1"), pose("escudo_1"))])
    ct, cc = kmeans(pt, 8), kmeans(pc, 10)
    mu_s, sd_s = pt.mean(0), pt.std(0)
    alvos = {}
    for b in layout["bichos"]:
        if b["tipo"] != "chama_mare":
            continue
        sala = next((i for i, s in salas.items() if s["rect"][0] <= b["x"] < s["rect"][0] + s["rect"][2]
                     and s["rect"][1] <= b["y"] < s["rect"][1] + s["rect"][3]), "")
        pasta = os.path.join(RAIZ, "docs", "arte", "cenas", sala)
        if not sala or not os.path.exists(os.path.join(pasta, "pintura_inteira.jpg")):
            print(sala or "?", "sem pintura: fica a toca padrao")
            continue
        g = chao_em(layout, b["x"], b["y"])
        if g is None:
            print(sala, "sem chao embaixo de", b["x"], b["y"])
            continue
        area = json.load(open(os.path.join(pasta, "paineis.json"), encoding="utf-8"))["area"]
        pint = Image.open(os.path.join(pasta, "pintura_inteira.jpg")).convert("RGB")
        ex = pint.width / area[2]
        px, py = (b["x"] - area[0]) * ex, (g - area[1]) * ex
        # a superficie onde ele cava (sem a grama verde e sem a terra escura do barranco)
        amostra = np.asarray(pint.crop((int(px - 150 * ex), int(py - 4 * ex), int(px + 150 * ex), int(py + 16 * ex)))).astype(float).reshape(-1, 3)
        verde = amostra[:, 1] > amostra[:, 0] + 8
        amostra = amostra[~verde] if (~verde).sum() > 200 else amostra
        la = lab(amostra)
        alvos.setdefault(sala, []).append(la[la[:, 0] > 12] if (la[:, 0] > 12).sum() > 200 else la)
    folha = []
    for sala, amostras in sorted(alvos.items()):
        t = np.concatenate(amostras)
        mu_t = np.median(t, 0)
        sd_t = 1.4826 * np.median(np.abs(t - mu_t), 0)
        razao = np.clip(sd_t / np.maximum(sd_s, 1e-3), 0.6, 1.4)
        for p in POSES:
            q = pose(p)
            L = lab(q[..., :3])
            dt = ((L[..., None, :] - ct) ** 2).sum(-1).min(-1)
            dc = ((L[..., None, :] - cc) ** 2).sum(-1).min(-1)
            w = 1.0 / (1.0 + np.exp((np.sqrt(dt) - np.sqrt(dc)) / 2.0))     # 1 = terra, 0 = caranguejo
            w = np.where(q[..., 3] < 235, 1.0, w)      # a franja da borda (resto do fundo magenta) e terra
            if p == "toca":
                w = np.ones_like(w)
            novo = (L - mu_s) * razao + mu_t
            L2 = L * (1 - w[..., None]) + novo * w[..., None]
            out = np.concatenate([rgb(L2), q[..., 3:]], -1).astype(np.uint8)
            Image.fromarray(out, "RGBA").save(os.path.join(BICHOS, "chama_mare_%s_%s_placeholder.png" % (p, sala)))
            folha.append((sala, p, out))
        print(sala, "terra L/a/b", np.round(mu_t, 1))
    if a.folha and folha:
        cel = 200
        salas_f = sorted({s for s, _, _ in folha})
        S = Image.new("RGBA", (cel * (len(POSES) + 1), cel // 2 * len(salas_f)), (40, 44, 50, 255))
        for i, s in enumerate(salas_f):
            pasta = os.path.join(RAIZ, "docs", "arte", "cenas", s)
            for j, p in enumerate(POSES):
                im = next(o for ss, pp, o in folha if ss == s and pp == p)
                im = Image.fromarray(im, "RGBA"); im = im.resize((cel - 20, int((cel - 20) * im.height / im.width)))
                S.alpha_composite(im, (cel * (j + 1) + 10, i * cel // 2 + 10))
        S.convert("RGB").save(os.path.join(RAIZ, a.folha), quality=90)


if __name__ == "__main__":
    main()
