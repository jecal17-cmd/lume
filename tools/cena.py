#!/usr/bin/env python3
"""Ferramentas da cena pintada (docs/06-cenas-pintadas.md). Requer Pillow e numpy.

  python3 tools/cena.py molde    <sala> [--layout data/raizes_layout.json]
      Gera, em docs/arte/cenas/<sala>/, os moldes que vao para a IA de imagem: um por painel
      (1920x1440 do mundo, 4:3, com 25% de sobra para o painel vizinho), o molde da
      sala inteira, paineis.json e pedido.md com o texto de cada pedido.

  python3 tools/cena.py entrada  <sala> <painel>
      Gera entrada_<painel>.jpg: o molde do painel com a faixa de sobra ja pintada pelos
      vizinhos colada por cima (so a faixa), para a IA continuar sem emenda.

  python3 tools/cena.py montar   <sala> [--escala 1.0] [--layout ...]
      Junta os paineis pintados (docs/arte/cenas/<sala>/pintado_<i>_<j>.png|jpg) numa pintura
      so; cada ponto tem um painel dono (o mais perto do centro) e so a faixa da emenda mistura, corta em pecas de ate 2048 px e grava a cena do
      jogo em assets/art/cenas/<sala>/ (fundo_*.jpg + cena.json). Se houver frente.png (mesmo
      tamanho da pintura inteira, com transparencia), grava tambem as pecas da frente.

  python3 tools/cena.py objeto   <sala> <id> <painel> <com_objeto.png> [--layout ...]
      Recorta um objeto desenhado pela IA dentro da pintura: <com_objeto.png> e o painel <painel>
      (ex.: 1_0) editado pela IA so com o objeto acrescentado. A diferenca para o painel limpo,
      dentro do lugar do objeto no layout, vira obj_<id>.png com transparencia, e cena.json
      ganha a posicao exata.

  python3 tools/cena.py conferir <sala> [--layout ...]
      Desenha a fisica invisivel (blocos, solidos, objetos) por cima da pintura montada:
      docs/arte/cenas/<sala>/conferir.jpg. O chao pintado tem de bater com a linha magenta.
"""
import argparse
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAINEL = (1920, 1440)      # mundo: uma tela (1080) + folga de baixo e mais; 4:3 (proporcao que o Gemini aceita)
SOBRA = 0.25               # parte do painel que repete o vizinho (onde as pinturas se misturam)
FOLGA = 150                # chao a mais que a camera mostra com botoes na tela (level_builder)
PECA = 2048                # maior lado de uma peca da pintura no jogo
MOLDE_LARGURA = 1536       # px do molde de um painel enviado a IA

COR_AR = (120, 128, 140)
COR_SOLIDO = (52, 36, 24)
COR_TOPO = (255, 220, 60)
COR_PLATAFORMA = (255, 140, 30)
COR_OBJETO = (0, 230, 255)
COR_PASSAGEM = (255, 0, 200)
COR_VAO = (200, 210, 220)
COR_FOLGA = (30, 26, 22)
COR_AGUA = (40, 70, 110)   # agua funda (area 2): superficie na borda de cima


def ler_layout(caminho):
    with open(os.path.join(RAIZ, caminho), encoding="utf-8") as f:
        return json.load(f)


def sala_de(layout, sid):
    for s in layout["salas"]:
        if s["id"] == sid:
            return s
    sys.exit("sala %s nao existe no layout" % sid)


def pasta_trabalho(sid):
    p = os.path.join(RAIZ, "docs", "arte", "cenas", sid)
    os.makedirs(p, exist_ok=True)
    return p


def area_da_cena(sala):
    x, y, w, h = sala["rect"]
    return x, y, w, h + FOLGA


def paineis(sala):
    """Grade de paineis (mundo) que cobre a sala e a folga, cada um com SOBRA do vizinho."""
    x0, y0, w, h = area_da_cena(sala)
    pw, ph = PAINEL
    nx = max(1, math.ceil((w - pw) / (pw * (1 - SOBRA))) + 1) if w > pw else 1
    ny = max(1, math.ceil((h - ph) / (ph * (1 - SOBRA))) + 1) if h > ph else 1
    lista = []
    for j in range(ny):
        for i in range(nx):
            px = x0 + (0 if nx == 1 else round(i * (w - pw) / (nx - 1)))
            py = y0 + (0 if ny == 1 else round(j * (h - ph) / (ny - 1)))
            if h < ph:   # sala mais baixa que um painel: o painel desce abaixo da folga
                py = y0
            lista.append({"i": i, "j": j, "rect": [px, py, pw, ph]})
    return lista


def objetos(layout):
    """Coisas que mudam ou somem: ficam fora da pintura limpa e viram objeto da cena."""
    out = []
    for k, pd in enumerate(layout.get("plataformas_dormentes", [])):
        out.append((pd.get("id", "dormente_%d" % k), "plataforma dormente (galho apagado)",
                    [pd["x"], pd["y"], pd.get("w", 96), 24]))
    for ps in layout.get("passagens", []):
        nome = "parede rachada" if ps["modo"] == "assobio" else "trama de raizes que quebra"
        out.append((ps["id"], nome, [ps["x"], ps["y"], ps["w"], ps["h"]]))
    for k, n in enumerate(layout.get("nos", [])):
        out.append((n.get("id", "no_%d" % k), "no de raiz brilhante (bolo de raiz com brilho verde-agua no meio)",
                    [n["x"] - 36, n["y"] - 36, 72, 72]))
    return out


def desenhar_molde(layout, rect, escala):
    """Molde do pedaco 'rect' do mundo, em escala (px da imagem por px do mundo)."""
    x0, y0, w, h = rect
    im = Image.new("RGB", (round(w * escala), round(h * escala)), COR_AR)
    d = ImageDraw.Draw(im)

    def r(x, y, ww, hh):
        return [(x - x0) * escala, (y - y0) * escala, (x + ww - x0) * escala, (y + hh - y0) * escala]

    for s in layout["salas"]:   # abaixo de cada sala: so terra (a folga da camera)
        sx, sy, sw, sh = s["rect"]
        d.rectangle(r(sx, sy + sh, sw, FOLGA), fill=COR_FOLGA)
    for n in layout.get("neblinas", []):
        d.rectangle(r(n["x"], n["y"], n["w"], n["h"]), fill=COR_VAO)
    for a in layout.get("aguas", []):
        d.rectangle(r(a["x"], a["y"], a["w"], a["h"]), fill=COR_AGUA)
    for b in layout.get("blocos", []):
        if b.get("tipo") == "plataforma":
            d.rectangle(r(b["x"], b["y"], b["w"], max(b["h"], 14)), fill=COR_PLATAFORMA)
            continue
        d.rectangle(r(b["x"], b["y"], b["w"], b["h"]), fill=COR_SOLIDO)
        d.line(r(b["x"], b["y"], b["w"], 0)[:2] + r(b["x"], b["y"], b["w"], 0)[2:],
               fill=COR_TOPO, width=max(2, round(6 * escala)))
    for so in layout.get("solidos", []):
        pts = [((p[0] - x0) * escala, (p[1] - y0) * escala) for p in so["pontos"]]
        d.polygon(pts, fill=COR_PLATAFORMA if so.get("vazado") else COR_SOLIDO)
    for oid, _nome, (ox, oy, ow, oh) in objetos(layout):
        cor = COR_PASSAGEM if oh > 40 else COR_OBJETO
        d.rectangle(r(ox, oy, ow, oh), outline=cor, width=max(2, round(5 * escala)))
    return im


def cmd_molde(a):
    layout = ler_layout(a.layout)
    sala = sala_de(layout, a.sala)
    pasta = pasta_trabalho(a.sala)
    lista = paineis(sala)
    x0, y0, w, h = area_da_cena(sala)
    geral = desenhar_molde(layout, [x0, y0, w, h], min(1.0, 2400 / w, 1600 / h))
    geral.save(os.path.join(pasta, "molde_sala.jpg"), quality=90)
    esc = MOLDE_LARGURA / PAINEL[0]
    meus = [o for o in objetos(layout)
            if x0 <= o[2][0] < x0 + w and y0 <= o[2][1] < y0 + h]
    linhas = ["# Pedidos para a IA de imagem: sala %s (%s)" % (a.sala, sala["nome"]), "",
              "Gerado por `tools/cena.py molde`. Leia docs/06-cenas-pintadas.md antes.", "",
              "Anexe sempre o molde do painel e uma imagem de estilo (o fundo atual da sala ou a arte "
              "conceitual aprovada). Peça a imagem em 4:3, a maior resolução possível. As cores do molde "
              "são só posição e nunca aparecem na pintura.", "",
              "Legenda do molde: marrom escuro = chão, rocha ou massa de raízes sólida (a Lume pisa na "
              "borda de cima, a linha amarela); laranja = galho ou ressalto fino onde se pisa; cinza-claro "
              "= vão (neblina e queda); marrom quase preto embaixo = terra abaixo do chão; cinza-azulado "
              "= ar, fundo da floresta; azul escuro = água funda (a superfície é a borda de cima); retângulos ciano ou magenta = lugar de um objeto que entra depois "
              "(deixe ali só o fundo, sem nada sólido).", ""]
    for p in lista:
        nome = "%d_%d" % (p["i"], p["j"])
        m = desenhar_molde(layout, p["rect"], esc)
        m.save(os.path.join(pasta, "molde_%s.jpg" % nome), quality=92)
        viz = []
        if p["i"] > 0:
            viz.append("os 25%% da esquerda repetem a borda direita de pintado_%d_%d (anexe)" % (p["i"] - 1, p["j"]))
        if p["j"] > 0:
            viz.append("os 25%% de cima repetem a borda de baixo de pintado_%d_%d (anexe)" % (p["i"], p["j"] - 1))
        linhas += ["## Painel %s (mundo x %d a %d, y %d a %d)" % (nome, p["rect"][0], p["rect"][0] + p["rect"][2],
                   p["rect"][1], p["rect"][1] + p["rect"][3]),
                   "Anexar: " + ", ".join(["molde_%s.jpg" % nome, "imagem de estilo"] +
                                          (["pintado_%d_%d" % (p["i"] - 1, p["j"])] if p["i"] > 0 else []) +
                                          (["pintado_%d_%d" % (p["i"], p["j"] - 1)] if p["j"] > 0 else [])) + ".",
                   "Pinte este trecho de cenário 2D de plataforma, vista lateral, no estilo e paleta da imagem de "
                   "referência, seguindo o molde à risca nas posições: cada área marrom escura vira chão, rocha ou "
                   "raízes sólidas com a superfície de pisar exatamente na linha amarela; cada barra laranja vira um "
                   "galho ou ressalto na mesma posição e espessura; áreas cinza-claras viram vão com neblina; áreas azul-escuras viram água escura e parada com a "
                   "superfície exatamente na borda de cima. "
                   "Nos retângulos ciano ou magenta, só fundo, sem nada sólido. Pinte as bordas de pisar bem "
                   "legíveis, com contraste contra o fundo. Sem personagens, sem bichos, sem texto, sem as cores e "
                   "linhas do molde." + (" Continuidade: " + "; ".join(viz) + ", sem emenda." if viz else ""), ""]
    if meus:
        linhas += ["## Objetos (depois que os painéis estiverem prontos)",
                   "Para cada um: anexe o painel pintado onde ele fica e peça a edição só daquele retângulo. "
                   "Depois: `python3 tools/cena.py objeto %s <id> <painel> <imagem_editada>`." % a.sala, ""]
        for oid, nome, (ox, oy, ow, oh) in meus:
            for p in lista:
                px, py, pw, ph = p["rect"]
                if px <= ox and ox + ow <= px + pw and py <= oy and oy + oh <= py + ph:
                    fx, fy = (ox - px) / pw * 100, (oy - py) / ph * 100
                    linhas.append("- `%s` (painel %d_%d): %s. Edite pintado_%d_%d acrescentando só %s no retângulo "
                                  "de %.0f%% a %.0f%% da largura e %.0f%% a %.0f%% da altura, integrado à luz e ao estilo "
                                  "da pintura; não mude mais nada da imagem." % (
                                      oid, p["i"], p["j"], nome, p["i"], p["j"], nome, fx, fx + ow / pw * 100,
                                      fy, fy + oh / ph * 100))
                    break
        linhas.append("")
    with open(os.path.join(pasta, "paineis.json"), "w", encoding="utf-8") as f:
        json.dump({"sala": a.sala, "area": [x0, y0, w, h], "paineis": lista}, f, indent=1)
    with open(os.path.join(pasta, "pedido.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(linhas))
    print("moldes em", os.path.relpath(pasta, RAIZ), "-", len(lista), "paineis,", len(meus), "objetos")


def _achar(pasta, base):
    for ext in (".png", ".jpg", ".jpeg", ".webp"):
        p = os.path.join(pasta, base + ext)
        if os.path.exists(p):
            return p
    return None


def _rampa(n):
    return np.linspace(0.0, 1.0, n, dtype=np.float32) if n > 0 else np.zeros(0, np.float32)


def _pesos(p, lista, eixo, n, escala):
    """Peso do painel p ao longo de um eixo (0 = x, 1 = y), em px da cena."""
    w = np.ones(n, np.float32)
    s = round(n * SOBRA)
    ini, tam = p["rect"][eixo], p["rect"][2 + eixo]
    outro = "j" if eixo == 0 else "i"
    meu = "i" if eixo == 0 else "j"
    for q in lista:
        if q is p or q[outro] != p[outro]:
            continue
        if q[meu] == p[meu] - 1:          # vizinho antes: entro aos poucos
            w[:s] = np.minimum(w[:s], _rampa(s))
        elif q[meu] == p[meu] + 1:        # vizinho depois: saio aos poucos a partir da borda dele
            a = round((q["rect"][eixo] - ini) / escala)
            w[a:a + s] = np.minimum(w[a:a + s], _rampa(s)[::-1][:max(0, min(s, n - a))])
            w[a + s:] = 0.0
    return w


def _suave(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3 - 2 * t)


def _folga_pintada(pinta, y0, modo, dx):
    """Preenche pinta[y0:] (a folga de baixo) sem espelhar: "terra" continua a faixa de cima, sem
    inverter, deslocada de dx na horizontal e misturada na emenda; "agua" estende a cor da agua,
    escurecendo, com marolas. Sem objetos de cena (nada de raiz ou ponte de cabeca para baixo)."""
    H, W = pinta.shape[:2]
    n = H - y0
    if n <= 0:
        return
    k = np.arange(n, dtype=np.float32)[:, None, None]
    escuro = 1.0 - 0.35 * k / max(1, n)
    base = pinta[y0 - 6:y0].astype(np.float32).mean(axis=0)            # (W,3): cor da borda
    jan = max(3, W // 16)                                              # borra na horizontal (~240 px)
    cs = np.cumsum(np.pad(base, ((jan, jan), (0, 0)), mode="wrap"), axis=0)
    base = ((cs[2 * jan:] - cs[:-2 * jan]) / (2 * jan))[:W]
    if modo == "agua":
        fundo = np.array([22.0, 38.0, 46.0], np.float32)
        t = _suave(k / max(1, n * 0.9))
        cor = base[None] * (1 - t) + fundo[None, None] * t
        rng = np.random.default_rng(7)
        ruido = rng.normal(0, 1, (n // 6 + 2, W // 40 + 2)).astype(np.float32)
        ruido = np.asarray(Image.fromarray(((ruido * 20 + 128).clip(0, 255)).astype(np.uint8)).resize((W, n), Image.BICUBIC), np.float32)
        ruido = (ruido - 128.0)[..., None] * 0.35
        pinta[y0:] = (cor + ruido).clip(0, 255).astype(np.uint8)
        return
    if modo == "descer":   # a parede/barranco continua para baixo e some no escuro, sem outro piso
        lin = pinta[y0 - 3:y0].astype(np.float32).mean(axis=0)
        if dx == 0:   # lama sem estrutura: usa a cor borrada, sem listras
            lin = base
        t = _suave(k / max(1, n * 0.95))
        sombra = np.array([10.0, 12.0, 14.0], np.float32)
        cor = lin[None] * (1 - 0.8 * t) + sombra[None, None] * (0.8 * t)
        pinta[y0:] = cor.clip(0, 255).astype(np.uint8)
        return
    idx = (np.arange(W) + dx) % (2 * W)                                 # deslocada, indo e voltando
    idx = np.where(idx < W, idx, 2 * W - 1 - idx)                       # (sem corte vertical na volta)
    fonte = pinta[max(0, y0 - n):y0][:, idx].astype(np.float32)         # mesma orientacao, sem inverter
    fonte = fonte[:n]
    if len(fonte) < n:
        fonte = np.concatenate([fonte, fonte[::-1]], axis=0)[:n]
    a = _suave(k / 25.0)                                               # emenda: cor da borda -> textura
    cor = base[None] * (1 - a) + fonte * a
    pinta[y0:] = (cor * escuro).clip(0, 255).astype(np.uint8)


def montar_pintura(sid, escala):
    """Pintura inteira da sala (numpy RGB) em px da cena (mundo / escala)."""
    pasta = pasta_trabalho(sid)
    info = json.load(open(os.path.join(pasta, "paineis.json"), encoding="utf-8"))
    x0, y0, w, h = info["area"]
    W, H = round(w / escala), round(h / escala)
    tela = np.zeros((H, W, 3), np.float32)
    peso = np.zeros((H, W, 1), np.float32)
    for p in info["paineis"]:
        arq = _achar(pasta, "pintado_%d_%d" % (p["i"], p["j"]))
        if arq is None:
            sys.exit("falta o painel pintado_%d_%d em %s" % (p["i"], p["j"], pasta))
        px, py, pw, ph = p["rect"]
        tw, th = round(pw / escala), round(ph / escala)
        img = np.asarray(Image.open(arq).convert("RGB").resize((tw, th), Image.LANCZOS), np.float32)
        # peso: na faixa de mistura (SOBRA do painel, a partir da borda do painel seguinte) um
        # painel some aos poucos e o outro aparece; fora dela cada ponto tem um dono so
        wx = _pesos(p, info["paineis"], 0, tw, escala)
        wy = _pesos(p, info["paineis"], 1, th, escala)
        wgt = np.maximum(wy[:, None] * wx[None, :], 1e-4)[..., None]
        ox, oy = round((px - x0) / escala), round((py - y0) / escala)
        a0, b0 = max(0, -oy), max(0, -ox)
        a1, b1 = min(th, H - oy), min(tw, W - ox)
        tela[oy + a0:oy + a1, ox + b0:ox + b1] += img[a0:a1, b0:b1] * wgt[a0:a1, b0:b1]
        peso[oy + a0:oy + a1, ox + b0:ox + b1] += wgt[a0:a1, b0:b1]
    pinta = (tela / np.maximum(peso, 1e-4)).clip(0, 255).astype(np.uint8)
    # a folga de baixo (150 px do mundo que a camera de toque mostra) nao pode sair preta nem espelhada:
    # "folga" no paineis.json ({"y": mundo, "modo": "terra"|"agua"}) refaz as linhas dali para baixo
    cfg = info.get("folga")
    if cfg:
        _folga_pintada(pinta, round(cfg["y"] / escala), cfg.get("modo", "terra"), cfg.get("dx", 1100))
    else:
        cheias = np.where(pinta.reshape(H, -1).mean(axis=1) > (16 if H > 1500 else 4))[0]
        if len(cheias) and cheias[-1] < H - 1:
            _folga_pintada(pinta, int(cheias[-1]) + 1, "terra", 1100)
    return pinta, info


def cmd_montar(a):
    pinta, info = montar_pintura(a.sala, a.escala)
    pasta = pasta_trabalho(a.sala)
    destino = os.path.join(RAIZ, "assets", "art", "cenas", a.sala)
    os.makedirs(destino, exist_ok=True)
    Image.fromarray(pinta).save(os.path.join(pasta, "pintura_inteira.jpg"), quality=88)
    H, W = pinta.shape[:2]
    cena = {"versao": 1, "origem": [0, 0], "tamanho": info["area"][2:], "escala": a.escala, "fundo": [], "frente": [],
            "objetos": {}}
    antiga = os.path.join(destino, "cena.json")
    if os.path.exists(antiga):
        cena["objetos"] = json.load(open(antiga, encoding="utf-8")).get("objetos", {})
    for j in range(0, H, PECA):
        for i in range(0, W, PECA):
            nome = "fundo_%d_%d_placeholder.jpg" % (i // PECA, j // PECA)
            Image.fromarray(pinta[j:j + PECA, i:i + PECA]).save(os.path.join(destino, nome), quality=90)
            cena["fundo"].append({"arquivo": nome, "x": i, "y": j})
    frente = _achar(pasta, "frente")
    if frente:
        fr = Image.open(frente).convert("RGBA").resize((W, H), Image.LANCZOS)
        for j in range(0, H, PECA):
            for i in range(0, W, PECA):
                peca = fr.crop((i, j, min(i + PECA, W), min(j + PECA, H)))
                if peca.getchannel("A").getbbox() is None:
                    continue
                nome = "frente_%d_%d_placeholder.png" % (i // PECA, j // PECA)
                peca.save(os.path.join(destino, nome))
                cena["frente"].append({"arquivo": nome, "x": i, "y": j})
    with open(antiga, "w", encoding="utf-8") as f:
        json.dump(cena, f, indent=1)
    print("cena gravada em", os.path.relpath(destino, RAIZ), "(%dx%d px, %d pecas)" % (W, H, len(cena["fundo"])))
    print("ligue no layout: \"cena\": \"%s\" na sala %s" % (a.sala, a.sala))


def cmd_objeto(a):
    layout = ler_layout(a.layout)
    pasta = pasta_trabalho(a.sala)
    destino = os.path.join(RAIZ, "assets", "art", "cenas", a.sala)
    cena = json.load(open(os.path.join(destino, "cena.json"), encoding="utf-8"))
    info = json.load(open(os.path.join(pasta, "paineis.json"), encoding="utf-8"))
    alvo = [o for o in objetos(layout) if o[0] == a.id]
    if not alvo:
        sys.exit("objeto %s nao existe no layout" % a.id)
    ox, oy, ow, oh = alvo[0][2]
    i, j = (int(v) for v in a.painel.split("_"))
    p = [q for q in info["paineis"] if q["i"] == i and q["j"] == j][0]
    px, py, pw, ph = p["rect"]
    limpo = Image.open(_achar(pasta, "pintado_%d_%d" % (i, j))).convert("RGB")
    com = Image.open(a.imagem).convert("RGB").resize(limpo.size, Image.LANCZOS)
    k = limpo.size[0] / pw    # px do painel por px do mundo
    margem = 40               # o objeto pode passar um pouco do retangulo (folhas, sombra)
    caixa = (max(0, round((ox - px - margem) * k)), max(0, round((oy - py - margem) * k)),
             min(limpo.size[0], round((ox + ow - px + margem) * k)), min(limpo.size[1], round((oy + oh - py + margem) * k)))
    A = np.asarray(limpo.crop(caixa), np.float32)
    B = np.asarray(com.crop(caixa), np.float32)
    dif = np.sqrt(((A - B) ** 2).sum(-1))
    mascara = Image.fromarray((np.clip((dif - 18) * 6, 0, 255)).astype(np.uint8))
    mascara = mascara.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(1.2))
    recorte = com.crop(caixa).convert("RGBA")
    recorte.putalpha(mascara)
    bb = mascara.point(lambda v: 255 if v > 24 else 0).getbbox()
    if bb is None:
        sys.exit("nenhuma diferenca entre o painel limpo e o com objeto nessa area")
    recorte = recorte.crop(bb)
    # para o jogo: na escala da cena
    fator = 1.0 / (k * cena["escala"])
    tam = (max(1, round(recorte.size[0] * fator)), max(1, round(recorte.size[1] * fator)))
    recorte = recorte.resize(tam, Image.LANCZOS)
    nome = "obj_%s_placeholder.png" % a.id
    recorte.save(os.path.join(destino, nome))
    x0, y0 = info["area"][:2]
    mx = px + (caixa[0] + bb[0]) / k
    my = py + (caixa[1] + bb[1]) / k
    cena.setdefault("objetos", {})[a.id] = {"arquivo": nome, "x": round((mx - x0) / cena["escala"]),
                                           "y": round((my - y0) / cena["escala"])}
    with open(os.path.join(destino, "cena.json"), "w", encoding="utf-8") as f:
        json.dump(cena, f, indent=1)
    print("objeto %s: %s, %dx%d px, mundo (%.0f, %.0f)" % (a.id, nome, tam[0], tam[1], mx, my))


def cmd_conferir(a):
    layout = ler_layout(a.layout)
    pasta = pasta_trabalho(a.sala)
    base = os.path.join(pasta, "pintura_inteira.jpg")
    if not os.path.exists(base):
        sys.exit("monte a cena antes (tools/cena.py montar)")
    im = Image.open(base).convert("RGB")
    info = json.load(open(os.path.join(pasta, "paineis.json"), encoding="utf-8"))
    x0, y0, w, h = info["area"]
    k = im.size[0] / w
    d = ImageDraw.Draw(im)

    def r(x, y, ww, hh):
        return [(x - x0) * k, (y - y0) * k, (x + ww - x0) * k, (y + hh - y0) * k]

    for b in layout.get("blocos", []):
        cor = (0, 255, 255) if b.get("tipo") == "plataforma" else (255, 0, 200)
        d.rectangle(r(b["x"], b["y"], b["w"], b["h"]), outline=cor, width=3)
    for so in layout.get("solidos", []):
        d.polygon([((p[0] - x0) * k, (p[1] - y0) * k) for p in so["pontos"]], outline=(255, 255, 0), width=3)
    for _oid, _n, (ox, oy, ow, oh) in objetos(layout):
        d.rectangle(r(ox, oy, ow, oh), outline=(0, 255, 0), width=2)
    sx, sy, sw, sh = sala_de(layout, a.sala)["rect"]
    d.rectangle(r(sx, sy, sw, sh), outline=(255, 255, 255), width=2)
    saida = os.path.join(pasta, "conferir.jpg")
    im.save(saida, quality=88)
    print("conferencia em", os.path.relpath(saida, RAIZ))


def cmd_entrada(a):
    """Molde do painel com a pintura dos vizinhos ja pintados colada na sobra: a IA so continua."""
    pasta = pasta_trabalho(a.sala)
    info = json.load(open(os.path.join(pasta, "paineis.json"), encoding="utf-8"))
    alvo = next((p for p in info["paineis"] if "%d_%d" % (p["i"], p["j"]) == a.painel), None)
    if alvo is None:
        sys.exit("painel %s nao existe em %s" % (a.painel, a.sala))
    molde = Image.open(os.path.join(pasta, "molde_%s.jpg" % a.painel)).convert("RGB")
    esc = molde.size[0] / PAINEL[0]
    tx, ty, tw, th = alvo["rect"]
    colados = []
    for p in info["paineis"]:
        if p is alvo:
            continue
        arq = _achar(pasta, "pintado_%d_%d" % (p["i"], p["j"]))
        if arq is None:
            continue
        px, py, pw, ph = p["rect"]
        # so a faixa de mistura que montar usa (SOBRA a partir da borda do painel que vem depois)
        sx, sy = round(tw * SOBRA), round(th * SOBRA)
        bx = (tx, tx + sx) if px < tx else ((px, px + sx) if px > tx else (tx, tx + tw))
        by = (ty, ty + sy) if py < ty else ((py, py + sy) if py > ty else (ty, ty + th))
        ix0, iy0 = max(tx, px, bx[0]), max(ty, py, by[0])
        ix1, iy1 = min(tx + tw, px + pw, bx[1]), min(ty + th, py + ph, by[1])
        if ix1 <= ix0 or iy1 <= iy0:
            continue
        viz = Image.open(arq).convert("RGB").resize((round(pw * esc), round(ph * esc)), Image.LANCZOS)
        caixa = [round((ix0 - px) * esc), round((iy0 - py) * esc), round((ix1 - px) * esc), round((iy1 - py) * esc)]
        molde.paste(viz.crop(caixa), (round((ix0 - tx) * esc), round((iy0 - ty) * esc)))
        colados.append("%d_%d" % (p["i"], p["j"]))
    saida = os.path.join(pasta, "entrada_%s.jpg" % a.painel)
    molde.save(saida, quality=92)
    print("entrada em", os.path.relpath(saida, RAIZ), "- vizinhos colados:", ", ".join(colados) or "nenhum")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    for nome in ("molde", "montar", "objeto", "conferir", "entrada"):
        s = sub.add_parser(nome)
        s.add_argument("sala")
        s.add_argument("--layout", default="data/raizes_layout.json")
        if nome == "montar":
            s.add_argument("--escala", type=float, default=1.0, help="px do mundo por px da pintura")
        if nome == "entrada":
            s.add_argument("painel")
        if nome == "objeto":
            s.add_argument("id")
            s.add_argument("painel")
            s.add_argument("imagem")
    a = ap.parse_args()
    {"molde": cmd_molde, "montar": cmd_montar, "objeto": cmd_objeto, "conferir": cmd_conferir,
     "entrada": cmd_entrada}[a.cmd](a)


if __name__ == "__main__":
    main()
