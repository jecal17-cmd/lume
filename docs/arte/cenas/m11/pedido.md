# Pedido para a IA de imagem: sala m11 (Atalho das escoras), repintura como galho alto

Por que repintar (Jean, 25/12): a M11 continua o galho alto da Árvore queimada (M9), mas foi pintada ao nível da
água: passarela trançada com raízes em arco dentro d'água e reflexo. Logo abaixo dela fica a Margem do socó (M10),
que é lama, com o horizonte d'água só em y ≈ 2890 do mundo. O certo é um galho no ALTO, sem água.

Caminho e física não mudam: o topo do galho é a linha amarela do molde (polilinha do sólido do layout).
Gerado por `tools/cena.py molde m11` + `tools/molde_m11_galho.py`. Leia docs/06-cenas-pintadas.md.

Legenda: marrom escuro = galho (a Lume pisa na linha amarela), cinza-azulado = ar, magenta = boca do tronco oco
(porta que entra depois: pinte só uma abertura escura natural, sem objeto). O fundo do molde inteiro abaixo do galho
é AR: não há água, nem chão, nem terra em lugar nenhum (nem na faixa de baixo do painel).

Anexar sempre: molde do painel + imagem de estilo (recorte de docs/arte/cenas/m9/pintura_inteira.jpg com o galho
queimado e o céu, e/ou a M10 para o céu nublado) + o painel anterior (da emenda).

## Texto do pedido (todos os painéis, 4:3)
Pinte este trecho de cenário 2D de plataforma, vista lateral, no estilo e paleta da imagem de referência. É um GALHO
ALTO e comprido de mangue sobre o vazio, visto de longe e de cima da copa: siga o molde à risca. A área marrom escura
é o galho, grosso e retorcido, de casca marrom com musgo e pequenas samambaias em cima; a borda de cima, onde se pisa,
fica exatamente na linha amarela e deve ter contraste contra o fundo. No começo (esquerda) o galho é a casca
queimada, escura, vinda da árvore queimada; vai ficando vivo e verde-musgo para a direita. No fim (direita) o galho
nasce de um tronco enorme e velho que desce até o fim da imagem, com uma abertura escura natural onde está o
magenta (sem porta, sem objeto). Tudo o que é cinza-azulado é céu nublado e neblina, claro e uniforme, igual ao céu
da Margem do socó: embaixo do galho só neblina e, bem ao longe e pequena, a copa de algumas árvores no
nevoeiro. PROIBIDO: água, lago, reflexo, lama, chão, raízes em arco ou escoras apoiando o galho, árvores em cima do
galho (só musgo, samambaia e um galho seco fino), troncos que subam do vazio. Sem personagens, bichos, texto,
cores ou linhas do molde.

Um galho seco e fino sai do galho em x ≈ 63260 do mundo (painel 2, perto de 55% da largura), apontando para cima:
é onde o morcego dorme. Pinte-o, sem folhas.

## Painéis
- 0_0: x 59520 a 61440. Anexar molde_0_0 + estilo (M9 e céu da M10).
- 1_0: x 60960 a 62880. + pintado_0_0. Os 25% da esquerda repetem a borda direita de pintado_0_0.
- 2_0: x 62400 a 64320. + pintado_1_0 (mesma regra). Inclui o galho seco do morcego.
- 3_0: x 63840 a 65760. + pintado_2_0.
- 4_0: x 65280 a 67200. + pintado_3_0. Inclui o tronco oco.

Altura pintada de cada painel: y 1080 a 2520 do mundo (a sala acaba em 2160; os 150 px abaixo aparecem só na
câmera de toque e devem ser céu/neblina, que continua no céu da M10).

## Depois de pintar
`python3 tools/cena.py montar m11 --layout data/mangue_layout.json`, `godot --headless --import`, rodar a lista da
regra 10 e capturar com `--toque` e `--debug-collisions`. A Lume deve andar na linha pintada (0 a 6 px dentro).
