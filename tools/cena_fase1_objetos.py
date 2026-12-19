#!/usr/bin/env python3
"""Objetos da sala 3 (Poco das raizes) tirados da PROPRIA pintura, para combinarem com ela:
- as plataformas dormentes (laje de pedra com musgo e raizes, recortada da laje fixa pintada);
- a parede rachada da passagem do Assobio (rocha do pilar pintado + rachadura).
Grava obj_*_placeholder.png em assets/art/cenas/r3/ e acrescenta os "objetos" no cena.json.
Uso: python3 tools/cena_fase1_objetos.py   (rode da raiz do repositorio)
"""
import json, os
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA = os.path.join(RAIZ, "assets", "art", "cenas", "r3")
PINTURA = os.path.join(RAIZ, "docs", "arte", "cenas", "r3", "pintura_inteira.jpg")
LAYOUT = os.path.join(RAIZ, "data", "raizes_layout.json")
SALA_X, SALA_Y = 9600, -1080          # canto da sala no mundo
ILHA = (1650, 680, 2250, 1000)         # laje fixa pintada (recorte de origem)
TOPO_REF = round((60 - 36) * 0.8)                     # linha da superficie de pisar no recorte da laje, a partir do topo do corte
CAP = 70                               # largura de cada ponta da laje


def recortar_laje(pintura):
    c = np.asarray(pintura.crop(ILHA), np.float32)
    bg = np.median(c[:, 481:499], axis=1)           # fundo por linha, a direita da ponta da laje
    d = np.sqrt(((c - bg[:, None, :]) ** 2).sum(2))
    a = np.clip((d - 14) / 16, 0, 1)
    A = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(3))
    A = A.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))     # fecha buracos nas pedras escuras
    A = A.filter(ImageFilter.GaussianBlur(0.8))
    rgba = np.dstack([c.astype(np.uint8), np.asarray(A)])
    return Image.fromarray(rgba, "RGBA").crop((0, 36, 600, 215))


def _com_borda_suave(img, esq, dir_, n=22):
    """Esmaece a borda esquerda e/ou direita do pedaco para a emenda nao aparecer."""
    a = np.asarray(img.split()[3], np.float32)
    w = a.shape[1]
    rampa = np.ones(w, np.float32)
    if esq:
        rampa[:n] = np.linspace(0, 1, n)
    if dir_:
        rampa[-n:] = np.minimum(rampa[-n:], np.linspace(1, 0, n))
    img = img.copy()
    img.putalpha(Image.fromarray((a * rampa[None, :]).astype(np.uint8)))
    return img


def montar_laje(laje, largura, meio_x0, espelho, ligada=False):
    ponta = _com_borda_suave(laje.crop((470 - CAP, 0, 470, laje.size[1])), True, False)
    esq = ponta.transpose(Image.FLIP_LEFT_RIGHT)
    miolo_w = max(largura - 2 * CAP + 44, 8)         # as pontas entram 22 px por baixo do miolo
    miolo = laje.crop((meio_x0, 0, meio_x0 + 140, laje.size[1])).resize((miolo_w, laje.size[1]), Image.LANCZOS)
    miolo = _com_borda_suave(miolo, True, True)
    img = Image.new("RGBA", (largura, laje.size[1]), (0, 0, 0, 0))
    img.alpha_composite(esq.crop((0, 0, CAP, laje.size[1])), (0, 0))
    if ligada:
        # continua a laje fixa: sem ponta do lado dela, a borda funde na pintura
        miolo = laje.crop((meio_x0, 0, meio_x0 + 140, laje.size[1])).resize((largura - CAP + 30, laje.size[1]), Image.LANCZOS)
        miolo = _com_borda_suave(miolo, True, True, 8)
    else:
        img.alpha_composite(ponta, (largura - CAP, 0))
    img.alpha_composite(miolo, (CAP - 22 if not ligada else CAP - 30, 0))
    # laje mais fina: a colisao tem 24 px e a pedra do desenho fica proporcional
    img = img.resize((largura, int(img.size[1] * 0.8)), Image.LANCZOS)
    if espelho and not ligada:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    return img


def parede_rachada(pintura, x_pilar, y0, h):
    """Preenche o vao do pilar com a propria rocha pintada e risca a rachadura."""
    larg = 72
    fonte = pintura.crop((0, 1060, larg, 1240)).convert("RGBA")   # rocha do pilar, sem a borda quebrada
    img = Image.new("RGBA", (larg, h + 40), (0, 0, 0, 0))
    img.alpha_composite(fonte, (0, 0))
    img.alpha_composite(fonte.transpose(Image.FLIP_TOP_BOTTOM), (0, 150))
    # contorno irregular em cima e embaixo, para a pedra encaixar na rocha de cima e na de baixo
    m = Image.new("L", img.size, 255)
    dm = ImageDraw.Draw(m)
    rng = np.random.RandomState(7)
    for x in range(0, larg, 6):
        dm.rectangle([x, 0, x + 6, 6 + int(rng.randint(0, 10))], fill=0)
        dm.rectangle([x, img.size[1] - 6 - int(rng.randint(0, 10)), x + 6, img.size[1]], fill=0)
    m = m.filter(ImageFilter.GaussianBlur(1.0))
    a = np.minimum(np.asarray(img.split()[3]), np.asarray(m))
    img.putalpha(Image.fromarray(a))
    d = ImageDraw.Draw(img)
    # rachadura em zigue-zague, escura, com um fio de luz fria
    pts = []
    n = 9
    for i in range(n + 1):
        pts.append((larg // 2 + (10 if i % 2 else -10) + int(rng.randint(-3, 4)), 8 + i * (img.size[1] - 16) / n))
    d.line(pts, fill=(10, 14, 20, 255), width=5, joint="curve")
    d.line([(x + 2, y) for x, y in pts], fill=(120, 190, 210, 170), width=1)
    return img


def main():
    pintura = Image.open(PINTURA).convert("RGB")
    layout = json.load(open(LAYOUT, encoding="utf-8"))
    cena_json = os.path.join(PASTA, "cena.json")
    cena = json.load(open(cena_json, encoding="utf-8"))
    objetos = cena.setdefault("objetos", {})
    laje = recortar_laje(pintura)
    for i, pd in enumerate(layout["plataformas_dormentes"]):
        w = int(pd.get("w", 96))
        img = montar_laje(laje, w, 190 + (i * 37) % 90, i % 2 == 1, pd.get("ligada", False))
        nome = "obj_dormente_%d_placeholder.png" % i
        img.save(os.path.join(PASTA, nome))
        objetos["dormente_%d" % i] = {"arquivo": nome, "x": pd["x"] - SALA_X, "y": pd["y"] - SALA_Y - TOPO_REF}
    for ps in layout["passagens"]:
        if ps["id"] != "rachada_poco":
            continue
        img = parede_rachada(pintura, 0, 0, ps["h"] + 30)
        nome = "obj_rachada_poco_placeholder.png"
        img.save(os.path.join(PASTA, nome))
        objetos["rachada_poco"] = {"arquivo": nome, "x": ps["x"] - SALA_X, "y": ps["y"] - SALA_Y - 20}
    with open(cena_json, "w", encoding="utf-8") as f:
        json.dump(cena, f, indent=1)
    print("ok:", len(objetos), "objetos em", cena_json)


if __name__ == "__main__":
    main()
