# esconder_lacos.py com.png limpo.png X0 Y0 pasta_obj id:x:y:topo ... : tira os lacos escondidos da pintura
# (cordao abaixo do no do galho + laco) e grava cada um como objeto RGBA (obj_<id>_placeholder.png)
import sys, json, numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
com = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float); X0, Y0 = int(sys.argv[3]), int(sys.argv[4])
pasta = sys.argv[5]; limpo = com.copy(); objs = {}
for s in sys.argv[6:]:
    nid, x, y, topo = s.split(':'); x, y, topo = int(x) - X0, int(y) - Y0, int(topo) - Y0
    x0, x1, y0, y1 = x - 48, x + 49, topo, y + 46
    a = com[y0:y1, x0:x1]; r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = ((r > b + 4) & (r + g + b < 470)) | (r + g + b < 400)
    m = ndimage.binary_dilation(m, iterations=3)
    m2 = ndimage.binary_dilation(m, iterations=3)          # pinta um pouco alem (tira o halo claro da borda)
    out = limpo[y0:y1, x0:x1]
    larga = com[y0:y1, x - 110:x + 111]
    ceu = (larga[..., 2] > larga[..., 0] + 30) & (larga[..., 2] > larga[..., 1])
    ult = None
    for yy in range(m2.shape[0]):
        cand = larga[yy][ceu[yy]]
        cor = np.median(cand, axis=0) if len(cand) > 10 else ult
        ult = cor
        if cor is None or not m2[yy].any(): continue
        out[yy, m2[yy]] = cor
    alfa = Image.fromarray((m * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.0))
    rgba = Image.fromarray(a.clip(0, 255).astype('uint8')).convert('RGBA'); rgba.putalpha(alfa)
    nome = f'obj_{nid}_placeholder.png'; rgba.save(f'{pasta}/{nome}')
    objs[nid] = {'arquivo': nome, 'x': x0, 'y': y0}
    print(nid, 'objeto', rgba.size, 'em', x0 + X0, y0 + Y0)
Image.fromarray(limpo.clip(0, 255).astype('uint8')).save(sys.argv[2])
json.dump(objs, open(pasta + '/objetos.json', 'w'), indent=1)
