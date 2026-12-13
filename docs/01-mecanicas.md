# 01 - Mecânicas

## Movimento (valores iniciais, ajustar no celular)
- Correr: 220 px/s, aceleração curta. Digital no toque.
- Pular: altura variável (segurar = mais alto), coyote time 0,10 s, jump buffer 0,12 s.
- Esquivar: dash curto com i-frames, recarga 0,5 s.
- Escalar: cipós e raízes (agarrar automático dentro da área).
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

## Poderes (cantos)
- Assobio: pulso de som em círculo. Acorda plataformas dormentes, revela ecos, atordoa bichos pequenos. Na luta da Fenda vira contracanto (ritmo).
- Planar: segurar o pulo no ar abre as asas, queda lenta.
- Raiz-gancho, Mergulho, Brasa: DEPOIS (não entram no protótipo).

## Sistemas
- Luz da lamparina = vida (5 pontos). A lamparina enfraquece visualmente conforme perde pontos.
- Penas reacendem a lamparina (definido pelo Jean em 2026-12-12): a cada 4 penas, +1 de luz máxima
  (a luz enche e a lamparina dá um clarão). Começa em 5 e chega a 10 no fim do jogo, para enfrentar o
  Boitatá: 20 penas no jogo todo. A fase 1 tem 6 (dá 1 chama; as 2 que sobram contam para a próxima).
  A pena dourada é outra coisa: libera o Planar e não conta. O Registro mostra quantas faltam.
- Regra do canto: notas do canto estrangeiro apagam luz temporariamente (mecânica-assinatura, na luta da Fenda).
- Pouso: lamparinas de pedra salvam e recuperam. Morte volta ao último Pouso mantendo itens/ecos.
- Mapa simples: salas visitadas. Registro: ecos e itens.
