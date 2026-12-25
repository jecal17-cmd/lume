# Área 5: Manguezal das marés

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Entrada: a descida do fim da Mata das Copas. Poder novo: **Mergulho** (Gota-mestra, n3). Guardiã: a **Iara das marés**.
Dados em `data/mares_layout.json`; teste em `test/test_mares.tscn`; alcance: `python tools/alcance.py mares --com planar,gancho --volta`.

## Salas
| Sala | Nome | O que ensina ou guarda |
|---|---|---|
| n1 | Barra do mangue | Pouso; água que ainda devolve a Lume, gancho por cima |
| n2 | Raízes na maré | travessias longas de gancho |
| n3 | Poça da gota | Pouso; Gota-mestra; o único caminho é para baixo |
| n4 | Fundo claro | nadar com calma; bolsas de ar; águas-vivas; eco |
| n5 | Túnel das ostras | desviar de moreias; ostras dão ar |
| n6 | Salão da maré | a maré sobe e desce: na cheia se nada até o alto, na vazante o mural aparece. Pouso, mural, Cururu, concha muda |
| n7 | Canal das conchas | pena no fundo |
| n8 | Jardim afogado | pena e eco; Pouso antes da luta |
| n9 | Praia da Iara | luta |
| n10 | Rio que seca | escama morna; saída para o Sertão |

## Maré
Todas as águas com `mare: [y da cheia, y da vazante]` sobem e descem juntas: 12 s cheia, 9 s vazia, 3,5 s para virar
(`agua_funda.gd`). O `alcance.py` usa a cheia. Nada obrigatório depende de acertar o minuto: esperar sempre resolve.

## Bichos
| Bicho | O que faz | Assobio |
|---|---|---|
| Água-viva | sobe e desce no caminho; o bico não adianta | acende, murcha e desce por 3 s |
| Moreia | sai do buraco depois de meio segundo de aviso; recolhe devagar (hora da bicada, 2 de vida) | some no buraco por 3 s |
| Ostra-sino | abre e fecha; aberta, morde | solta uma bolha que enche o fôlego |

## Iara
Ela canta com a voz de outra ave. Ninguém bica ninguém.
1. O canto puxa a Lume e três jatos sobem onde ela está. Depois a Iara canta 2 ou 3 notas, e a Lume responde no mesmo ritmo.
2. A maré cobre a praia. A Iara atravessa a água duas vezes, com aviso, e o contracanto tem 3 ou 4 notas.
3. A última bolha sai inteira. A Lume assobia para ouvir o canto que está dentro, e a Iara o solta.
   Pergunta que fica: "Para onde levaram os cantos?"

Errar a resposta não fere nem tira progresso.
