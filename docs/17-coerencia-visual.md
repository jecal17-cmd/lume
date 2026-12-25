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

## R7 repintada (aplicada no ramo)
Gemini (Hélio, 4:3), conversa nova por painel, só com o molde de `cena.py molde r7` + imagem de estilo (R1, R6, R8).
Dar ao Gemini a pintura antiga junto com o molde faz ele copiar a antiga (neon azul); sem ela o estilo muda e o
layout fica como o molde. O painel 0_1 usou `cena.py entrada` (faixa de cima já pintada). Física confere (`conferir.jpg`):
topos e tábuas a até ~40 px da linha; uma tábua pintada a mais na esquerda, sem física (decoração). `test_runner`,
`test_cenas`, `test_contato` e `alcance.py raizes` OK. A pintura antiga fica no git. Resolução: 1152x864 por painel
(sobe para 2304), mais mole que as outras salas (2304 nativo); se o Jean aprovar, refazer em 2K.

## Pendente (precisa de tempo de Gemini; cada painel é uma conversa nova)
- Mangue: M5→M6 e M6→M7 (mata fechada para lago aberto) e M1→M2 (bonsai aberto para mata). Proposta: repintar as bordas
  da M6 (e a direita da M1) com franja de mangue alto da mata, para a mata "abrir" em clareira; ver `emendas_m_depois.jpg`.
- Avaliar M11 e R6 (mais claras que as vizinhas) depois do ajuste de tom.
- `harmonizar.py` lê as peças do HEAD: rode de novo só a partir de um commit base sem o ajuste, senão aplica duas vezes.

## Atualização 21/12 (M6 e M1)
- M6: franjas de floresta de mangue nas pontas esquerda e direita (edição no Gemini, 16:9, mescla com máscara; centro, plataformas e física intactos). Emendas M5→M6→M7 agora vão floresta → raízes na água → floresta.
- M1: ponta direita abre em floresta densa (mesma receita, só a metade direita acima da margem), para a entrada na M2.
- Testes: test_runner, test_cenas, test_contato, test_mangue, test_gancho, test_bichos_mangue, test_soco = 0 falhas; alcance do Mangue OK.
- Não rodar tools/harmonizar.py de novo (lê do HEAD, que já contém peças harmonizadas).

## Revisão com capturas do jogo (22/12)
- O ramo anterior já estava na main (210728d). Nova revisão em `claude/coerencia-passagens-2`.
- Capturas do jogo em 29 passagens (fim da sala A ao lado do começo da B) mostraram M5 e M7 bem mais escuras e azuis que o resto do Mangue. Ajuste: luminância levantada (gama 0,8) e croma reduzido a 90% da média das salas M3, M4, M6, M9 e M10 (nas pinturas de M5 e M7 inteiras). M6 voltou à versão da main (sem o escurecimento das pontas).
- Atenção: rodar `godot --headless --import` antes de capturar; a captura usa a textura em cache.
- Pendente: M5→M6 e M1→M2 ainda trocam de composição (mata fechada contra lagoa aberta); só repintura no Gemini resolve.
- M6 (22/12): pontas esquerda e direita repintadas no Gemini como mata de mangue ao nível do olho (esquerda e direita 40%, centro, galhos e chão intactos). M1: ponta direita escurecida e adensada, croma/luminância casados com a esquerda da M2. Capturas do jogo em /mnt/project-files/coerencia/jogo/passagens_mangue_v3.jpg.

## Regra de fluidez (Jean, 25/12/2026)
Todos os personagens se movimentam como a Lume e o andar dela: ciclo contínuo de 12 a 18 trocas de quadro por
segundo, corpo movido por código a cada quadro (ângulo, posição, velocidade) e poses só para asas, cauda, patas e
lanterna. Sem "stop motion" e sem mistura transparente entre poses. Conferir em vídeo do jogo a 30 fps ou mais.
