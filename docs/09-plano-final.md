# 09 - Plano final (painel de controle)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Trabalho pedido pelo Jean em 19/12/2026: levar o Lume do título ao final. Ramo `claude/plano-final-20261219`; nada na
main sem o sim dele. Marcar cada item só depois de testado no jogo.

## Linha de base (19/12, antes de mexer)
- 10 suítes do Godot: 0 falhas. `alcance.py` de raizes, mangue com planar e mangue com planar,gancho: OK.

## O que falta
### A. Mangue Calado
- [x] Pintura: M8, M9, M10, M11, M12 (o mangue inteiro tem cena pintada)
- [x] Nós do gancho pintados (20): M5 7 a 10, 14 de M7, 2 de M2
- [x] Socó-boi (poses), ovos, guarás cinza e vermelhos, flores do ninhal, Raiz-mestra, cipó, escora da arena
- [ ] Ícone do gancho
- [ ] Ilustração final; lembranças `flashback_gancho` e `flashback_guaras`; ambiente sonoro
### B. Raízes
- [ ] Voo da presa solta, poses `_caido`, batidas reais, (câmera para cima e para baixo, névoa e música: feitas)
- [x] Compressão das pinturas
- [ ] 60 fps no aparelho (só o Jean confere)
### C. Áreas novas (layout, alcance, pintura, física, bichos, chefe, pistas, Pousos, testes)
- [ ] (jogável em blocos do título aos créditos, com testes; falta a arte das áreas abaixo)
- [ ] Grota de Pedra, Curupira (G1 a G12 pintadas, física ajustada e testada; docs/11); faltam 14 nós do gancho em G1, G3, G4 e G7
- [ ] Mata das Copas, Saci-redemoinho
- [ ] Manguezal das marés, Iara (o código do Mergulho já existe, `test_poderes`)
- [ ] Sertão de Brasa, Mapinguari (o código da Brasa já existe, `test_poderes`)
- [ ] Coração do Eco Profundo, Guardião de Brasa, volta à Fenda, final e final dos 12 ecos, créditos
### D. Narrativa
- [x] 12 ecos, 20 itens, 6 murais e um Cururu por área no lugar, com texto (`test_colecao`)
- [x] Reação da lamparina (`player/pista.gd`); trilha que cresce (`systems/trilha.gd`, `tools/gerar_trilha.py`)
- [ ] Arte dos itens e murais novos
### E. Acabamento
- [x] Mapa do mundo, registro completo, créditos (final e título)
- [x] Export de Android, Windows, Linux e Web no CI (o de Linux abre o jogo; `pc-e-web.yml`)
- [x] Toque dos poderes novos na simulação do Godot (`test_poderes`, `test_gancho`)
- [ ] Toque no aparelho e `.aab` assinado para a loja (dependem do Jean: aparelho e chave de assinatura)
### F. Jogo gostoso
- [x] Opção de desligar o tremor; corrida que cresce com as penas
- [x] Curva de dificuldade (`tools/curva.py`), esquiva com folga, última chama pulsando

## Decisões tomadas
- 19/12: cópia de trabalho no disco D:, porque o C: estava cheio. Não muda o repositório.
- 19/12: `alcance.py` lê UTF-8 (quebrava no Windows) e usa vários processos; grafo comparado com o antigo, sem diferença.
- 19/12, M8: o teto vira terra maciça até o alto da sala (é uma toca, não há floresta lá) e a galeria de baixo ganha
  parede à esquerda; antes a Lume podia sair andando do mapa.
- 19/12, luz: o amanhecer é do final (a Canção do Amanhecer). Nenhuma área antes dele tem luz de alvorada: o mangue é
  noite, lua prateada e verde de lama. A M10 e a M12, pintadas primeiro com alvorada, foram para o luar. Os guarás
  acordados são a única cor quente do mangue.
- 19/12, M12: o ninho e os ovos estão na pintura e a Lume não sobe neles; o socó-boi descansa na raiz ao lado.
- 19/12, socó-boi: poses inteiras para parado, cansado, dormindo e cantando; no bote, corpo, pescoço e cabeça são peças,
  com o pescoço repetindo as penas (esticar a textura parecia borracha). As colisões não mudaram.
- 19/12, M11: os dois obstáculos seguem o nó de raiz e o arco pintados (o arco em dois degraus).
- 20/12, nós do gancho: os que faltavam seguem a argola trançada aprovada na M5, agora com raízes e folhas, para não
  parecer corda. Os três nós escondidos (Assobio) continuam desenhados pelo jogo, porque aparecem e somem.

- 20/12, testes: suíte com `SCRIPT ERROR` na saída conta como falha, mesmo que diga 0 falhas.
- 20/12, Grota: 12 salas de 1 a 4 telas em vez de 4 a 6, para caber no limite de imagens sem perder o labirinto.
  O Curupira revela o nome de Lume (o roteiro manda o nome aparecer na Grota).

- 20/12, mapa (pedido do Jean, com a imagem de um mapa do gênero como referência): as áreas são compridas, então ficam em
  fileiras e as passagens entre elas são pontilhadas. A silhueta usa 1,7 vez a altura real, para dar para ler. O mapa não
  leva a Lume a lugar nenhum: viagem rápida seria mecânica nova, fica para o Jean decidir.
- 20/12, velocidade (pedido do Jean): corrida por embalo, sem botão novo, que melhora com as penas (a pena já era a
  recompensa de explorar). Valores em docs/01.
- 20/12, trilha: sintetizada por nós (nenhum serviço), um instrumento por canto: berimbau (Mangue), violão (Grota), flauta
  (Mata), cuíca (marés), segunda voz do violão (Sertão) e da flauta (Coração). O Mangue segue calado até ser curado.
- 20/12, sons e ambiente: feitos por `tools/gerar_sons.py` (bicada, queda, gancho, item, chama, eco, água, brasa, raízes) e
  um som de fundo por área; a névoa passa na frente da sala, com cor e força em `data/areas.json`.
- 20/12, tamanho do APK: as pinturas entram com compressão WebP (`tools/compactar.py`); as 106 imagens das salas foram
  de 118 MB para 15 MB. A pasta docs ficou fora da importação do Godot.
- 20/12, volta ao Mangue: o Mergulho abre o Canal fundo (M13), embaixo do Canal da maré, com a gota em barro e uma ligação
  com o Manguezal das marés. A Brasa abre um canto do Tronco oco (Mata), com a semente alada.

- 20/12, dificuldade: bichos por tela crescem de 0,6 (Grota, Mata) a 0,9 (Marés, Sertão) e caem um pouco no Coração, onde
  o peso é o Boitatá. As Raízes têm 0,8 por serem curtas. A Grota ganhou 5 bichos e o Coração 2; as salas depois de cada
  chefe ficam vazias de propósito, e há um Pouso antes de cada luta. `python tools/curva.py` mostra a tabela.

- 20/12, lembranças: sem vídeo, passam em quadros (`assets/art/lembranca_<nome>_N_placeholder.jpg`), porque o Gemini dá
  um vídeo por dia e ele não baixa pela extensão. Sem quadros, aparece só o texto, e não mais a imagem do Planar.
- 20/12, nós do gancho da Grota: não foram colados de outra sala (regra 9); esperam a pintura sobre a própria sala.

- 20/12, desempenho: `test/desempenho.tscn` mede cada sala. No notebook do Jean (vídeo integrado, 1080p, na tomada), Raízes,
  Mangue e Grota ficam entre 9 e 15 ms por quadro (60 fps pedem 16,7), com até 320 MB de texturas. Com as salas vizinhas
  carregando em outra thread, o pior quadro da troca de sala fica entre 20 e 35 ms. Falta medir no celular.

- 20/12, main: o Jean pediu para juntar na main tudo o que está pronto, com a escalada do PR 30. O trabalho que falta segue
  no ramo, e a main só recebe de novo quando ele pedir.

- 20/12, socó: 2,2 vezes maior, do tamanho da pena, das pegadas e do ninho pintados. Na maré ele boia, com só as pernas
  na água. A Lume sobe pelas duas raízes inclinadas da arena sem gancho, e anda na pintura, não em blocos retos.
- 20/12, cipós: de pé no galho, para baixo agarra e desce; o `test_cipos` confere todos, nos dois sentidos.
- 20/12, mais bichos: só espécies que já existiam, e as que apareciam uma vez agora se repetem em mais salas. No mangue,
  só bichos do mangue (sapo, tatu e formigas continuam fora, docs/07). A M10 segue vazia: é o silêncio antes do chefe.
  Formigas, tatu e taturana aparecem também no Sertão, e a traça no Coração. No alto da M11 não há caranguejo.
- 20/12, Cururu: o detalhe que ele olha brilha, o Assobio perto dele leva a câmera até lá e volta, e na primeira vez uma
  frase explica quem ele é. Na Grota ele olhava para uma rocha e nas Marés para a água vazia: agora olha para o último
  nicho e para o mural.
- 20/12, "2 imagens": são a M3 e a M6 no estilo úmido e enevoado da M1 e da M2, sem lua aberta nem árvore espelhada. A M11
  será um galho comprido no alto, com o vazio atrás e a mata minúscula no horizonte. As três esperam a cota do Gemini.
- 20/12, chefes e percurso: em vez de remendar luta por luta, `docs/16-chefes-e-percurso.md` diz o que cada chefe
  perdeu, o que guarda e como entende mal a Lume, e as sete regras de toda luta (sempre à vista, 3x a altura dela,
  aviso/ataque/erro legíveis, o lugar entra na fase 2, a saída abre à vista). Todos os chefes ganharam quadros de
  movimento (ciclos de andar, correr, nadar, pular, asas), pintados no Gemini sobre magenta.
- 20/12, maré do socó: vira onda pintada que vem do mar e varre a arena; acerta a Lume no chão ou no galho baixo (-1 luz
  e volta ao refúgio), e só quem está pendurada no nó do alto escapa. O socó bate as asas para mandá-la.
- 20/12, Curupira: 320 px de altura, corre à vista na frente da parede, bate na pedra e fica tonto (é a hora da bicada);
  na Chaminé (G12) há cipós para subir.
- 20/12, gancho: pendurada, a Lume balança como pêndulo com os sprites que já tinha; nada de pose nova.
- 20/12, M1 e M3: chão contínuo. A M1 é uma rampa da porta da Fenda até a M2; a M3 tem uma tela de altura, os mangues
  baixos com o tablado de raízes e a pena no alto da árvore do meio (docs/07, "Correções de 20/12").
- 20/12, M6: uma árvore só, velha e larga, numa lagoa, em duas telas de altura (eram três de floresta alta). Chão
  contínuo embaixo; a subida alterna os lados do tronco (cipó à esquerda, gancho à direita). A pena diz o que se vê
  do alto: a árvore queimada, sem lua (o Jean pediu a M3 e a M6 enevoadas como a M1 e a M2).
- 20/12, M11: um galho só, comprido, sobre o vazio, sem os dois obstáculos de raiz. O galho nasce queimado (é da árvore
  da M9) e vai ficando vivo até o tronco oco do atalho: a volta por cima conta que a árvore queimada ainda segura o
  caminho.
- 20/12, G12 Chaminé: os três cipós da subida depois do Curupira agora estão na pintura (pendem da beira dos três
  patamares) e o Godot não os desenha mais (`pintado`).
- 20/12, emendas entre salas: `tools/degraus.py` usa o passo da Lume (46 px, `DEGRAU` do player). Onde a sala seguinte
  ficava 100 px acima (Marés n3, Sertão s4/s5, s6/s7, s9/s10, Coração k3/k4), entraram dois degraus baixos de chão
  (`"degrau": true`), que se sobem andando; a pintura dessas áreas vai segui-los. Nas áreas pintadas (r6/r7, r7/r8,
  g3/g4, g5/g6) o chão do caminho já é contínuo: o que a ferramenta acusa são bolsões mais baixos ao lado da emenda.
- 22/12, M13 (Canal fundo) pintada com pouca cota (pedido do Jean): 2 imagens 2:1 encadeadas em vez de 3 painéis 4:3,
  com a borda direita da primeira colada na guia da segunda; a emenda bateu sem deslocamento. O barranco pintado à
  direita ganhou um `solido` (a física segue a pintura). As duas metades repetem algumas raízes do alto.
- 22/12, Lume evoluída (pedido do Jean): na luta do Boitatá ela se descobre na ave branca dos ecos (a garça que a
  ensina), com as características dela. Só depois da luta (pedido dele): a troca é quando a ave de luz desce
  sobre a lamparina, no fim; até lá ela é a Lume pequena e preta. Escolhas minhas: ela continua evoluída depois; a força é a bicada 2 e o alcance maior; a colisão não muda,
  para as salas continuarem valendo; o quadro das ondas do canto é o mesmo.
- 20/12, nado e toque (pedido do Jean): no celular não havia seta para subir na água, e ela ficava presa no fundo até o
  ar acabar. Agora o pulo seguro nada para cima, o fôlego é de 20 s e o toque tem um direcional de um polegar (andar,
  subir, descer) no lugar das setas; os botões da direita ficaram em arco em volta do pulo (docs/01).
- 20/12, `tools/alcance.py`: as fatias de 8 px de uma rampa em polígono contam como o mesmo chão (o pé sobe até 10 px).
- 23/12, mangue refeito do zero (pedido do Jean), M1 na escala nova: mangues baixos de 4 a 5 vezes a altura da Lume,
  muito céu e lagoa. O Gemini não segue rampa em guia de cores chapadas (punha água onde era chão), então o barranco de
  baixo foi colado como esboço e o Gemini só repintou e fundiu. A física segue a borda pintada; porta, pouso, chegada
  e caranguejo foram para o chão novo, e o começo da M2 desceu junto. Chama-maré 1,9 vez maior (cerca de 2/3 da
  Lume, pedido dele), com a colisão junto; a aranha da M1 pende da pedra da fenda, porque não há teto na sala.
- 23/12, M2 nova (aprovada a M1): pintada em 6 janelas encadeadas sobre um esboço meu com a física; cada janela
  leva à esquerda o trecho já pintado, e a primeira, a borda da M1. O Gemini pôs o chão na altura da M1, então a M2
  inteira subiu 102 px (chão em 1957; galhos, nós, poças, bichos e a porta do atalho juntos, e o destino do atalho
  da M11). A árvore do cipó saiu com dois galhos em arco em vez do galho chato: o caminho e a lacraia seguem os
  galhos pintados (`trilho`); o cipó agora é pintado. A aranha pende do galho baixo da primeira árvore. A M3 ainda
  começa em 2035: degrau de 78 px até ela ser repintada.
- 24/12, revisão pedida pelo Jean (M7): (1) caverna: onde a passagem é uma caverna pintada, a Lume entra nela; uma
  camada da frente com o barranco ou o pilar da boca (`docs/arte/cenas/<sala>/frente.png`) cobre a Lume depois da
  boca na M7 (para a M8), na M9 (vinda da M8 por baixo) e no arco da R7 (para a R8); as portas da M11 e da M13 foram
  para o meio da boca pintada, e a da M13 perdeu o desenho de porta. (2) água: a laje da M13 passava da ilha da M7
  sob a água pintada (a Lume ficava em pé na água); depois da ilha ela desceu sob a água e ganhou área de água. Na M5,
  dois chãos entravam na lagoa além da margem e a água estava 90 px abaixo da superfície pintada: foram cortados e
  a água subiu à superfície. O nó 4 da M5 se pega pulando da ponta da margem. Nadando na superfície, a Lume bate as
  asas em vez da pose de pé. (3) toca: volta a mecânica antiga (ele cava onde está); só a terra do montinho segue a
  sala (`tools/toca_solo.py`). As bordas e o buraco fixo saíram.
- 24/12, sprites dos inimigos novos (pedido do Jean): 12 bichos que só tinham o desenho simples ganharam arte do
  Gemini (fundo magenta, uma folha por área, os sprites atuais de referência de estilo, todos olhando para a
  esquerda como manda o código): medusa, ostra, moreia, cobra-cipó, louva-a-deus, cigarra, traça, calango,
  escorpião, salamandra, jabuti e fagulha, cada um com as poses que o script pede e a pose `caido` do Desfecho.
  Ciclos de andar e voar em quadros (o calango e o escorpião repetem o 2º quadro como 4º). A cobra é cabeça mais
  uma textura repetida de corpo na linha que já existia. A escala de alguns foi fixada em `largura_arte` (louva,
  cigarra, calango, escorpião, salamandra, jabuti) para ficarem menores que a Lume. As formigas mantêm a arte de
  antes. `tools/recortar_bichos.py` com COLS 0 acha as figuras sozinho.
- 24/12, M3 nova (pedido do Jean: "faça as próximas pinturas"): 4 janelas encadeadas sobre um esboço com a física,
  a primeira levando a borda da M2. A margem sai em 1957, na altura da M2 (acabou o degrau de 78 px). Os cinco
  mangues baixos têm o monte de raízes onde se pisa; a física são polígonos na borda pintada de cada monte. O Gemini
  pôs dois mangues lado a lado no monte largo (não um sobre o outro); ficou. Os degraus do mangue do meio seguem os
  galhos pintados (1873, 1745, 1621) até o tronco, e a pena foi para o galho alto. Os morcegos pendem sob as copas.
  A M3 termina em 2014 e a M4 ainda começa em 2060: degrau de 46 px até a M4 ser repintada.
- 24/12, M4 nova (Ninhal calado): 4 janelas no Gemini, a primeira levando a borda da M3. O chão sai em 2014 e desce
  em rampa até o lodo plano (2057); acabou o degrau de 46 px. Cinco mangues baixos, um por lugar, com ninhos vazios
  nas copas e sem pássaros. A física segue a borda pintada: o lodo, o montinho do último mangue (2017, onde fica o
  chama-maré) e cinco galhos vazados nas alturas pintadas (1625, 1719, 1778, 1858 e 1696). A sala passou a ter uma
  tela de altura (como a M3 e a M5): nada nela ficava acima de 1080. Tirei à mão as barbatanas cinzentas que o Gemini
  deixou na terra de baixo do montinho.
- 24/12, M5 nova (Primeiros nós): 7 janelas no Gemini sobre o esboço com as quatro margens e os laços nos lugares
  dos nós. Os laços de raiz torcida pendem dos galhos de mangues que ficam na água (um por lugar); os nós foram para
  o centro de cada laço pintado (`pintado: true`). Os três nós escondidos (no_m5_5, no_m5_6 e o da pena) foram
  pintados e depois tirados do fundo; cada laço virou objeto da cena (`obj_<id>_placeholder.png`), que só aparece
  depois do Assobio. O Gemini baixou a linha d'água para 2092 e o terceiro laço para 1862; a água e o nó seguiram a
  pintura. O laço da pena ficou em 1713, baixo demais para subir ao galho (1599) soltando o gancho: a pena foi para
  (29930, 1690), no arco de quem solta esse laço, logo abaixo do galho.
- 24/12, M6 nova (Copa do mangue): sala de duas telas pintada como a M1, uma composição inteira sobre o esboço com a
  física e depois os quatro quartos com mais detalhe. Um mangue velho só, no meio, com raízes-escora no lodo, os
  galhos de pisar, a copa trançada e os dois laços nos galhinhos do tronco. O Gemini subiu o chão para 2010; a
  pintura inteira desceu 52 px (o alto da copa espelhado) para o chão ficar em 2060, a altura da M5 e da M7. A física
  segue a pintura: galho baixo 1772, rampa de 1512 a 1455, galho do meio 1133, galho alto 809, copa 495; cipós nos
  três cipós pintados (o do galho baixo, o que sobe enrolado no tronco e o que pende da copa).
- 24/12, M7 nova (Canal da maré): oito janelas encadeadas no Gemini sobre o esboço com a física, como a M5. Mangues
  baixos na água, um por lugar, com os laços nos galhos; três ilhotas de lodo; no fim, a encosta de barro com a boca
  escura da caverna, o chão da boca na altura da margem e da M8. A física segue a pintura (margens em polígonos, galho
  em 1798, nós nos laços). Para a Lume "entrar" na caverna, a camada da frente tem as pedras da borda esquerda da
  boca: ela passa por trás delas e aparece no escuro. O morcego saiu do fio no céu para o galho pintado. O teste dos
  cipós mostrou que o cipó do tronco da M6 deixava a Lume 15 px abaixo do topo ao chegar no galho do meio: o topo do
  cipó desceu 10 px, para o nível do galho (o cipó pintado continua tronco acima).
- 24/12, M8 nova (Toca dos caranguejos): a geometria das três alturas ficou (é o que a sala ensina); a pintura é nova.
  A sala tem 3x2 telas, então a composição saiu em duas metades encadeadas (A à esquerda, B continuando da metade
  pintada de A) e depois seis quadros de detalhe. Raízes chamuscadas soltando vapor nos tetos (o rastro do roteiro),
  tocas dos chama-marés nas paredes, a ponte de raiz virou um arco sólido com a lacraia no contorno pintado. A física
  seguiu as lajes pintadas (2047, 2582, 3123), uns 15 px acima das de antes.
  Acerto: o sexto quadro (canto de baixo à direita) foi pintado com a cota nova, e a emenda vertical do teto entre as
  duas metades (x 3840 da sala, onde o cipó aparecia cortado) foi repintada num quadro centrado nela; o cipó ficou inteiro.
- 24/12, M9 nova (Árvore queimada): composição e quatro quartos no Gemini. A primeira saída pôs nós de corda que
  pareciam forca; pedi de novo com aros de cipó verde, vivos (é o que o nó é no resto do mangue). O monte de barro com
  a boca da caverna fica à esquerda (o chão da boca sobe da M8, em 3123, até 3036 dentro do escuro, e desce a 3077 na
  lama da frente); a borda direita da boca é camada da frente, então a Lume sai de trás das pedras. Três tocos de
  degrau, água no meio em 3118, o mangue queimado com brasas e fumaça, e a margem da direita em 3040 (uns 100 px acima
  do chão de antes; a M10 desce dela em rampa). O galho alto começa no tronco, longe demais do último nó para um
  planeio: pintei a orelha-de-pau que o documento já previa no tronco (pedido ao Gemini só naquele recorte), e o
  caminho virou nó de cima, orelha-de-pau, pulo planando até o galho. O teste da M9 segue esse caminho.
- 24/12, M11 nova (Atalho das escoras): cinco janelas encadeadas a partir da ponta do galho queimado da M9. A passarela
  de raízes trançadas segue a altura de antes (diferença de até 10 px, o sólido foi para a borda pintada), três mangues
  baixos e largos em cima dela (o do meio com o galho seco à esquerda onde o morcego dorme) e o tronco oco no fim, com
  a boca na altura da passarela.
- 24/12, M10 nova (Margem do socó): cinco janelas encadeadas a partir da margem da M9; o esboço ganhou a rampa de 3040
  a 3140 no começo. O Gemini pôs um mangue a mais na janela 2 (perto de x 63900), então tirei o de 64300 do esboço e
  repintei a janela 3 só com lama: ficam um mangue por lugar, poças, pegadas e penas do socó-boi. O pouso foi para o
  chão chato (61300).
- 24/12, M12 nova (Ninhal do socó): quatro janelas a partir do fim da M10, com o esboço feito da geometria da luta
  (raiz alta, raiz do ninho, ninho com os três ovos, os três nós em espiral, os botões das flores e as copas do fundo
  onde os guarás dormem, a fenda de pedra da grota no canto). Os sólidos, o refúgio, as flores e os guarás foram para
  o que saiu pintado (diferenças de 5 a 50 px) e a beira da frente do ninho foi recortada da pintura nova.
- 24/12, M13 nova (Canal fundo, pedido do Jean: "repinta a M13 também, no mesmo estilo das outras"): três janelas
  encadeadas, embaixo d'água. As raízes que descem pelo canal são as dos quatro mangues que ficam na água da M7 nova
  (45420, 46330, 47220 e 48120), sem árvore nova; a borda de cima casa com o fundo da M7 num degradê de 50 px. A
  coluna virou pedras empilhadas presas por raízes (topo em 2700, de 46688 a 46856), a laje da ilha desce a 2290 com a
  quina direita arredondada, o barranco da direita foi para a borda pintada (15 a 25 px mais à direita) e o monte da
  toca ganhou alto sólido e a borda da boca na camada da frente: a Lume entra na toca por trás da pedra.

## Folhas de revisão
Pasta `docs/arte/revisao/<data>/`, com uma linha aqui para cada sala.
- [Socó do tamanho do ninho e raízes que se sobem](arte/revisao/2026-12-20/soco_grande_e_raizes.jpg)
- [Cururu apontando a pena nas Raízes](arte/revisao/2026-12-20/cururu.jpg)
- Menu novo: [mapa do mundo](arte/revisao/2026-12-20/menu_mapa_mundo.jpg), [mapa de perto](arte/revisao/2026-12-20/menu_mapa_perto.jpg),
  [registro](arte/revisao/2026-12-20/menu_registro.jpg). Fotos do jogo com tudo visitado.
- [Grota, G1 a G5 e G7 no jogo](arte/revisao/2026-12-20/grota_g1_a_g7.jpg): fotos com a Lume no chão pintado. Faltam pintar os nós do
  gancho de G1, G3, G4 e G7 (os discos marrons são provisórios).
- [Grota, G8, G9, G10, G11 e G12 no jogo](arte/revisao/2026-12-20/grota_g8_a_g12.jpg): a física seguiu a pintura (na G9 o chão subiu
  100 px com duas rampas; na G12 o patamar da esquerda ficou mais baixo).
- [Escalada da Lume](arte/revisao/2026-12-20/escalada.jpg): 6 quadros subindo e 6 descendo, do ramo `project-thread-uwk7xb` (PR 30).
- [Névoa](arte/revisao/2026-12-20/nevoa.jpg): à esquerda antes, à direita depois (Grota e Mangue).
- [M8 Toca dos caranguejos](arte/revisao/2026-12-19/m8.jpg): oito painéis; a física seguiu a pintura (parede direita nas
  galerias de cima, laje do meio 100 px maior, cipós terminando onde o desenho termina).
- [M9 Árvore queimada](arte/revisao/2026-12-19/m9.jpg): uma árvore só, pintada primeiro inteira e depois detalhada em
  seis painéis. Os três nós fazem parte dela. O cogumelo orelha-de-pau no tronco é o pouso de quem vem do terceiro nó.
- [M10 Margem do socó](arte/revisao/2026-12-19/m10.jpg): pegadas e penas grandes contam quem mora adiante; luar.
- [M11 Atalho das escoras](arte/revisao/2026-12-20/m11.jpg): passarela de raízes com uma fileira de mangues baixos atrás
  e o túnel do atalho na parede de escoras.
- [M12 Ninhal do socó](arte/revisao/2026-12-20/m12.jpg): raiz alta, três nós em espiral, ninho com ovos e flores apagadas.
- [Socó-boi](arte/revisao/2026-12-20/soco.jpg): poses da luta e a cena da cura.
- [M1 Boca da Fenda, antes e depois](arte/revisao/2026-12-20/m1_antes_depois.jpg): rampa contínua da porta até a M2.
- [M3 Ponte de raízes, antes e depois](arte/revisao/2026-12-20/m3_antes_depois.jpg): uma tela de altura, mangues baixos.
- [M11 Atalho das escoras, antes e depois](arte/revisao/2026-12-20/m11_antes_depois.jpg): o galho comprido sobre o vazio.
- [G12 Chaminé, cipós pintados](arte/revisao/2026-12-20/g12_cipos.jpg)
- [M6 Copa do mangue, antes e depois](arte/revisao/2026-12-20/m6_antes_depois.jpg): um mangue velho na lagoa, a árvore
  queimada da M9 ao longe.
- [Chefes em movimento](arte/revisao/2026-12-20/chefes_movimento.jpg): quadros novos do Curupira, Saci, Iara, Mapinguari,
  socó e da onda.
- [Saci, Iara e Mapinguari no jogo](arte/revisao/2026-12-20/chefes_no_jogo.jpg): os quadros novos no tamanho do docs/16;
  as arenas da Mata, Marés e Sertão ainda esperam a pintura.
- [Toque, antes e depois](arte/revisao/2026-12-20/hud_toque_antes_depois.jpg): as setas de andar viraram um direcional
  de um polegar (com o dedo para cima e para a direita na foto) e os botões da direita, um arco em volta do pulo.
- 21/12, coerência visual (pedido do Jean): ajuste de tom nas emendas laterais com `tools/harmonizar.py`; ver `docs/17-coerencia-visual.md`. A repintura da R7 espera a escolha dele.
- [M1 nova, antes e depois](arte/revisao/2026-12-23/m1_v2_antes_depois.jpg) e [a sala inteira](arte/revisao/2026-12-23/m1_v2_sala.jpg):
  escala nova do mangue e caranguejo maior. Espera o sim do Jean antes da M2.
- [Revisão de 24/12](arte/revisao/2026-12-24/caverna_agua_toca.jpg): a Lume entrando nas cavernas, caindo na água
  depois da margem, e o caranguejo escondido com a terra de cada sala ([as poses sobre a pintura](arte/revisao/2026-12-24/toca_terra_da_sala.jpg)).
- [Sprites novos dos inimigos](arte/revisao/2026-12-24/inimigos_sprites.jpg) e [no jogo](arte/revisao/2026-12-24/inimigos_no_jogo.jpg).
- [M3 nova, antes e depois](arte/revisao/2026-12-24/m3_antes_depois.jpg).
- [M4 nova, antes e depois](arte/revisao/2026-12-24/m4_antes_depois.jpg).
- [M5 nova, antes e depois](arte/revisao/2026-12-24/m5_antes_depois.jpg).
- [M6 nova, antes e depois](arte/revisao/2026-12-24/m6_antes_depois.jpg).
- [M7 nova, antes e depois](arte/revisao/2026-12-24/m7_antes_depois.jpg).
- [M8 nova, antes e depois](arte/revisao/2026-12-24/m8_antes_depois.jpg).
- [M9 nova, antes e depois](arte/revisao/2026-12-24/m9_antes_depois.jpg).
- [M10 nova, antes e depois](arte/revisao/2026-12-24/m10_antes_depois.jpg).
- [M11 nova, antes e depois](arte/revisao/2026-12-24/m11_antes_depois.jpg).
- [M12 nova, antes e depois](arte/revisao/2026-12-24/m12_antes_depois.jpg).
- [M13 nova, antes e depois](arte/revisao/2026-12-24/m13_antes_depois.jpg).

## Pendências de arte do gancho (25/12/2026)
- Garça (ave branca dos ecos): lançar/puxão (`garca_lp_*`) foram desenhados no Gemini. Giro e balanço (`garca_giro_*`, `garca_balanco_*`)
  são PLACEHOLDER por recoloração em código (`tools/garca_placeholder.py`), porque a cota do Gemini acabou. Trocar pelos desenhos
  ("redraw the sheet as the evolved white garça", mesma pose, pega e eixo) quando houver cota.
- Tédio: fica desligado na forma garça (`not garca` na condição de `quieta`), então não há quadros de tédio da garça.
