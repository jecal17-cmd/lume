"""Pinturas de cenario entram no jogo com compressao com perdas (WebP 0.88): o padrao sem perdas deixava cada uma
4 vezes maior no APK. Rode depois de importar pinturas novas, e importe de novo. So mexe em assets/art/cenas."""
import glob
import os
import re

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
n = 0
for f in glob.glob(os.path.join(RAIZ, "assets/art/cenas/*/*.jpg.import")):
    s = open(f, encoding="utf-8").read()
    t = re.sub(r"compress/lossy_quality=.*", "compress/lossy_quality=0.88", re.sub(r"compress/mode=0", "compress/mode=1", s))
    if t != s:
        open(f, "w", encoding="utf-8", newline="\n").write(t)
        n += 1
print(n, "importacoes ajustadas")
