#!/usr/bin/env python3
"""Junta as duas metades (topo e base) de uma imagem do Gemini capturadas em tamanho 1:1.
uso: costurar.py saida.jpg topo.png base.png [altura_total=864]
As capturas tem a largura da imagem; a base comeca onde o topo acaba."""
import sys
from PIL import Image

saida, topo, base = sys.argv[1], Image.open(sys.argv[2]).convert("RGB"), Image.open(sys.argv[3]).convert("RGB")
alt = int(sys.argv[4]) if len(sys.argv) > 4 else 864
assert topo.width == base.width, "larguras diferentes: %s %s" % (topo.size, base.size)
im = Image.new("RGB", (topo.width, alt))
im.paste(topo, (0, 0))
im.paste(base, (0, alt - base.height))
im.save(saida, quality=95)
print(saida, im.size)
