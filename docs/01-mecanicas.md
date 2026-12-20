# 01 - Mecânicas

## Movimento (valores iniciais, ajustar no celular)
- Correr: 220 px/s, aceleração curta. Digital no toque.
- Pular: altura variável (segurar = mais alto), coyote time 0,10 s, jump buffer 0,12 s.
- Esquivar: dash curto com i-frames, recarga 0,5 s.
- Escalar: cipós e raízes (agarrar automático dentro da área). No cipó a Lume fica no eixo dele (esquerda e direita
  só viram) e, ao chegar no alto, sobe sozinha ao galho de cima (desde 19/12).
  Animação própria (proposta de 20/12, ainda não aprovada para a main): 6 quadros subindo e 6 descendo, com os pés
  alternando no eixo do cipó (`lume_subir_*` e `lume_descer_*`).
- 2,5D: jogo 2D com 3-4 camadas de parallax, névoa e luz.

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

## Poderes (cantos)
- Assobio: pulso de som em círculo. Acorda plataformas dormentes, revela ecos, atordoa bichos pequenos. Na luta da Fenda vira contracanto (ritmo).
- Planar: segurar o pulo no ar abre as asas, queda lenta.
- Raiz-gancho (fase 2, docs/07): lança uma raiz até um nó brilhante e é puxada até ele. Só fica pendurada enquanto
  o botão do gancho está seguro (decisão do Jean, 19/12); solto, ela termina a viagem e cai. Pendurada, o pulo solta
  com impulso. O Assobio revela nós escondidos. Valores em docs/07, "Implementado".
- Mergulho, Brasa: DEPOIS.
- Água funda (área 2): devolve ao último chão seguro e apaga 1 de luz.

## Sistemas
- Luz da lamparina = vida (5 pontos). A lamparina enfraquece visualmente conforme perde pontos.
- Penas reacendem a lamparina (definido pelo Jean em 2026-12-12): a cada 4 penas, +1 de luz máxima
  (a luz enche e a lamparina dá um clarão). Começa em 5 e chega a 10 no fim do jogo, para enfrentar o
  Boitatá: 20 penas no jogo todo. A fase 1 tem 6 (dá 1 chama; as 2 que sobram contam para a próxima).
  A pena dourada é outra coisa: libera o Planar e não conta. O Registro mostra quantas faltam.
- Regra do canto: notas do canto estrangeiro apagam luz temporariamente (mecânica-assinatura, na luta da Fenda).
- Pouso: lamparinas de pedra salvam e recuperam. Morte volta ao último Pouso mantendo itens/ecos.
- Mapa simples: salas visitadas. Registro: ecos e itens.
