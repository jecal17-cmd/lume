#!/usr/bin/env python3
"""Fatia as folhas da animação de tédio (docs/arte/tedio/f?_*.png, 3x2 quadros, fundo magenta) e grava os quadros
recortados em assets/art/lume_tedio_<estagio>_NN_placeholder.png, na escala e na ancora da lume_idle.png
(pes na mesma linha e no mesmo centro, para a troca de quadro nao pular).

uso: python3 tools/preparar_tedio.py            (folha -> estagio: f1 olha, f2 brava, f3 fogo, f4 retorno)
Folhas com mais quadros (intermediarios): coloque em docs/arte/tedio/ e ajuste FOLHAS (colunas, linhas, ordem)."""
import glob, os, sys
import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# estagio: (arquivo da folha, colunas, linhas, alinhar pelos pes)
# modo: True = pes no chao; False = posicao da celula; "pulo" = centro em x e chao medido no 1o quadro da folha
# um estagio pode ter varias folhas (os quadros seguem a ordem: folha 1, folha 2...)
FOLHAS = {
    "olha": [("f1_olha_e_pia.png", 3, 2, True)],
    "brava": [("f2_brava.png", 3, 2, True), ("f2b_brava.png", 3, 2, True)],
    "fogo": [("f3_fogo.png", 3, 2, False), ("f3b_pulos.png", 3, 2, "pulo")],
    "retorno": [("f4_retorno.png", 3, 2, True), ("f4b_retorno.png", 3, 2, True)],
}
ESCALA = 0.2727      # corpo de 359 px (folha) -> 98 px, a altura da lume_idle.png
PES_IDLE = 39        # pe da lume_idle.png abaixo do centro do quadro (119 - 80)
MARGEM = 40


def recortar(caminho, cols, rows, pes):
    ajuste_pulo = []
    im = np.asarray(Image.open(caminho).convert("RGB").crop((0, 0, 1344, 754))).astype(np.float32)
    R, G, B = im[..., 0], im[..., 1], im[..., 2]
    mag = np.minimum(R, B) - G
    a = 1.0 - np.clip((mag - 60.0) / 110.0, 0, 1)
    bg = np.array([255.0, 0.0, 255.0])
    cor = np.clip((im - (1 - a)[..., None] * bg) / np.maximum(a, 1e-3)[..., None], 0, 255)
    borda = a < 0.999
    cor[..., 0] = np.where(borda, np.minimum(cor[..., 0], cor[..., 1] + 14), cor[..., 0])
    cor[..., 2] = np.where(borda, np.minimum(cor[..., 2], cor[..., 1] + 30), cor[..., 2])
    # pernas e penas escuras ficam com um fio roxo do fundo: tira o magenta que sobra nos pixels escuros
    res = np.clip(np.minimum(cor[..., 0], cor[..., 2]) - cor[..., 1], 0, None)
    escuro = cor.max(axis=-1) < 150
    for c in (0, 2):
        cor[..., c] = np.where(escuro, cor[..., c] - 0.85 * res, cor[..., c])
    out = np.dstack([cor, a * 255]).astype(np.uint8)
    H, W = a.shape
    cw, ch = W // cols, H // rows
    quadros = []
    if pes == "pulo":          # chao: o 1o quadro (agachada) tem os pes no chao da celula
        sub0 = out[:ch, :cw]
        ys0 = np.where(sub0[..., 3] > 128)[0]
        ajuste_pulo.append((ch - 8) - int(ys0.max()))
    for j in range(rows):
        for i in range(cols):
            sub = out[j * ch:(j + 1) * ch, i * cw:(i + 1) * cw].copy()
            sub[..., 3] = np.where(sub[..., 3] < 24, 0, sub[..., 3])
            ys, xs = np.where(sub[..., 3] > 128)
            can = Image.new("RGBA", (cw + 2 * MARGEM, ch + 2 * MARGEM), (0, 0, 0, 0))
            dy = dx = 0
            if pes == "pulo":
                dx = cw // 2 - (xs.min() + xs.max()) // 2
                dy = ajuste_pulo[0] if ajuste_pulo else 0
            elif pes:
                dy = (ch - 8) - ys.max()
                dx = cw // 2 - (xs.min() + xs.max()) // 2
            can.alpha_composite(Image.fromarray(sub), (MARGEM + max(dx, -MARGEM), MARGEM + max(dy, -MARGEM)))
            quadros.append(can)
    return quadros, ch


def main():
    todos = {}
    for k, folhas in FOLHAS.items():
        todos[k] = []
        for f, c, r, p in folhas:
            todos[k] += recortar(os.path.join(RAIZ, "docs/arte/tedio", f), c, r, p)[0]
    pe = MARGEM + (378 - 8)                       # linha dos pes na tela da folha
    # canvas final: pes a PES_IDLE do centro
    centro = pe - PES_IDLE / ESCALA
    meia = max(centro, todos["olha"][0].size[1] - centro)
    alt = int(round(2 * meia * ESCALA)) // 2 * 2
    larg = int(round(todos["olha"][0].size[0] * ESCALA)) // 2 * 2
    for old in glob.glob(os.path.join(RAIZ, "assets/art/lume_tedio_*_placeholder.png")):
        os.remove(old)
    for est, qs in todos.items():
        for n, q in enumerate(qs, 1):
            gr = q.resize((round(q.width * ESCALA), round(q.height * ESCALA)), Image.LANCZOS)
            can = Image.new("RGBA", (larg, alt), (0, 0, 0, 0))
            cy = (centro) * ESCALA
            can.alpha_composite(gr, ((larg - gr.width) // 2, int(round(alt / 2 - cy))))
            can.save(os.path.join(RAIZ, f"assets/art/lume_tedio_{est}_{n:02d}_placeholder.png"))
    print("quadros", sum(len(v) for v in todos.values()), "canvas", larg, alt)


main()
