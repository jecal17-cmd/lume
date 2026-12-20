#!/usr/bin/env python3
"""Teste de alcance: joga a fisica da Lume (pulo, planar, gancho, cipo, portas) sobre o layout
de uma area e diz se cada trecho, item e saida e alcancavel na ordem das habilidades, e onde a
Lume pode ficar presa (um lugar que se alcanca mas de onde nao se volta ao caminho).

Uso: python3 tools/alcance.py [raizes|mangue|grota|...] [--com planar,gancho] [--volta] [--detalhe]
Saida: 0 se tudo o que o jogo pede e alcancavel e nao ha armadilha; 1 se nao.

Os numeros vem de scripts/player/player.gd e scripts/player/gancho.gd (manter iguais).
"""
import json, sys, math, os
from collections import defaultdict, deque
from concurrent.futures import ProcessPoolExecutor

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# player.gd
SPEED = 220.0
GRAVITY = 1800.0
JUMP_VEL = 720.0
GLIDE_FALL = 70.0
CLIMB_SPEED = 150.0
# gancho.gd
G_ALCANCE = 520.0
G_PENDURADA = 46.0
G_IMPULSO = (380.0, -660.0)
# corpo (capsula 32x52): pes em y
MEIA_L = 16.0
ALTURA = 52.0
DT = 1.0 / 60.0
MALHA = 48            # malha do nado (Mergulho)
PASSO = 64.0          # amostra de pontos ao longo de cada superficie


class Mundo:
    def __init__(self, lay, hab=()):
        self.lay = lay
        self.salas = lay["salas"]
        self.solidos = []    # (x0,y0,x1,y1)
        self.vazados = []    # (x0,y,x1)  pisa por cima
        for b in lay["blocos"]:
            r = (b["x"], b["y"], b["x"] + b["w"], b["y"] + b["h"])
            if b.get("vazado"):
                self.vazados.append((r[0], r[1], r[2]))
            else:
                self.solidos.append(r)
        for so in lay.get("solidos", []):
            # poligono: fatias de 8 px (rampa vira degraus baixos; o pe sobe ate 8 px sozinho)
            pts = so["pontos"]
            xs = [p[0] for p in pts]
            for x in range(int(min(xs)), int(max(xs)), 8):
                top = self._topo_poligono(pts, x + 4)
                if top is None:
                    continue
                if so.get("vazado"):
                    self.vazados.append((x, top, x + 8))
                else:
                    self.solidos.append((x, top, x + 8, max(p[1] for p in pts)))
        self.livres = len(self.solidos)      # dai em diante: espinhos e teias, que fecham mas nao servem de apoio
        if "brasa" not in hab:
            for e in lay.get("espinhos", []):
                self.solidos.append((e["x"], e["y"], e["x"] + e["w"], e["y"] + e["h"]))
        for p in lay.get("plataformas_dormentes", []):   # acordam com o Assobio (desde o comeco)
            self.vazados.append((p["x"], p["y"], p["x"] + p["w"]))
        # passagens: abertas (bico ou Assobio, a Lume tem os dois desde o comeco)
        self.aguas = [(a["x"], a["y"], a["x"] + a["w"], a["y"] + a["h"]) for a in lay.get("aguas", [])]
        self._grade = defaultdict(list)
        for i, r in enumerate(self.solidos):
            for cx in range(int(r[0]) // 256, int(r[2]) // 256 + 1):
                for cy in range(int(r[1]) // 256, int(r[3]) // 256 + 1):
                    self._grade[(cx, cy)].append(i)
        self._gv = defaultdict(list)
        for i, v in enumerate(self.vazados):
            for cx in range(int(v[0]) // 256, int(v[2]) // 256 + 1):
                self._gv[(cx, int(v[1]) // 256)].append(i)

    @staticmethod
    def _topo_poligono(pts, x):
        ys = []
        n = len(pts)
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]
            if a[0] == b[0]:
                continue
            if min(a[0], b[0]) <= x <= max(a[0], b[0]):
                t = (x - a[0]) / (b[0] - a[0])
                ys.append(a[1] + t * (b[1] - a[1]))
        return min(ys) if ys else None

    def sala_de(self, x, y):
        for s in self.salas:
            r = s["rect"] if "rect" in s else None
            if r and r[0] <= x < r[0] + r[2] and r[1] <= y < r[1] + r[3]:
                return s
        return None

    def bate(self, x, y):
        """corpo com pes em (x,y) encosta em algum solido?"""
        x0, x1, y0, y1 = x - MEIA_L, x + MEIA_L, y - ALTURA, y - 0.5
        for cx in range(int(x0) // 256, int(x1) // 256 + 1):
            for cy in range(int(y0) // 256, int(y1) // 256 + 1):
                for i in self._grade.get((cx, cy), ()):
                    r = self.solidos[i]
                    if x0 < r[2] and x1 > r[0] and y0 < r[3] and y1 > r[1]:
                        return True
        return False

    def chao_entre(self, x, ya, yb):
        """topo de solido ou vazado cruzado pelos pes de ya para yb (descendo)"""
        melhor = None
        for cx in range(int(x - MEIA_L) // 256, int(x + MEIA_L) // 256 + 1):
            for cy in range(int(ya) // 256 - 1, int(yb) // 256 + 1):
                for i in self._grade.get((cx, cy), ()):
                    r = self.solidos[i]
                    if x - MEIA_L < r[2] and x + MEIA_L > r[0] and ya <= r[1] + 0.01 <= yb + 0.01:
                        if melhor is None or r[1] < melhor:
                            melhor = r[1]
                for i in self._gv.get((cx, cy), ()):
                    v = self.vazados[i]
                    if v[0] <= x + MEIA_L - 4 and x - MEIA_L + 4 <= v[2] and ya <= v[1] <= yb:
                        if melhor is None or v[1] < melhor:
                            melhor = v[1]
        return melhor

    def na_agua(self, x, y):
        for a in self.aguas:
            if a[0] <= x <= a[2] and y > a[1] + 4:
                return True
        return False


def superficies(m):
    """topos onde a Lume fica em pe: (id, x0, x1, y)"""
    sup = []
    for r in m.solidos[:m.livres]:
        sup.append((r[0], r[2], r[1]))
    for v in m.vazados:
        sup.append((v[0], v[2], v[1]))
    # junta fatias vizinhas no mesmo nivel (rampas)
    out = []
    for x0, x1, y in sorted(sup, key=lambda s: (round(s[2]), s[0])):
        if x1 - x0 < 2:
            continue
        out.append([x0, x1, y])
    return out


def simular(m, x, y, vx_subida, vx_descida, planar, vy0=-JUMP_VEL, max_t=12.0, rastro=None):
    """pulo (ou queda, vy0=0) com direcao antes e depois do topo; devolve (x,y) do pouso ou None.
    rastro (lista): recebe os pontos do caminho no ar (para lancar o gancho no meio do pulo)"""
    vy = vy0
    t = 0.0
    while t < max_t:
        if rastro is not None and int(t / DT) % 6 == 0:
            rastro.append((x, y - 26))
        vx = vx_subida if vy < 0 else vx_descida
        nx = x + vx * DT
        if m.bate(nx, y):
            nx = x
        x = nx
        vy += GRAVITY * DT
        if planar and vy > GLIDE_FALL:
            vy = GLIDE_FALL
        ny = y + vy * DT
        if vy > 0:
            c = m.chao_entre(x, y, ny)
            if c is not None and not m.bate(x, c - 0.5):
                return (x, c)
            if m.na_agua(x, ny):
                if rastro is not None:
                    rastro.append((x, ny))     # caiu na agua: com o Mergulho ela nada dali
                return None
        else:
            if m.bate(x, ny):
                vy = 0.0
                ny = y
        y = ny
        if m.sala_de(x, y) is None and m.sala_de(x, y - 200) is None:
            return None   # caiu fora do mapa: volta ao ultimo chao seguro
        t += DT
    return None


def passa_perto(no, rastro):
    """algum ponto do caminho no ar fica ao alcance do gancho?"""
    nx, ny, r2 = no["x"], no["y"], G_ALCANCE * G_ALCANCE
    for px, py in rastro:
        dx = nx - px
        if -G_ALCANCE <= dx <= G_ALCANCE and dx * dx + (ny - py) * (ny - py) <= r2:
            return True
    return False


class Grafo:
    def __init__(self, m, habilidades):
        self.m = m
        self.hab = set(habilidades)
        self.sup = superficies(m)
        self.da_sup = defaultdict(list)   # superficie -> nos dela
        self._cipo_cache = {}             # cipo -> nos a que ele leva (nao depende de quem agarra)
        self.nos = []
        for si, (x0, x1, y) in enumerate(self.sup):
            n = max(1, int((x1 - x0) // PASSO))
            for k in range(n + 1):
                x = x0 + MEIA_L + (x1 - x0 - 2 * MEIA_L) * k / max(1, n) if x1 - x0 > 2 * MEIA_L else (x0 + x1) / 2
                if m.bate(x, y - 10.0):      # rampa: a fatia vizinha mais alta (ate 10 px) o pe sobe sozinho
                    continue
                self.da_sup[si].append(len(self.nos))
                self.nos.append((si, x, y))
        # pendurada nos nos do gancho: um ponto de apoio a mais por no
        self.no_gancho = {}
        if "gancho" in self.hab:
            for no in m.lay.get("nos", []):
                self.no_gancho[len(self.nos)] = no
                self.nos.append((-1, no["x"], no["y"] + G_PENDURADA + 26))
        # agua com o Mergulho: uma malha de pontos por dentro dela; da superficie sai o pulo (nado.gd)
        self.nado = {}                    # (coluna, linha) -> no
        self.nado_de = {}
        if "mergulho" in self.hab:
            for a in m.aguas:
                for cx in range(int(a[0]) // MALHA, int(a[2]) // MALHA + 1):
                    for cy in range(int(a[1]) // MALHA, int(a[3]) // MALHA + 1):
                        x, y = cx * MALHA + MALHA / 2, max(cy * MALHA + MALHA / 2, a[1] + 34)
                        if (cx, cy) in self.nado or not (a[0] <= x <= a[2] and y <= a[3]) or m.bate(x, y + 26):
                            continue
                        self.nado[(cx, cy)] = len(self.nos)
                        self.nado_de[len(self.nos)] = (cx, cy)
                        self.nos.append((-2, x, y + 26))
        self.voos = []   # pontos dos pulos e planeios simulados (itens no ar)
        self._idx = defaultdict(list)
        for i, (si, x, y) in enumerate(self.nos):
            self._idx[(int(x) // 128, int(y) // 128)].append(i)

    def no_perto(self, x, y, raio=80):
        melhor, dm = None, raio
        for cx in range(int(x) // 128 - 1, int(x) // 128 + 2):
            for cy in range(int(y) // 128 - 1, int(y) // 128 + 2):
                for i in self._idx.get((cx, cy), ()):
                    sj, nx, ny = self.nos[i]
                    if sj < 0:
                        continue
                    d = math.hypot(nx - x, (ny - y) * 2)
                    if d < dm:
                        melhor, dm = i, d
        return melhor

    def vizinhos(self, i):
        si, x, y = self.nos[i]
        m = self.m
        out = set()
        planares = [False, True] if "planar" in self.hab else [False]
        if si == -2:
            return self._nadando(i, planares)
        if si == -1:
            # pendurada: lanca para outro no ou solta com o pulo
            for j, no in self.no_gancho.items():
                if j != i and math.hypot(no["x"] - x, no["y"] - (y - G_PENDURADA - 26)) <= G_ALCANCE:
                    out.add(j)
            rastro = []
            # soltar pendurada, ou no fim de um puxao para cima (gancho.gd: sobra EMBALO 0,35 da
            # velocidade do puxao; um puxao inclinado ~20 graus da ~-135 px/s a mais)
            for d in (-1, 1):
              for vy0 in (G_IMPULSO[1], G_IMPULSO[1] - 135.0):
                for pl in planares:
                    for b in (-SPEED, 0.0, SPEED):
                        p = simular(m, x, y, d * G_IMPULSO[0] * 0.6, b, pl, vy0=vy0, rastro=rastro)
                        if p:
                            j = self.no_perto(*p)
                            if j is not None:
                                out.add(j)
            self.voos.extend(rastro)
            out |= self._cai_na_agua(rastro)
            for j, no in self.no_gancho.items():
                if j != i and passa_perto(no, rastro):
                    out.add(j)
            return out
        # anda pela mesma superficie
        x0, x1, _ = self.sup[si]
        for j in self.da_sup[si]:
            if j != i:
                out.add(j)
        rastro = []
        for pl in planares:
            for a in (-SPEED, 0.0, SPEED):
                for b in (-SPEED, 0.0, SPEED):
                    p = simular(m, x, y, a, b, pl, rastro=rastro)
                    if p:
                        j = self.no_perto(*p)
                        if j is not None:
                            out.add(j)
            # sair andando da borda
            for lado, bx in ((-1, x0 - MEIA_L - 1), (1, x1 + MEIA_L + 1)):
                if abs(bx - x) < PASSO * 1.5:
                    p = simular(m, bx, y, lado * SPEED, lado * SPEED, pl, vy0=0.0)
                    if p:
                        j = self.no_perto(*p)
                        if j is not None:
                            out.add(j)
        self.voos.extend(rastro)
        out |= self._cai_na_agua(rastro)
        # do chao raso (dentro da agua) ou da beira dela
        out |= self._cai_na_agua([(x, y), (x0 - MEIA_L - 8, y), (x1 + MEIA_L + 8, y)] if abs(x0 - x) < PASSO * 1.5 or
                                 abs(x1 - x) < PASSO * 1.5 else [(x, y)])
        for j, no in self.no_gancho.items():
            # do chao, ou de qualquer ponto de um pulo ou planeio
            if math.hypot(no["x"] - x, no["y"] - (y - 26)) <= G_ALCANCE or \
                    passa_perto(no, rastro):
                out.add(j)
        for ci, c in enumerate(m.lay.get("cipos", [])):
            topo, base = c["y"] - c["altura"] / 2.0, c["y"] + c["altura"] / 2.0   # y e o centro (vine.gd)
            perto = abs(c["x"] - x) < 60 and topo - 40 <= y <= base + 60
            # agarra o cipo no meio de um pulo
            perto = perto or any(abs(c["x"] - px) < 30 and topo <= py <= base for px, py in rastro)
            if perto:
                out |= self._do_cipo(ci, c, topo, base, planares)
        for pt in m.lay.get("portas", []):
            if pt.get("area"):
                continue
            if abs(pt["x"] - x) < 80 and abs(pt["y"] - y) < 80:
                j = self.no_perto(pt["alvo"][0], pt["alvo"][1] + 26, 140)
                if j is not None:
                    out.add(j)
        return out


    def _cai_na_agua(self, pontos):
        out = set()
        for x, y in pontos if self.nado else ():
            cx, cy = int(x) // MALHA, int(y) // MALHA
            for d in ((0, 0), (0, 1)):
                j = self.nado.get((cx + d[0], cy + d[1]))
                if j is not None and self.m.na_agua(x, y + 30):
                    out.add(j)
        return out

    def _nadando(self, i, planares):
        """nada para as malhas vizinhas, pisa no chao de dentro e, na superficie, pula para fora"""
        _, x, y = self.nos[i]
        m = self.m
        out = set()
        cx, cy = self.nado_de[i]
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            j = self.nado.get((cx + dx, cy + dy))
            if j is not None and not m.bate((x + self.nos[j][1]) / 2, (y + self.nos[j][2]) / 2):
                out.add(j)
        j = self.no_perto(x, y + 20, 60)
        if j is not None:
            out.add(j)
        sup = min((a[1] for a in m.aguas if a[0] <= x <= a[2] and a[1] <= y <= a[3] + 60), default=None)
        if sup is not None and y - 26 - sup < MALHA:       # na tona: SAIDA do nado.gd
            rastro = []
            for vx in (-SPEED, 0.0, SPEED):
                for pl in planares:
                    p = simular(m, x, sup + 8, vx, vx, pl, vy0=-700.0, rastro=rastro)
                    if p:
                        j = self.no_perto(*p)
                        if j is not None:
                            out.add(j)
            out |= self._cai_na_agua(rastro)
            self.voos.extend(rastro)
            for j, no in self.no_gancho.items():
                if passa_perto(no, rastro):
                    out.add(j)
        self.voos.append((x, y - 26))
        return out

    def _do_cipo(self, ci, c, topo, base, planares):
        if ci in self._cipo_cache:
            return self._cipo_cache[ci]
        out = set()
        # no alto do cipo ela sobe sozinha para o chao logo acima (player._subir_na_plataforma)
        for dx in (0, 70, 140, 210, -70, -140, -210):
            for sj, nx, ny in self.nos:
                if sj != -1 and abs(nx - (c["x"] + dx)) < 40 and topo - 120 <= ny <= topo + 40:
                    j = self.no_perto(nx, ny)
                    if j is not None:
                        out.add(j)
        for yy in range(int(topo), int(base) + 1, 60):
            for pl in planares:
                for b in (-SPEED, SPEED):
                    p = simular(self.m, c["x"], yy, b, b, pl)
                    if p:
                        j = self.no_perto(*p)
                        if j is not None:
                            out.add(j)
        self._cipo_cache[ci] = out
        return out


_G = None


def _iniciar(lay, hab):
    global _G
    _G = Grafo(Mundo(lay, hab), hab)


def _expandir(i):
    _G.voos = []
    return i, _G.vizinhos(i), _G.voos


def alcancaveis(g, inicio):
    """busca em largura; cada camada e dividida entre processos (mesmo resultado, menos espera)"""
    vistos = {inicio}
    camada = [inicio]
    viz = {}
    with ProcessPoolExecutor(min(4, os.cpu_count() or 1), initializer=_iniciar,
                             initargs=(g.m.lay, sorted(g.hab))) as ex:
        while camada:
            nova = []
            for i, js, voos in ex.map(_expandir, camada, chunksize=max(1, min(16, len(camada) // 8))):
                viz[i] = js
                g.voos.extend(voos)
                for j in js:
                    if j not in vistos:
                        vistos.add(j)
                        nova.append(j)
            camada = nova
    return vistos, viz


def main():
    area = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else "raizes"
    lay = json.load(open(os.path.join(RAIZ, "data", area + "_layout.json"), encoding="utf-8"))
    hab0 = []
    if "--com" in sys.argv:
        hab0 = sys.argv[sys.argv.index("--com") + 1].split(",")
    m = Mundo(lay)
    sx, sy = lay["spawn"]
    falhas = []
    hab = list(hab0)
    # etapas: sem nada -> pega o planar (pena dourada) -> pega o gancho (Raiz-mestra)
    while True:
        m = Mundo(lay, hab)
        g = Grafo(m, hab)
        ini = g.no_perto(sx, sy + 30, 200)
        vistos, viz = alcancaveis(g, ini)
        ganhou = False
        alvo_planar = lay.get("pena_dourada")
        if alvo_planar and "planar" not in hab and any(math.hypot(g.nos[i][1] - alvo_planar["x"], g.nos[i][2] - alvo_planar["y"]) < 120 for i in vistos):
            hab.append("planar"); ganhou = True
        rm = lay.get("raiz_mestra")
        if rm and "gancho" not in hab and any(math.hypot(g.nos[i][1] - rm["x"], g.nos[i][2] - rm["y"]) < 160 for i in vistos):
            hab.append("gancho"); ganhou = True
        for pm in lay.get("poderes", []):     # Gota-mestra (mergulho), Brasa-mestra (brasa)
            if pm["id"] not in hab and any(math.hypot(g.nos[i][1] - pm["x"], g.nos[i][2] - pm["y"]) < 160 for i in vistos):
                hab.append(pm["id"]); ganhou = True
        if not ganhou:
            break
    print(f"area {area}: habilidades alcancadas {hab or 'nenhuma'}; {len(vistos)} de {len(g.nos)} pontos de apoio")
    def perto(x, y, r=110):
        return any(math.hypot(g.nos[i][1] - x, (g.nos[i][2] - y)) < r for i in vistos)
    def no_voo(x, y, r=50):
        return any(abs(px - x) < r and abs(py - y) < r for px, py in g.voos)
    def depois(x):      # "poder" no layout: so se alcanca voltando com ele
        return x.get("poder") and x["poder"] not in hab
    for it in lay.get("itens", []):
        if depois(it):
            continue
        if not perto(it["x"], it["y"] + 40, 140) and not no_voo(it["x"], it["y"]):
            falhas.append(f"item {it['id']} ({it['x']},{it['y']}) fora de alcance")
    for e in lay.get("ecos", []):
        # o eco responde ao Assobio (raio 280 em whistle_pulse)
        if not perto(e["x"], e["y"], 280):
            falhas.append(f"eco {e['id']} fora de alcance")
    for pt in lay.get("portas", []):
        if depois(pt):
            continue
        if not perto(pt["x"], pt["y"], 160):
            falhas.append(f"porta ({pt['x']},{pt['y']}) fora de alcance")
    for s in lay["salas"]:
        r = s["rect"]
        if depois(s):
            continue
        if not any(r[0] <= g.nos[i][1] < r[0] + r[2] and r[1] <= g.nos[i][2] <= r[1] + r[3] for i in vistos):
            falhas.append(f"sala {s['id']} ({s['nome']}) nao se alcanca")
    # armadilhas: lugar alcancavel de onde nao se volta ao comeco (sem morrer)
    reverso = defaultdict(set)
    for i, js in viz.items():
        for j in js:
            reverso[j].add(i)
    # quem nao volta ao comeco nem segue ate a ultima sala alcancada ficou preso
    ordem = {s["id"]: k for k, s in enumerate(lay["salas"])}
    def ordem_de(i):
        s = m.sala_de(g.nos[i][1], g.nos[i][2] - 10)
        return ordem.get(s["id"], -1) if s else -1
    ultima = max(ordem_de(i) for i in vistos)
    # --volta: a area inteira tem de permitir voltar ao comeco (areas que se revisita com todos os poderes)
    volta = {ini} if "--volta" in sys.argv else {ini} | {i for i in vistos if ordem_de(i) == ultima}
    fila = deque(volta)
    while fila:
        j = fila.popleft()
        for i in reverso[j]:
            if i not in volta:
                volta.add(i); fila.append(i)
    presos = sorted((i for i in set(vistos) - volta if g.nos[i][0] >= 0), key=lambda i: g.nos[i][1])
    grupos = []
    for i in presos:
        _, x, y = g.nos[i]
        if grupos and abs(grupos[-1][1] - x) < 300 and abs(grupos[-1][2] - y) < 200:
            grupos[-1][1] = x
            continue
        grupos.append([x, x, y])
    # um aviso por sala e altura, para nao encher a tela
    juntos = {}
    for x0, x1, y in grupos:
        s = m.sala_de(x0, y - 10)
        k = (s["id"] if s else "?", int(y) // 60)
        a = juntos.setdefault(k, [x0, x1, y])
        a[0], a[1] = min(a[0], x0), max(a[1], x1)
    for x0, x1, y in juntos.values():
        s = m.sala_de(x0, y - 10)
        falhas.append(f"armadilha em {s['id'] if s else '?'} ({s['nome'] if s else ''}): x {int(x0)}-{int(x1)}, y {int(y)}: chega mas nao volta")
    for f in falhas:
        print("FALHA:", f)
    if "--detalhe" in sys.argv:
        print("nao alcancados:", [(int(g.nos[i][1]), int(g.nos[i][2])) for i in range(len(g.nos)) if i not in vistos][:80])
    print("OK" if not falhas else f"{len(falhas)} problema(s)")
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main())
