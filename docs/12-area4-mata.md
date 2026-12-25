# 12 - Área 4: Mata das Copas (SPOILERS)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Escrito em 20/12/2026 a partir do `roteiro-narrativo.md` e do plano 8b. O layout (`data/mata_layout.json`) manda.

## Resumo
- **Ambiente:** o alto da floresta, à noite, com lua fria e neblina entre os galhos. Galhos largos, tronco oco,
  bromélias. Só uma bromélia de brasa, apagada.
- **Pergunta que responde:** uma ave grande cuidava de Lume, e a lamparina era dela. **Pergunta que abre:** quem dormia
  no ninho menor?
- **Poder novo:** nenhum. Mundo vertical e aberto para Planar e gancho.
- **Chefe:** Saci-redemoinho. **Penas:** 2 (`pena_copa_alta`, `pena_bromelia`).
- **Entrada:** alto da Chaminé (G12), depois de `grota_curada`.

## Salas
| Sala | O que acontece |
|---|---|
| C1 Boca das copas | Do chão da mata ao galho alto. Pouso 1 |
| C2 Ponte de galhos | Galhos sobre o vazio, com nós entre eles |
| C3 Ninhos em fileira | Ninhos vazios virados para o fundo, Cururu e a bromélia apagada, eco do pouso, pena no alto. Pouso 2 |
| C4 Tronco oco | Subida por dentro da árvore, mural |
| C5 Mar de folhas | Planeio longo de nó em nó |
| C6 Copa do vento | Subida em zigue-zague, casca de ovo costurada, atalho para C3. Pouso 3 |
| C7 Queda das bromélias | Descida com volta pelos nós, pena atrás das bromélias |
| C8 Cigarras mudas | Cigarras e cobra-cipó. Pouso 4 |
| C9 Redemoinho | Saci |
| C10 Galho que desce | Eco do primeiro voo, saída para o Manguezal das marés |

## Bichos
| Bicho | Comportamento | Vida | Assobio |
|---|---|---|---|
| Louva-a-deus | Parado é folha (não fere nem leva bicada). Aviso 0,45 s, bote, 1 s recolhendo | 2 | Mole por 2 s |
| Cigarra muda | Treme 0,5 s e voa reto para onde a Lume estava; volta ao pouso | 1 | Tenta cantar e trava 3 s |
| Cobra-cipó | Igual a um cipó. Encolhe 0,45 s e dá o bote para baixo; pende cansada 1,2 s | 2 | Enrola-se no galho 3 s |

## Saci-redemoinho
Ele gira para manter folhas sobre o ninho menor: não quer que ninguém veja que está vazio.
1. O redemoinho atravessa a arena duas vezes e puxa a Lume. Depois ele some em três montes de folhas: um respira e
   mostra a ponta do gorro. Três acertos. O monte errado só empurra.
2. Dois redemoinhos, um só de folhas. Os montes trocam de lugar três vezes; o Assobio faz o verdadeiro responder.
3. O vento leva o gorro. A Lume o devolve. Ele sopra as folhas e o ninho menor aparece, com uma marca redonda de
   lamparina no musgo. Curado em `mata_curada`.

As lutas das áreas 4 em diante estendem `scripts/objects/luta_chefe.gd`, com o corpo `scripts/enemies/chefe_corpo.gd`.

## Testes
`test_mata` e `python tools/alcance.py mata --com planar,gancho --volta`.
