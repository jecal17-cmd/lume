"""Recorta uma folha de poses (fundo magenta) em quadros PNG com alpha.
uso: recortar_bichos.py folha.jpg LARGURA_UTIL COLS ROWS bicho pose1,pose2,... [ALTURA_REF (ou ESCALA <=5)] [saida]
 - COLS 0: acha as figuras sozinho (manchas separadas por magenta), em linhas de cima para baixo e da esquerda
   para a direita; ROWS diz quantas linhas a folha tem.
 - poses '-' sao puladas; todas as poses usam a MESMA escala: a maior altura da folha vira ALTURA_REF px.
 - cada pose e a maior mancha da celula (tira penas/ruido soltos); pes na base do recorte."""
import sys, numpy as np
from PIL import Image
from scipy import ndimage as ndi
f, w, cols, rows, bicho, poses = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5], sys.argv[6].split(",")
alt = float(sys.argv[7]) if len(sys.argv) > 7 else 200
saida = sys.argv[8] if len(sys.argv) > 8 else "assets/art/bichos"
im = Image.open(f).convert("RGB").crop((0, 0, w, Image.open(f).height))
a = np.asarray(im).astype(np.float32)
R, G, B = a[..., 0], a[..., 1], a[..., 2]
m = np.clip((np.minimum(R, B) - G) / 255.0, 0, 1)          # quanto e magenta
al = 1.0 - np.clip((m - 0.12) / 0.45, 0, 1)                 # alpha suave nas bordas
fg = a.copy()
bg = np.array([255, 0, 255], np.float32)
k = np.clip(1 - al, 0, 1)[..., None]
sp = np.clip(m, 0, 1)[..., None] * 0.0
# despill: nas bordas copia a cor do miolo mais proximo (sem halo magenta)
miolo = ndi.binary_erosion(al > 0.9, iterations=1)
idx = ndi.distance_transform_edt(~miolo, return_distances=False, return_indices=True)
fg = fg[idx[0], idx[1]] * (~miolo)[..., None] + fg * miolo[..., None]
fg = np.where((al > 0.97)[..., None] & ~miolo[..., None], fg, fg)
# bordas finas (patas) misturadas com magenta ficam rosadas: puxa o azul para o verde onde ha dominante magenta
cast = (fg[..., 2] > fg[..., 1] + 30) & (fg[..., 0] > fg[..., 1] + 30)
fg[..., 2] = np.where(cast, fg[..., 1] + (fg[..., 2] - fg[..., 1]) * 0.25, fg[..., 2])
rgba = np.dstack([fg, al * 255]).astype(np.uint8)
H = im.height
celulas = None
if cols == 0:
    mask0 = rgba[..., 3] > 60
    for it in (14, 8, 5, 3, 1):     # figuras juntas: aperta a uniao ate achar uma por pose
        lab0, n0 = ndi.label(ndi.binary_dilation(mask0, iterations=it))
        tam0 = ndi.sum(mask0, lab0, range(1, n0 + 1))
        obj = [k + 1 for k in range(n0) if tam0[k] > tam0.max() * 0.06]   # sem fiapos soltos
        if len(obj) >= len(poses): break
    sl = {k: ndi.find_objects((lab0 == k).astype(int))[0] for k in obj}
    obj.sort(key=lambda k: (int((sl[k][0].start + sl[k][0].stop) / 2 / (H / rows)), sl[k][1].start))
    celulas = [(sl[k], lab0 == k) for k in obj]
    cols = 1
cw, ch = w // cols, H // rows
caixas = []
for i, p in enumerate(poses):
    if celulas is not None:
        if p == "-" or i >= len(celulas): caixas.append(None); continue
        (sy, sx), so = celulas[i]
        cel = rgba[sy, sx].copy(); cel[..., 3] = np.where(so[sy, sx], cel[..., 3], 0)
        ys, xs = np.where(cel[..., 3] > 20)
        caixas.append((cel, xs.min(), ys.min(), xs.max()+1, ys.max()+1, p)); continue
    if p == "-": caixas.append(None); continue
    r, c = divmod(i, cols)
    cel = rgba[r*ch:(r+1)*ch, c*cw:(c+1)*cw]
    mask = cel[..., 3] > 60
    lab, n = ndi.label(ndi.binary_dilation(mask, iterations=6))
    if n == 0: caixas.append(None); continue
    tam = ndi.sum(mask, lab, range(1, n+1)); maior = 1 + int(np.argmax(tam))
    keep = (lab == maior) & mask
    keep = ndi.binary_dilation(keep, iterations=2)
    cel = cel.copy(); cel[..., 3] = np.where(keep, cel[..., 3], 0)
    ys, xs = np.where(cel[..., 3] > 20)
    caixas.append((cel, xs.min(), ys.min(), xs.max()+1, ys.max()+1, p))
hmax = max(b[4]-b[2] for b in caixas if b)
esc = alt if alt <= 5 else alt / hmax
print("esc", round(esc, 4))
for b in caixas:
    if not b: continue
    cel, x0, y0, x1, y1, p = b
    o = Image.fromarray(cel[y0:y1, x0:x1], "RGBA")
    o = o.resize((max(1, round(o.width*esc)), max(1, round(o.height*esc))), Image.LANCZOS)
    o.save(f"{saida}/{bicho}_{p}_placeholder.png")
    print(p, o.size)
