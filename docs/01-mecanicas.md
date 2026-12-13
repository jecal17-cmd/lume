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
- Regra do canto: notas do canto estrangeiro apagam luz temporariamente (mecânica-assinatura, na luta da Fenda).
- Pouso: lamparinas de pedra salvam e recuperam. Morte volta ao último Pouso mantendo itens/ecos.
- Mapa simples: salas visitadas. Registro: ecos e itens.
