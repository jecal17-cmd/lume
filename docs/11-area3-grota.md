# 11 - Área 3: Grota de Pedra (SPOILERS)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Escrito em 20/12/2026 a partir do `roteiro-narrativo.md` e do plano 8b do Jean. Valores para afinar jogando. O layout
(`data/grota_layout.json`) manda; este texto explica o porquê.

## Resumo
- **Ambiente:** caverna de calcário, fria e alta, com colunas, fios de água e nichos em forma de bico. Cinza-azulado com
  musgo verde; o quente é só uma bromélia rara.
- **Pergunta que responde:** houve um povo, os Cantadores, e muitas chamas. **Pergunta que abre:** de quem é o nome que
  ninguém apagou?
- **Poder novo:** nenhum. É o primeiro labirinto grande de gancho e Planar.
- **Chefe:** o Curupira, guardião da Grota. **Penas:** 2 (`pena_colunas`, `pena_fenda_vento`).
- **Entrada:** passagem atrás do ninho do socó (M12), depois de `mangue_curado`.

## Salas
| Sala | Telas | O que acontece |
|---|---|---|
| G1 Garganta de pedra | 2x2 | Descida em ressaltos. Pouso 1 |
| G2 Corredor das pegadas | 3x1 | As primeiras pegadas. Caracol e grilo |
| G3 Poço das colunas | 2x2 | Subida com nós. Pena das colunas |
| G4 Salão dos Cantos | 2x2 | Nichos de bico com nomes apagados, mural, eco da roda, verso incompleto, Cururu, Pouso 2, atalho |
| G5 Rio de pedra | 3x1 | Corrente de nós sobre a água |
| G6 Três bocas | 2x2 | Três passagens com pegadas. A certa é aquela em que os dedos apontam para fora: ele entrou de costas |
| G7 Vento frio | 2x2 | Queda grande, cipó de volta, pena do vento frio |
| G8 Galeria dos nomes | 3x1 | Pouso 3, aranhas-chicote |
| G9 Cisterna | 2x2 | Eco da lamparina, apito de pedra, atalho de volta ao Salão |
| G10 Passos na poeira | 2,5x1 | Silêncio e pegadas por todo lado. Pouso 4 |
| G11 Clareira de pedra | 2x1 | Curupira |
| G12 Chaminé | 1x2 | Subida para a luz das copas (Mata das Copas) |

## Bichos
| Bicho | Comportamento | Vida | Assobio |
|---|---|---|---|
| Caracol-de-pedra | Fecha-se na casca com a Lume perto e reabre; só leva bicada de fora | 2 | Fecha 3 s e a casca vira degrau |
| Grilo-da-gruta | Cego, ouve: agacha 0,4 s e salta | 1 | Atrai: salta para onde ouviu |
| Aranha-chicote (amblipígio) | Aviso de 0,4 s e chicote de 190 px; depois cansa 1 s | 2 | Tonta por 2 s |
Reaproveitado: morcego (`variante` grota).

## Curupira
Ele vê a lamparina e pensa que é mais um que veio levar os nomes. Os pés virados para trás são a luta inteira:
1. Some na poeira e deixa uma trilha. Os dedos apontam para um lado; ele vem do **outro**. Sair da corrida (esquiva,
   pulo ou nó), ele bate na pedra e fica tonto 2 s. Três bicadas.
2. Duas trilhas, uma falsa: o Assobio acende a verdadeira. Corre ida e volta, e pedras caem. Três bicadas.
3. Ele assobia. A Lume responde com a mesma voz dos nomes da pedra. Ele limpa o último nicho: o nome não foi apagado.
   Tela final da área: "De quem é o nome que ninguém apagou?".
Não morre. Curado (`grota_curada`), fica sentado ao lado do nicho.

## Narrativa no motor (vale para todas as áreas)
- `murais` ({id, x, y}; texto em `data/murais.json`, com `depois` quando a `flag` é verdadeira; pintura em
  `assets/art/murais/<id>_placeholder.jpg`), `cururus` ({id, x, y, olha}), ecos com `lembranca` e `cena` em `data/ecos.json`.
- Grupo `pistas` (`pista_ativa()`): a lamparina pulsa perto do que ainda não foi visto.
- Grupo `ouvintes` (`ouvir_assobio()`): quem reage ao Assobio sem ser bicho, eco ou nó.

## Testes
`test_grota` e `python tools/alcance.py grota --com planar,gancho --volta` (`--volta`: de todo lugar se volta ao começo).
