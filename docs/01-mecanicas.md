# 01 - Mecânicas

## Movimento (valores iniciais, ajustar no celular)
- Correr: 220 px/s, aceleração curta. Digital no toque.
- Toque (pedido do Jean, 20/12): à esquerda um direcional que nasce onde o polegar encosta (metade de baixo, 42% da
  largura) e faz andar, subir e descer; as setas de cima e baixo acendem perto de porta, no cipó e na água. À direita
  os botões ficam em arco em volta do pulo: bicar ao lado, gancho em cima (o polegar desliza dele ao pulo), esquiva na
  diagonal; Assobio, Mergulho e Brasa no arco de fora. Código em `scripts/ui/direcional.gd` e `hud.gd`.
- Chão: degraus de até 46 px se sobem andando e rampas até 57 graus se andam na mesma velocidade; a fluidez
  pede chão contínuo entre salas (docs/16).
- Pular: altura variável (segurar = mais alto), coyote time 0,10 s, jump buffer 0,12 s.
- Esquivar: dash curto com i-frames, recarga 0,5 s. Ainda protege 0,12 s depois de acabar (20/12).
- Escalar: cipós e raízes (agarrar automático dentro da área). No cipó a Lume fica no eixo dele (esquerda e direita
  só viram) e, ao chegar no alto, sobe sozinha ao galho de cima (desde 19/12).
  Animação própria (20/12, na main a pedido do Jean): 6 quadros subindo e 6 descendo, com os pés
  alternando no eixo do cipó (`lume_subir_*` e `lume_descer_*`).
- 2,5D: jogo 2D com 3-4 camadas de parallax, névoa e luz.

## Movimento fluido: regra de todos os personagens (Jean, 25/12/2026)
Todos os personagens do jogo (Lume, bichos, chefes, NPCs) se movem como a Lume, e o andar da Lume é o modelo. Ele é fluido
porque une quatro coisas; todo movimento novo ou refeito tem de cumprir as quatro:
1. **Ciclo fechado de vários quadros:** andar, voar, nadar, escalar, atacar e o resto são ciclos de poses (o andar da Lume
   tem 12, com as duas passadas), todas na mesma postura, no mesmo tamanho e no mesmo ponto de apoio, e o último quadro
   volta ao primeiro sem salto. Nunca um quadro só balançando por código.
2. **Troca rápida e contínua:** o andar da Lume troca de desenho 18 vezes por segundo na velocidade cheia, sem pausa entre
   quadros. Ciclos de movimento ficam de 12 a 18 quadros por segundo; abaixo de 9 só para coisa lenta de propósito
   (ex.: lesma). Pausas de 0,1 s ou mais entre poses parecem "stop motion" e foram reprovadas.
3. **Ritmo preso à velocidade:** a troca acompanha quanto o personagem anda (a Lume vai de 9 a 27 trocas por segundo) e o
   pé não patina no chão.
4. **Movimento contínuo por código por cima das poses:** respiração parada, inclinação nas rampas, amassar ao pousar,
   transição curta (0,08 s) entre parado e andando, de modo que nunca há um quadro congelado.
Estados que não repetem (susto, dano, morte, tédio) também são sequências contínuas de poses, sem buracos longos entre elas.
Não vale usar um quadro só para vários estados. Referência no código: `scripts/player/player.gd` (`QUADROS_POR_S`,
`ARRANQUE`, `_walk_t`).

## Combate
- Bico: golpe curto à frente. Inimigos comuns têm 1-3 de vida.
- Morcego das raízes: dorme pendurado; solta-se quando a Lume chega perto, voa irregular, avisa (0,4 s),
  mergulha em arco e recua. 2 de vida; o contato apaga 1 de luz; o Assobio atordoa e ele cai.
- Bichos das Raízes (aprovados pelo Jean em 2026-12-12; scripts/enemies/, base comum bicho.gd):
  - Aranha-caranguejeira: no teto; desce no fio quando a Lume passa embaixo, fica 1 s parada
    (hora de bicar) e sobe. 2 de vida. Assobio: recolhe o fio e some por 3 s.
  - Sapo-cururu: na beira; incha a garganta (aviso de 0,4 s) e salta em arco na direção da Lume.
    3 de vida. Assobio: pula para trás e fica 2 s quieto.
  - Formigas de correição: fila no chão. O bico não resolve e o contato sempre fere. Fila curta se
    pula; com o Assobio a fila se abre por 2 s.
  - Lacraia: contorna um bloco de raiz (em cima, pelo lado, por baixo). Só leva bicada em cima.
    2 de vida. Assobio: no teto ou na parede, cai de costas atordoada 2,5 s.
  - Taturana: lenta, nos galhos; os espinhos ferem mesmo quando bicada. 2 de vida. Assobio: se
    enrola numa bola baixa por 3 s e dá para passar por cima.
  - Tatu-bola: rola em bola (não leva bicada, a bola fere) e, parado, se abre por 1,5 s.
    3 de vida. Assobio: para de rolar onde está e abre 1 s depois.
- Quem alcança primeiro (definido pelo Jean em 2026-12-12): se o bico alcança o bicho antes do contato,
  o bicho leva o dano, recua 0,35 s sem ferir e não fere a Lume por 0,4 s. Os outros bichos continuam
  ferindo. Se o bicho encosta primeiro, a Lume perde 1 de luz e a bicada que saía é cancelada. Empate no
  mesmo quadro: a bicada ganha. Exceção: bicho com espinhos (taturana) fere mesmo bicado.
- Sem munição, sem inventário de armas.

## Contato e impacto (2026-12-16, a pedido do Jean)
- Pés no chão: a base opaca da arte fica de 0 a 6 px dentro da superfície (nem flutua, nem afunda). Lume a 3 px,
  bichos e besouro alinhados pela arte (`scripts/systems/pes.gd`). Arte nova de bicho segue a mesma regra.
- Bicada que acerta (`scripts/systems/impacto.gd`): faíscas no ponto do golpe, pausa de 0,045 s (0,09 s quando
  derruba) e tremor leve da câmera. O bicho pisca branco e encolhe/estica. O morcego bicado é jogado para longe.
- Dano na Lume: faíscas vermelhas, pausa de 0,07 s e tremor mais forte.
- Bicho derrubado (`scripts/enemies/desfecho.gd`): sai do grupo "inimigos" na hora (não fere mais), é lançado
  para longe da Lume girando, cai sem atravessar o chão, fica de costas 0,8 s (pequeno quique e perninhas
  mexendo) e se apaga em brasas âmbar em 0,7 s. Sem chão embaixo, some em 2,5 s. Pose `_caido` opcional.
- Teste: `test/test_contato.tscn` (pés de cada pose e desfecho de cada bicho).

## O Cururu
Sapo velho e mudo, um por área. Não é inimigo: não fere, não leva bicada e não dá itens. Ele olha para um detalhe que
conta a história ou guarda algo (uma pena, o nicho sem nome, a bromélia apagada, um mural). De perto, uma poeira de luz
sai dos olhos dele e o detalhe brilha num anel. Com o Assobio, ele pisca e a câmera vai até o detalhe e volta. Só na
primeira vez, uma frase explica quem ele é. Código em `scripts/objects/cururu.gd`, lugar e alvo em `cururus` no layout.

## Poderes (cantos)
- Assobio: pulso de som em círculo. Acorda plataformas dormentes, revela ecos, atordoa bichos pequenos. Na luta da Fenda vira contracanto (ritmo).
- Planar: segurar o pulo no ar abre as asas, queda lenta.
- Raiz-gancho (fase 2, docs/07): lança uma raiz até um nó brilhante e é puxada até ele. Só fica pendurada enquanto
  o botão do gancho está seguro (decisão do Jean, 19/12); solto, ela termina a viagem e cai (o pulo até 0,18 s depois
  de soltar pendurada ainda dá o impulso, para o polegar deslizar do gancho ao pulo). Pendurada, ela balança
  como pêndulo (esquerda e direita dão embalo, a chegada já traz o giro do puxão) com os sprites dela de planar e de
  agarrar; o pulo solta com o embalo do balanço (`BALANCO_SOLTA` 0,7). O Assobio revela nós escondidos. Valores em docs/07, "Implementado".
- Mergulho (Gota-mestra, docs/13): nada em todas as direções enquanto houver ar (20 s; eram 12, curto demais, pedido
  do Jean 20/12); bolhas de ar devolvem o fôlego. Debaixo da água o pulo é uma braçada para cima e segurá-lo leva
  até a tona; na tona o pulo tira da água.
- Lume evoluída (docs/15): depois de vencer o Boitatá ela é a ave branca dos ecos, com todos os movimentos
  (quadros em `assets/art/garca`, um para cada quadro da Lume). A bicada vale 2 de dano e alcança 70 px (era 44).
- Brasa (Brasa-mestra, docs/14): queima espinhos e teias por 3 s; gasta 1 de luz, que volta em 10 s.
- Água funda (área 2): devolve ao último chão seguro e apaga 1 de luz.

## Sistemas
- Luz da lamparina = vida (5 pontos). A lamparina enfraquece visualmente conforme perde pontos.
- Penas reacendem a lamparina (definido pelo Jean em 2026-12-12): a cada 4 penas, +1 de luz máxima
  (a luz enche e a lamparina dá um clarão). Começa em 5 e chega a 10 no fim do jogo, para enfrentar o
  Boitatá: 20 penas no jogo todo. A fase 1 tem 6 (dá 1 chama; as 2 que sobram contam para a próxima).
  A pena dourada é outra coisa: libera o Planar e não conta. O Registro mostra quantas faltam.
- Última chama: com 1 de luz, a chama do canto da tela pulsa (20/12).
- Regra do canto: notas do canto estrangeiro apagam luz temporariamente (mecânica-assinatura, na luta da Fenda).
- Pouso: lamparinas de pedra salvam e recuperam. Morte volta ao último Pouso mantendo itens/ecos.
- Corrida (pedido do Jean, 20/12/2026): sem botão. Quem anda 0,6 s para o mesmo lado ganha velocidade, de 220 px/s até
  20% a mais; cada chama que as penas devolvem soma 6%, até 50% (330 px/s) com as 20 penas. Parar, virar ou bater numa
  parede recomeça; o pulo não. No ar o excesso se perde (260 px/s²): o salto cresce no máximo uns 25 px, para os vãos
  que pedem Planar e gancho continuarem fechados.
- Mapa (pedido do Jean, 20/12/2026; `scripts/ui/mapa.gd`): o mundo inteiro, uma cor por área, com a silhueta de cada sala
  tirada do layout. Só aparece o que foi visitado; a sala vizinha fica em sombra. Arrastar, aproximar (4 níveis), "Ir à
  Lume", posição da Lume e símbolos que ligam e desligam, marcas do jogador (toque no mapa, até 20), legenda e contagem
  da área e do jogo. Abre na pausa ou direto com M (botão de seleção no controle). Lugar e cor: `mapa` em `data/areas.json`.
- Registro: itens (20), penas (20), ecos (12) e murais (6), com o que falta. Opção de desligar o tremor da câmera.
