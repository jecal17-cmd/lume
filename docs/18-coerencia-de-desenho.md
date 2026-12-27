# Coerência de desenho entre salas (22/12/2026)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Critério do Jean (22/12): o problema nunca foi cor. É o desenho: proporção das árvores em relação à Lume, altura da vista, tipo de vegetação/raiz/chão, e toda mudança de cenário precisa de uma transição visível (entrada de caverna, mudança gradual de bioma, subida ou descida).

Método: capturas do jogo (test/captura.tscn, depois `godot --headless --import`) do fim de cada sala (x = borda - 30) e do começo da seguinte, coladas em tira contínua 1:1. A Lume tem cerca de 200 px de altura no jogo (100 px na tira reduzida).
Tiras: /mnt/project-files/coerencia/tiras/.

## Mangue (fundo no nível da lama; Lume ~200 px)
| Sala | Árvores | Raiz | Chão/água | Veredito |
|---|---|---|---|---|
| M1 | bonsai-mangue, 4 a 5 Lumes | aérea, alta | barranco de terra, lagoa | referência |
| M2 | troncos largos, copa alta, 8 a 10 Lumes | aérea grossa | lama e riacho | escala já maior |
| M3 (fim) | mangue de copa larga, ~5 Lumes | aérea | água rasa, margem | referência |
| M4 | troncos de 15+ Lumes, raiz de sapopema no chão | enterrada/de contraforte | musgo, samambaia | floresta, não mangue |
| M5 | troncos de 12+ Lumes, copa fechada | enterrada | samambaia, pedra | floresta, não mangue |
| M6 | mangues ~5 Lumes, árvore central | aérea na água | lagoa, margem | referência (com as pontas novas) |
| M7 | troncos de 15+ Lumes | enterrada | samambaia, margem | floresta, não mangue |
| M8/M9 | toca por baixo / saída | | | mudança de propósito, ok com a transição da toca |

Passagens que quebram o critério: M3→M4, M4→M5, M5→M6, M6→M7 (de mangue baixo para floresta alta e de volta), e M2→M3/M1→M2 em menor grau (escala dos troncos).

## Raízes
R1→R2 contínua. R2→R3 desce o poço (ok). R3→R4 (parede de rocha para tijolos), R4→R5 (tijolos para oco de raiz) e R5→R6 (oco interno para penhasco aberto) trocam de ambiente sem elemento de entrada. R6→R7→R8 contínuas (penhasco, queda d'água, caverna).

## Grota
Pedra, névoa e arcos de rocha nas emendas, escala uniforme. Pontos a olhar: G3→G4 (muro de tijolos aparece de repente) e G9→G10 (fundo muito lavado).

## Plano
Ver mensagem na thread. Este documento é a base; não mexe na main.

## Andamento (22/12): M5 repintada como mangue baixo
- M5 refeita inteira no Gemini (7 painéis, vista na altura da água, árvores baixas de raiz aérea, ≤30% da altura do painel).
  Cada painel recebeu a faixa pintada do vizinho (corrigido o script: a faixa vinha da pintura antiga).
- `aguas` da M5 desceram de y 2090 para 2140 (linha d'água pintada ≈ 2150). Chão físico já batia com as ilhas pintadas.
- Aros do gancho da M5 voltaram a ser os do jogo (`pintado` removido): os antigos estavam pendurados em copas altas que não existem mais. Falta pintar os aros pendurados em galhos baixos.
- Testes Mangue (runner, contato, cenas, mangue, gancho, bichos_mangue, soco) falhas=0; alcance OK.
- Emendas ainda quebradas: M4→M5 (M4 com raízes gigantes), M5→M6 (M6 escura, raízes grandes), M6→M7 (floresta).

## Andamento (22/12, parte 2): M4, M7 e pontas da M6
- M4 repintada como mangue baixo (chão de lama contínuo; troncos-plataforma refeitos a partir da pintura).
- M7 repintada em 8 painéis (canal de maré com mangues baixos, ilhotas e toco como plataforma); nós do gancho voltaram a usar o aro do jogo (`pintado` removido) até pintarmos aros em galhos baixos.
- M6: só as pontas foram repintadas (esquerda x<~1750, direita x>~2300 do mundo da sala). Mangue baixo que cresce em névoa até a árvore gigante; o meio (árvore, galhos, ponte) ficou como estava. Chão e linha d'água na mesma altura de M5 e M7.
- Receita Gemini: molde com a tira pintada do vizinho no canto; para a ponta direita da M6 espelhar o molde (tira do vizinho à esquerda) e espelhar o resultado. O Gemini tende a pintar o chão ~8% mais alto que o molde: deslocar a pintura para baixo ao montar. Às vezes ignora a tira: misturar a borda com o painel vizinho (rampa de 25%).
- Pendente: tom da M3 (escura) contra a M4 (clara); M2; toca M7→M8; aros do gancho pintados; entradas nas Raízes.

## Andamento (22/12, parte 3): emendas M3→M4, M7→M8, R5→R6, R7→R8
- M4: começo repintado (galho pendurado da M3, névoa escura clareando para lama e mangue baixo).
- M7→M8: fim da M7 com margem seca e boca da toca sobre o chão (Jean: a entrada não pode se misturar com a água; a água ficou só na ponta esquerda, mais baixa).
- R6: começo repintado como saída da árvore oca (da R5) para a falésia; a pintura nova foi deslocada para o chão pintado ficar na linha física.
- R7: boca de caverna em arco na parede direita, em cima da laje mais baixa, que leva à R8.
- Receita: o Gemini ignora a posição horizontal de vãos do molde: usar a pintura nova só onde a física bate e misturar o resto com a antiga (rampa de 20 a 40%). Para uma peça só de mudança (caverna), mandar a pintura inteira e pedir "uma mudança" e colar apenas a região.
- Pendente: sala 2 (escala dos troncos), aros do gancho pintados em galhos baixos (M5/M7), Grota G3→G4 e G9→G10.

## Andamento (22/12, parte 4)
- Raízes R3→R4 (rocha→parede de tijolo) e R4→R5 (parede→porta em arco) repintadas; Grota conferida sem mudança.
- M9 a M12: a arte existe e está coerente (as tiras escuras vinham da captura: M10 e M11 são empilhadas, M12 é sala separada, M13 não tem arte).
- Sala 2 (M2) inteira repintada como mangue baixo (7 painéis, `docs/arte/cenas/m2/pintado_*_0.png`): mesma escala de árvores da M1 e da M5, raízes aéreas altas, chão e vãos no mesmo lugar da física.
  O vão do painel 2, o galho do painel 3 e o galho longo do painel 6 batem com os blocos do JSON; só os dois nós do gancho (`no_m2_a`, `no_m2_b`) foram movidos para os cipós pintados (11307,1800 e 11925,1525).
- Pendente: o começo da M3 (depois da M2) ainda é a floresta escura de troncos altos; precisa de transição desenhada (vegetação mudando aos poucos) ou repintura. Aros do gancho pintados na M5 e na M7.
- Gemini: erro "limite de chamadas" se resolve mandando "Try again" na mesma conversa; checar se a imagem veio 1152x864 (às vezes sai 3:4); o limite diário chegou a ser atingido às 08:27 BRT e reiniciou 08:32.

## Andamento (22/12, parte 5): o que o Jean achou jogando na sala 2 e por que a conferência não pegou
- Sombra no toco: os painéis 0 e 1 da sala 2 não continuavam um ao outro (árvores e toco repetidos em alturas diferentes, 44 px pintados) e a mistura da emenda fazia o toco dobrar. Agora o painel 0 recebe o painel 1 a partir da emenda (24 px de mistura, `pintado_0_0.png`).
- Andando na água: o chão da sala 2 estava 25 px acima da lama pintada nos painéis 2 a 6 e 15 px abaixo nos painéis 0 e 1; as toras e os vãos eram mais largos que o desenho. Chão da esquerda virou polígono que segue a lama, vãos e toras seguem o desenho.
- Parede escura no alto da entrada: bloco de parede da sala 1 (x 3840, altura 1700) era desenhado com a textura antiga por cima da sala 2; agora é só física.
- Por que passou: `test_contato` compara o sprite com o bloco, nunca com a pintura, e a conferência visual era em escala pequena. Conferir com quadriculado em mundo (`/home/user/work/prof.py` e recortes com régua, não versionados) e capturas 2340x1080 com `--debug-collisions`.
- Regra nova: depois de deslocar um painel, medir o desvio com os vizinhos (`ov.py`: dy e diferença nas faixas de sobra); diferença alta ou dy ≠ 0 vira objeto duplicado na emenda.
