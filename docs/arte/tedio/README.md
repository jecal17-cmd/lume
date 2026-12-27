# Animação de tédio da Lume (pedido do Jean, 24/12/2026)
Parada e sem apertar nada: 10 s -> olha a tela e pia; +2 s -> brava (lanterna vermelha, 3 pios); +3 s -> lanterna pega fogo, pios e pulos.
Ao apertar algo depois do fogo: olhar de "até que enfim", baforada, calma. Apertar antes do fogo só cancela.
- Folhas geradas no Gemini (3x2 quadros, fundo magenta): `f1_olha_e_pia`, `f2_brava`, `f3_fogo`, `f4_retorno`; intermediárias (sem mãos): `f3b_pulos` (fogo 7-12), `f4b_retorno` (retorno 7-12).
- `python3 tools/preparar_tedio.py` recorta e grava `assets/art/lume_tedio_<estagio>_NN_placeholder.png` na escala da `lume_idle.png`.
- Tempos, ordem dos quadros e quantidade por estágio: constantes no topo de `scripts/player/tedio.gd` (`QUADROS`, `SEQ`).
- Teste: `godot --headless res://test/test_tedio.tscn`. Foto: `test/captura.tscn -- --tedio=15`.
- `fogo_04` (a asa virou mão) está fora da sequência; os intermediários de fogo e retorno foram gerados com "sem mãos".
- Tempos (24/12, Jean: "muito rápido"): T_OLHA=20 s parada, +10 s brava, +10 s fogo. Ao voltar: baforada primeiro (trava 3,2 s), depois vale o comando que ele mandou (segurado ou toque; `pegar_comando` e `_repetir_comando`). Teste: `test/test_tedio_comando.tscn`, com tela (xvfb).
- Movimento (24/12, pedido do Jean "mais fluido"): o fogo é um ciclo fechado de pulo (`FOGO_POSES`, ~15 poses/s) e todos os estágios têm movimento por código a cada quadro (`mov_pos`, `mov_esc`, `mov_rot` em `tedio.gd`, lidos em `player.gd`). O fogo não tem limite de tempo nem de repetições: altura, lado e pio variam por pulo; só termina quando o jogador aperta algum comando. Gravar vídeo: `test/video_tedio.tscn` (comando no topo do script).
