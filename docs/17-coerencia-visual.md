# 17 - Coerência visual entre as salas (21/12/2026)

Pedido do Jean: revisar as imagens das salas, dar coerência e emendas bem definidas; repintar no Gemini se preciso.
Folhas de antes e depois em `/mnt/project-files/coerencia/` (`folha_*_antes`, `emendas_*_antes` e `emendas_*_depois`).

## Diagnóstico (32 salas: Raízes, Mangue, Grota)
- Cor média parecida entre as áreas. O que destoa é brilho e estilo na passagem de uma sala para a vizinha.
- Mangue: salas de lago aberto (M1, M3, M6, M10 a M12) alternam com mata fechada (M2, M4, M5, M7); M6 e M11 muito mais claras que as vizinhas.
- Raízes: R7 (selva azul saturada, sat. 0,62 contra 0,3 a 0,4 das outras) e R6 clara parecem de outra mata.
- Grota: coerente.

## Aplicado: `tools/harmonizar.py`
Só tom, não mexe em desenho nem física. Para cada emenda lateral (salas vizinhas lado a lado) mede média e desvio por
canal numa faixa de 400 px de cada lado, define o alvo no meio e puxa cada pintura até ele, peso 0,8 na borda e 0 a
1400 px para dentro. Lê sempre as peças do HEAD (idempotente). Pula emendas que mudam de propósito (M7-M8 e M8-M9,
R3-R4 e R4-R5). Emendas verticais não entram. Testes: `test_runner`, `test_cenas`, `test_contato` com 0 falhas.

## Pendente (precisa de escolha do Jean)
- R7: repintura no Gemini (Hélio, 1:1, referência = R7 + R1/R6/R8) deu o estilo certo, mas o layout andou: o vão central
  ficou com ~15% da largura (era 50%) e surgiram prateleiras de pedra. Um pedido de correção na mesma conversa não gera
  imagem; é preciso conversa nova com o molde de `cena.py molde r7`. Não aplicada.
- Emendas de estilo (não só de tom): M1 para M2 (bonsai aberto para mata fechada), M5 para M6 e M6 para M7 (mata para lago).
