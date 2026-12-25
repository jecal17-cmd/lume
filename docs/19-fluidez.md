# 19 - Fluidez: levantamento por personagem (25/12/2026)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Levantamento feito com `python3 tools/levantamento_fluidez.py` (lê o código e conta os desenhos de cada pose). A Lume
é o padrão: 12 quadros em ciclo fechado, 18 trocas por segundo, ritmo preso à velocidade.

## O que já resolvi por código (ramo `claude/regra-fluidez`)
- **Bichos** (`scripts/enemies/bicho.gd`, função `_vida`): parados respiram; andando, o corpo balança no ritmo do passo
  (fase pela distância andada, o pé não patina) e se inclina nos barrancos em torno dos pés; ao pousar amassa e volta
  devagar; no ar estica com a velocidade. Os pés ficam parados no chão (`test_contato` e `test_bichos` passam).
  Ficam de fora, por já terem movimento próprio: lacraia, formigas, maruim, tatu-bola e louva-a-deus.
- **Chefes** (`scripts/enemies/chefe_corpo.gd`, função `_balanco`): respiram em todas as poses (antes só nas de um
  quadro) e balançam no passo quando o corpo anda.
- Vídeo do jogo rodando: `/mnt/project-files/fluidez/` (`test/demo_fluidez.tscn`).

## O que o código não resolve: poucos desenhos por ciclo
O balanço por cima suaviza, mas ciclo de 4 quadros a 4-7 por segundo continua curto. Precisa de desenho novo.

| Prioridade | Personagem e movimento | Hoje | Pedir ao Gemini |
|---|---|---|---|
| 1 | Mapinguari, andar (chefe) | 4 quadros a 3,4/s | ciclo de 12 quadros |
| 2 | Escorpião, chicote, jabuti, caracol, andar | 4 quadros a 4-7/s | ciclo de 8 a 12 quadros cada |
| 3 | Sapo e grilo, salto | 1 desenho de salto | agachar, subir, ar, pousar (4 a 6) |
| 4 | Saci (gira 4, pula 3) e Iara (nada 4, canta 2, parada 2) | poucos quadros | gira e nada em 8 a 12; canta e parada em 4 a 6 |
| 5 | Cobra, moreia, louva-a-deus, bote | 1 desenho | ataque em 4 a 6 quadros |
| 6 | Soco-boi, andar e asas | 4 quadros cada | 8 quadros cada |
| 7 | Medusa, ostra, tatu | 2 desenhos alternados | 4 a 6 quadros de pulsar e abrir |
| 8 | Calango (4 a 14/s), traça (3), fagulha (3), formigas (2), besouro (3) | curtos, mas rápidos | 6 a 8 quadros, se sobrar cota |

Já bons (12 ou mais quadros, ou voo rápido): Lume, rouxinol (36 a 79 quadros a 12/s), Boitatá (14 quadros), morcego
(8 a 11/s), garça, Curupira correndo (8), lacraia e taturana do Mangue (8), baiacu nadando (8), caranguejo (6 a 8).

## Rodada 2 (conferência quadro a quadro)
- Besouro e morcego ganharam a camada: besouro com passo preso à velocidade, respiração e amassar ao pousar; morcego com
  o corpo subindo e descendo uma vez por ciclo de asa, inclinando para onde voa, e balanço leve pendurado.
- `test/test_fluidez.tscn` mede, em 360 quadros de caminhada, onde fica o pé e quanto a altura do corpo muda de um
  quadro para o outro. Achado: a taturana das Raízes (2 poses, "andando" e "esticada") trocava de altura em 70% de
  uma vez, e o grilo em 18%. Corrigido por código: toda troca de pose parte do tamanho da pose anterior e se acomoda em
  cerca de 0,1 s (`_vida_morfa`, `Pes.caixa`). Ficou 18% e 7%. Pé: parado em 2,9 a 3,0 px dentro do chão em todos.
- Continua pendente o que só desenho resolve (tabela acima).
- O tédio e o gancho da Lume estão em outros ramos (`player.gd`); aqui só levantei.
