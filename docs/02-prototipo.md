# 02 - Protótipo (escopo)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Uma área (Raízes), dois poderes (Assobio, Planar), um mini-chefe (a Fenda, na semana 6).
40-60 minutos de jogo (salas 1-6 aumentadas em 2026-12-12, a pedido do Jean). Não entra: outros poderes, áreas, chefes, Boitatá, mapa completo, final da história.

## As 8 salas
Tamanhos (uma tela = 1920x1080): sala 1, 2 telas; sala 2, 3 telas; sala 3, 1,5 x 2 (alta); sala 4, 2 x 2
(alta); salas 5 e 6, 3 telas cada; salas 7 e 8 como estavam. Bichos das Raízes: ver docs/01.
1. Despertar - ensina andar e pular. Depois dos dois degraus, um morro de raiz sobe até um galho; dali
   se vê o alto da raiz com uma pena, que só se alcança planando (volta, depois do Planar).
2. Pena sem dono - Pouso 1, primeiro item, um buraco pequeno para pular, dois sapos e um besouro.
   No fim, bem no alto, uma laje com uma pena: só se chega pela passagem rachada do poço.
   Fase 2: a plataforma alta da sala ganha um nó de raiz; com o Raiz-gancho chega-se a ela, e ali fica a
   pena 6 da área 2 (docs/07).
3. Poço das raízes (alto) - na entrada, o eco da ave de luz ensina o Assobio (aparece só de chegar perto);
   depois 12 plataformas dormentes sobem em zigue-zague, com duas aranhas no caminho. No meio, uma parede
   rachada (o Assobio a derruba) leva ao alto da sala 2. No topo, um descanso de raiz com uma lacraia
   e a saída alta.
4. Primeiro eco (alta) - entra-se pelo alto; uma escada de galhos desce até o chão (degraus de 110 px,
   dá para subir de volta), passando por uma raiz com uma lacraia. No chão, a marca na parede de pedra
   rachada, revelada pelo Assobio: o eco guarda a lembrança das duas aves (a ave de luz e a pequena
   cantando juntas). Embaixo da entrada, raízes (três bicadas) guardam um canto com uma pena.
5. Corredor dos besouros - combate. O alto da sala é tomado por raízes: um labirinto de três corredores
   (chão para a direita, o do meio para a esquerda, o de cima para a direita), dois besouros em cada, com
   150 px de altura (não dá para pular o besouro). No corredor do chão, uma fila de formigas que só se
   passa com o Assobio; no do meio, uma lacraia que atravessa as raízes. Degraus vazados ligam os
   corredores e, no poço da saída, fazem o caminho de volta. Pena dourada libera o Planar no final.

Morcegos (ver 01) vivem nas salas 7 e 8.
6. Vão largo - três vãos: o primeiro e o último só planando (uma pena no meio do último); o do meio
   tem um galho com uma taturana, que se passa pulando. Um sapo em cada lado do meio.
7. Atalho e Pouso - atalho de volta à sala 1, Pouso 2. O atalho começa fechado por raízes nas
   duas pontas; três bicadas deste lado o abrem para os dois sentidos. Entre o Pouso e o atalho
   há a Descida das raízes (subterrânea, na mesma sala: a câmera desce acompanhando a Lume, sem trocar de quadro, e um só fundo pintado vai da floresta ao fundo do poço): degraus que descem pela parede da esquerda e, no
   fundo, um vão largo que só o Planar atravessa, com degraus para subir do outro lado (por onde também se
   volta à superfície). Uma aranha desce da beira para os degraus da esquerda. No fundo há um túnel até a sala 8, com um
   tatu-bola rolando, que fica sob a floresta. De lá já
   se ouvem raízes, madeira e pedra batendo: a presa tentando se soltar, sem canto.
8. Câmara da Fenda - sala do mini-chefe (v0.1 termina na pergunta). Na parede da esquerda há um eco
   num galho muito alto, visível e fora de alcance: só se chega lá com um poder de depois (Raiz-gancho).
   Fica para a próxima fase; nesta, a Lume só percebe que ele existe.
   Fase 2: um nó de raiz brilhante leva a esse galho com o Raiz-gancho. A rachadura da Fenda vira a
   entrada do Mangue Calado (área 2, docs/07).

## Silhueta das salas
Sala 1: ninho de raiz, dois degraus para ensinar o pulo e o atalho visível, ainda fechado. Sala 4:
parede rachada atrás do eco. Sala 5: teto baixo. Arcos de raiz nas passagens.

## Fundos
As salas 3, 5, 6 e 8 têm arte própria (poço, túnel de raízes, abismo, caverna com a rachadura). Nas outras,
as flores em brasa do fundo ficam apagadas e só reacendem um pouco perto da lamparina. Na sala 7,
penas de rouxinol e notas violetas apagadas no chão anunciam a Fenda.

## Fluxo
Título -> 8 salas -> mini-chefe -> pergunta sem resposta -> "Fim do protótipo".

## Mini-chefe da Fenda (implementado no v0.9)
Uma criatura pequena está presa na Fenda, visível na sala. Quando a Lume tenta soltá-la, chega um
igual dela (um rouxinol maior, outro indivíduo) e enfrenta a Lume.
Fase 1: pulsos de canto que apagam luz. Fase 2: Lume assobia no ritmo (3 afinações).
Final: libertar a presa da Fenda e avisar que o canto apaga as chamas. O canto da presa NÃO volta
nesta luta. O igual não morre e fica na floresta. Curar, não destruir.

Como funciona no jogo (scripts/objects/fenda_luta.gd, valores no topo do arquivo):
- Início: a Lume bica as raízes da presa (o ícone do botão aparece perto). As raízes estalam, um grito
  responde de longe, o semelhante mergulha e pousa entre as duas (pose de ameaça) e só então
  raízes brotam do chão e fecham a passagem da esquerda (recolhem para a terra quando a luta acaba) (x=13940, para a arena caber na tela).
- Guarda: três poleiros (raiz baixa, chão, galho alto ao lado da Fenda). Antes de cada onda ele salta
  para outro, em arco de 0,6 s com sombra no pouso. Se a Lume vai até a presa, ele salta para bloquear.
  Bicar fora da hora: ele desvia com um pulinho.
- Avisos: 0,4 s antes de cada nota. Peito baixo = nota grave, grande, rente ao chão (pule). Cabeça
  erguida = nota aguda, pequena, na altura da cabeça (esquive ou pule na hora; decisão do Jean, 19/12). Cada acerto encolhe o brilho da Lume.
- Fase 1: ondas de 3 notas do canto. Nota baixa: pular. Nota alta: na altura da cabeça, esquivar (ou pular na hora). A esquiva passa
  pelas duas. Cada nota que acerta apaga 1 de luz, que volta sozinha em 4 s (se a Lume não morrer antes). Depois de 3 ondas ele desce ao chão
  e cansa por 3 s; cada bicada o faz recuar para um poleiro. São necessárias 3 bicadas (3 ciclos).
- Fase 2 (contracanto): no galho alto, ele canta 1, depois 2, depois 3 notas, 1 por segundo. Cada nota voa até a
  Lume e vira uma vaga em cima dela; cada Assobio no ritmo acende uma (margem de 0,3 s, recarga do
  Assobio 0,5 s só nesta fase). As notas têm tons diferentes e o Assobio responde no mesmo tom. A
  primeira afinação não tem limite de tempo. 3 luzes acima dele marcam as afinações. Errar: leva uma onda e repete a mesma afinação.
- Final: o terceiro Assobio solta as raízes e a presa corre para o semelhante. A explicação é encenada
  no jogo: a Lume ergue a lamparina, uma nota violeta passa e a chama encolhe, o semelhante olha e baixa
  as asas. Depois a ilustração (cena_final_fenda) e a pergunta "O que houve com os cantos dos animais dessa floresta?".
  Fica salvo (fenda_curada); de volta à sala, os dois dormem no galho alto.
- Ele não tem vida e não morre. No topo da tela, 3 penas mostram o progresso: "Bique quando ele cansar"
  (uma pena acende a cada bicada) e, na fase 2, "Responda o canto no ritmo" (penas douradas, uma por afinação).
- Morrer durante a luta volta ao Pouso e a luta recomeça do zero.
