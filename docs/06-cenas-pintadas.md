# 06 - Cenas pintadas (como a arte das salas é feita a partir da fase 2)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Decisão do Jean (2026-12-16): as plataformas e tudo o que é preciso para jogar ficam **na imagem de fundo**;
o Godot só põe a **física invisível** que corresponde à pintura. Itens de cenário que entram depois (inclusive os
que se mexem ou somem) também são **desenhados pela IA de imagem com a sala como referência e na posição certa**,
para parecerem parte do cenário, não figuras coladas por cima. Toda a fase 1 será refeita nesse modelo.

Leia antes de mexer em salas, layout ou arte de cenário.

## Como o jogo monta uma sala pintada
- No layout, a sala ganha `"cena": "<pasta>"` (pasta em `assets/art/cenas/`). Sem `cena.json` na pasta, a sala
  segue no modelo antigo (blocos desenhados com textura). Dá para migrar sala por sala.
- `cena.json` (gerado por `tools/cena.py montar`):
  - `origem` [dx, dy]: onde a pintura começa, a partir do canto da sala (em geral [0, 0]);
  - `tamanho` [w, h] em px do mundo: a sala mais a folga de baixo (150 px de terra que a câmera mostra com
    botões de toque);
  - `escala`: px do mundo por px da pintura (1,0 = um para um);
  - `fundo` e `frente`: peças de até 2048 px (`x`, `y` em px da pintura). A frente (PNG com transparência, folhas e
    raízes na frente da Lume) é opcional;
  - `objetos`: `{id: {arquivo, x, y}}`, recortes de objetos que mudam (veja abaixo).
- Na sala pintada, os `blocos` e os `solidos` viram **só colisão** (grupo `fisica_da_cena`); neblinas e enfeites do
  layout não são desenhados (a pintura já mostra).
- `solidos`: formas livres de colisão, em pontos do mundo, para o chão, rampa, pedra ou galho seguirem o contorno
  pintado: `{"pontos": [[x, y], ...], "vazado": false}`. `vazado: true` = sobe por baixo, pisa por cima.
- A pintura só é carregada quando a sala (ou a vizinha) está na câmera (`carregar_cenas_perto`), para caber na
  memória do celular. Peças de no máximo 2048 px.
- Para conferir a física no jogo: rodar com `-- --fisico` desenha os contornos (magenta sólido, ciano vazado).

## Objetos que mudam ou somem
Plataforma dormente, parede rachada, trama de raízes, porta: a **pintura limpa** mostra a sala sem o objeto (o que
fica atrás dele). A IA então **edita aquele painel acrescentando só o objeto** no retângulo do layout; a ferramenta
recorta a diferença entre as duas imagens e grava `obj_<id>.png` com transparência e a posição exata. O jogo entrega
o recorte ao objeto (`usar_arte_da_cena(tex, pos, escala)`); hoje: `sleeping_platform.gd` e `passagem.gd`.
Objeto novo que precise de arte da cena implementa esse método. Ids: `passagens[].id`; plataformas dormentes usam
`id` do layout ou `dormente_<n>` (ordem no layout).

## Passo a passo de uma sala
1. Layout primeiro: blocos, plataformas e objetos no lugar (o mapa manda; a pintura segue o mapa).
2. `python3 tools/cena.py molde <sala>`: gera em `docs/arte/cenas/<sala>/` um molde por painel (1920x1440 do
   mundo, 4:3, 25% repetidos do vizinho), o molde da sala inteira, `paineis.json` e `pedido.md` com o texto
   de cada pedido. Cores do molde: marrom escuro = sólido (pisa-se na linha amarela), laranja = galho/ressalto,
   cinza-claro = vão, marrom quase preto = terra abaixo do chão, ciano/magenta = lugar de objeto (fica vazio).
3. `python3 tools/cena.py entrada <sala> <painel>`: cola no molde só a faixa de sobra já pintada pelos vizinhos
   (`entrada_<painel>.jpg`, fora do git). Gerar o painel na IA (Gemini, proporção 4:3, maior resolução) anexando
   a entrada, a imagem de estilo do piloto e o fundo antigo da sala; ordem: esquerda para a direita, de cima para
   baixo. Onde houver vão ou galho, diga no pedido a posição em % da largura (o Gemini tende a fechar vãos).
   Salvar como `pintado_<i>_<j>.png|jpg` na mesma pasta.
4. `python3 tools/cena.py montar <sala>`: junta os painéis (cada ponto tem um painel dono; só a faixa da emenda
   mistura), grava `pintura_inteira.jpg` e a cena
   do jogo em `assets/art/cenas/<sala>/`.
5. Objetos: para cada um listado em `pedido.md`, editar o painel na IA e rodar
   `python3 tools/cena.py objeto <sala> <id> <painel> <imagem_editada>`.
6. `python3 tools/cena.py conferir <sala>`: desenha a física sobre a pintura (`conferir.jpg`). Onde o chão pintado
   não bate, ajuste o layout (blocos ou `solidos`) ao desenho, nunca o contrário depois de pintado.
7. Ligar `"cena"` na sala, rodar o jogo e os testes (`test_runner`, `test_cenas`, `test_contato`).

## Regras
- A borda de pisar tem de ser legível: contraste claro contra o fundo, sem folhagem cobrindo a linha.
- Sem personagens, bichos ou texto na pintura; eles são cenas do jogo.
- As peças gravadas por `tools/cena.py` levam `_placeholder` no nome (regra 4 do CLAUDE.md); trocar a pintura
  não mexe em código.
- Resolução: peça a maior que a IA der (2K ou mais por painel). Painel de 1K (1248 px para 1920 do mundo)
  fica mole na tela do celular.
- Salas grandes (fase 2) cabem no modelo sem mudança: mais painéis por sala.

## Piloto (2026-12-16)
Sala 8 (Câmara da Fenda) pintada pelo Nano Banana 3 com o molde e o fundo antigo como estilo, num painel só:
`assets/art/cenas/r8/` (1K; trocada depois pela repintura do Gemini). O chão e o galho saíram a ~10 px do molde; a Lume pousa
no galho pintado. Ver `test/demo_cena.tscn` (`-- --sem-cena` mostra a sala antiga, `-- --fisico` os contornos).

## Repintura da fase 1 (2026-12-16)
As 8 salas repintadas no Gemini (conta do Jean), painéis 2304x1728, montadas em `assets/art/cenas/`;
`"cena"` ligado nas 8 salas do layout em 16/12, a pedido do Jean. O Gemini acerta bordas e vãos com folga de 20 a 60 px e costuma pintar o topo
do chão (grama, laje) acima da linha amarela; a frente do chão bate. Ver `docs/arte/cenas/<sala>/conferir.jpg`.

Diferenças entre pintura e física, por sala (para ajustar ao ligar a cena):
- r1: laje em x 1500-1750 passa um pouco da física.
- r2: monte de pedra pintado no painel 2_0 sem física.
- r3: patamares e galhos batem; topo do chão de baixo ~20 px alto; emenda leve a 24% do painel 1_0.
  As 13 plataformas dormentes não estão pintadas (são objetos à parte, `tools/cena.py objeto`).
- r4: escada de galhos e chão batem; parede pintada da esquerda (painel 0_1) mais grossa que a física; faixa de
  neblina no meio da sala. O objeto sob o patamar de 0_1 não está pintado.
- r5: acertada em 16/12 (laje pintada cortada e estendida; tábua vazada e borda baixa medidas na pintura). O topo pintado é o fundo de um chão visto levemente de cima: a borda da frente já fica em 980.
- r6: acertada em 16/12 (4 painéis novos sem repetir árvore nem cascata; chão, tábua e neblina medidos na pintura). O último vão ficou com 88 px, como pintado.
- r7: acertada em 16/12 (tábuas pintadas nos degraus, tábua solta apagada; terra e tatu no chão pintado).
- r8: bate.

## Ajustes da fase 1 (2026-12-18)
- r3: as 12 plataformas dormentes e a parede rachada agora têm arte recortada da própria pintura (laje fixa e pilar da
  sala), gerada por `python3 tools/cena_fase1_objetos.py`; a última dormente (`"ligada": true`) continua a laje fixa.
- r1: o chão passou a seguir a superfície pintada (antes a Lume flutuava ~25 px acima da pedra).
- Lacraia: corpo em fatias que viram uma de cada vez; `"aberto": true` no layout faz ela contornar só a ponta de uma
  laje e voltar (r5, ponta da laje do meio), sem atravessar o sólido.
- Presa solta (Fenda): asa recortada por `python3 tools/rouxinol_asa.py` e animada em código; voo em arco.
- `test/captura.tscn`: foto da sala (`-- --x=.. --y=.. --out=.. [--parar] [--acordar] [--fisico]`).

## Correções de 19/12 (prints do Jean, PRs 24, 26 e 28)
Fase 1 (PR 24 e PR 26):
- r2: a saída da sala tinha tronco e pedra pintados onde a física era livre; o trecho foi repintado no Gemini com o
  calçamento seguindo e o oco escuro sob as raízes (a Lume entra no oco e sai na sala 3). Raiz da borda na frente da Lume.
- r3: a última dormente (`"ligada": true`) espelha a própria laje na emenda, sem esticar a textura.
- r4: chão em 1025 com rampa até a porta da r5; raízes do canto (`obj_raizes_canto`, 3 bicadas) pintadas no Gemini e
  recortadas pela diferença com a pintura limpa; rampa de raízes do chão ao galho.
- r5: formigas só de trás para a frente (o Assobio abre a fila); lacraia colada no galho nas curvas; galho da entrada
  encosta na parede.
- r6: o chão subiu para o topo pintado (opção A escolhida pelo Jean), com rampas nas pontas.
- r8: degraus vazados nas pedras pintadas até o eco da Fenda. Rouxinol: nota alta na altura da cabeça (escolha do Jean).
- A profundidade em camadas ficou de fora, a pedido do Jean.

Mangue (PR 26 e PR 28): ver `docs/07-area2-mangue.md`, "Correções de 19/12".

## Uma composição para a sala inteira (19/12, usada de M9 em diante)
Painel por painel, o Gemini repete árvores e não fecha uma forma que atravessa a sala. Por isso:
1. Pedir uma imagem 4:3 da sala inteira (ou duas, a segunda com os 300 px finais da primeira colados à esquerda),
   com posições em % e um guia de cores chapadas.
2. `cena.py molde <sala>` e `composicao.py partir <sala> <composicao> x,y,w,h`: um recorte borrado por painel.
3. Cada recorte volta ao Gemini com "repaint sharp, keep pixel-aligned, do not add or move anything", e
   `composicao.py igualar` acerta a cor e o lugar pela composição.
4. `cena.py montar` e `conferir`; a física segue a pintura.
Nós do gancho numa sala pronta: `tools/nos.py recorte` e `colar`.

## Pintar dentro de uma pintura pronta (edição com máscara)
Usado em 19/12 para cipós, nós do gancho, a saída da r2 e as raízes da r4, sem repintar a sala toda:
1. Recortar o trecho da pintura (de preferência 4:3 ou 2:1, até ~1600 px) e marcar com magenta puro o lugar do
   objeto: faixa para cipó, aro para nó, área para o que some.
2. No Gemini, numa conversa nova: "Edit this image. Keep everything exactly the same (same size, framing, style and
   colors). Only replace the magenta …" e dizer o que pintar ali. Para os nós do gancho: "a small round hoop woven
   from twisted green-brown vines and roots, like a little wreath … in open air, the hoop hangs from a branch above
   by two thin lianas that form a V. It is not a rope and not a noose".
3. O Gemini devolve a imagem em outra escala (às vezes com zoom): redimensionar ao tamanho do recorte, alinhar se
   preciso e colar de volta só onde mudou (diferença com o original, perto da marca, com borda suave).
4. Conferir que não sobrou magenta, gravar as peças da sala e rodar `test_cenas`.
O Gemini tem limite diário de imagens; quando acabar, o trabalho espera o limite voltar.

## Sprites com fundo magenta (pedido do Jean, 20/12)
Todo sprite ou objeto gerado no Gemini sai sobre **fundo chapado magenta #FF00FF** (ou verde #00FF00 se o desenho
tiver magenta), sem degradê, sombra, chão, brilho em volta nem borda clara. A versão antiga da escalada tinha uma
borda clara e quase nada de movimento; foi o motivo do pedido.
- Pedir folha em grade (3x2 ou 4x3), quadros grandes e separados por margem de magenta, um ciclo por folha.
- Capturar a imagem do Gemini 1:1 (ver `docs/arte/sincronizacao-arte.md`) e recortar com
  `python3 tools/recortar_escalada.py folha.png saida/ colunas linhas prefixo escala [--inverter]`: tira o magenta e o
  resto de magenta das bordas, ancora cada quadro no eixo de agarrar e grava `<prefixo>_NN_placeholder.png`.
- Folha de pose com a Lume: mandar de referência a folha oficial dela e a tira de caminhada (a Lume é um pássaro,
  2 asas e 2 patas).

### Escalada da Lume (20/12, na main a pedido do Jean)
- `lume_subir_01..06` e `lume_descer_01..06`, cada um de uma folha 3x2 do Gemini (a descida tem as asas mais abertas
  e as patas esticadas para baixo).
- `player.gd`: `TEX_SUBIR` e `TEX_DESCER`, escolhidos pelo sinal de `velocity.y`; o eixo de agarrar fica no centro do
  quadro, sem deslocamento nem balanço feitos por código. Os quadros antigos (`lume_escalar_0*`) seguem no repositório.
- Folha original e comparação em `/mnt/project-files/lume-design/escalada/`.

### Pendente (pedido do Jean, 20/12)
Refazer as pinturas da M3 (Ponte de raízes) e da M6 (Copa do mangue): o céu aberto com lua, o verde vivo e a árvore
espelhada não combinam com M1, M2 e as salas da fase 1 (floresta úmida, neblina, tons de verde-azulado e marrom).
Propostas em imagem (sala inteira, 1 painel de baixa resolução, no Gemini com M2 de estilo e a pintura atual de
layout) em `/mnt/project-files/fase2/propostas-estilo/`. Aguardam a escolha do Jean; só depois se refazem os painéis
em resolução cheia (`tools/cena.py molde`, painel a painel) e se confere a física.

## Fundo em camadas com movimento (regra do Jean, 26/12, todas as salas)
**Regra:** em toda sala, pintada hoje ou nova, a pintura atual fica na frente como máscara e o fundo tem camadas atrás,
com sensação de movimento. Não se repinta a frente.
- **Máscara:** `python3 tools/camadas_fundo.py <sala> [...]` lê as peças de `assets/art/cenas/<sala>/`, mede onde há
  desenho (gradiente local) e grava `mascara_placeholder.png` (1/8 da escala; 1 = pintura, 0 = transparente) e
  `ceu_placeholder.png` (cor do fundo distante por altura). O `cena.json` ganha `"camadas"`. Sem esse bloco a sala fica
  como era. Conferir a prévia em /tmp/cam/<sala>_vis.png: árvores, chão e água têm de ficar na frente; só céu e névoa somem.
- **No jogo (`level_builder.gd`):** `frente_mascara.gdshader` aplica a máscara nas peças `fundo` (o objeto da cena e a
  física não mudam); `fundo_longe.gdshader` (z -12) mostra o céu da sala com duas camadas de nuvem em paralaxe (0,72 e 0,5
  da câmera) que também derivam sozinhas.
- **Ar em movimento (`scripts/systems/profundidade.gd`):** por área, em `data/areas.json` (`"profundidade": "<preset>"`):
  camadas atrás da Lume (névoa, esporos, vagalumes), raios de luz e camadas na frente (folhas, fator > 1). Só desenha;
  nunca mexe na pintura. Sem arte nova nem Gemini.
- **Conferência:** `test_cenas`, `test_contato` e `test_runner` passam; prévia em vídeo do jogo (regra 17) antes de mostrar.
