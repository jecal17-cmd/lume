# 05 - Fase 2 (plano)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Escrito em 2026-12-16 a pedido do Jean. O que está marcado **[decidido]** veio dele ou dos documentos; o que está
marcado **[proposta]** precisa do sim dele antes de virar código (regra 3 do CLAUDE.md).

## Resumo
- Salas grandes, maiores que as da fase 1, e mais salas **[decidido]**.
- Arte no modelo de cena pintada: plataformas e tudo o que se pisa na pintura; o Godot só põe a física invisível;
  objetos desenhados pela IA dentro da pintura, na posição certa **[decidido]**. Ver docs/06-cenas-pintadas.md.
- Toda a fase 1 refeita nesse modelo antes de pintar a fase 2 **[decidido]**: é o treino do processo em salas que
  já funcionam.
- Próximo poder: Raiz-gancho. O eco no galho alto da Câmara da Fenda já foi colocado para ele **[decidido, docs/02]**.
  Mergulho e Brasa ficam para depois.

## O motor já pronto para a fase 2 (2026-12-16)
- Contato e impacto (docs/01, "Contato e impacto"): pés no chão, bicada com faíscas, pausa curta e tremor;
  bicho derrubado voa, cai de costas no chão, se apaga em brasas. Nada atravessa o piso. Teste: `test_contato`.
- Cena pintada: `"cena"` por sala, peças de até 2048 px carregadas só perto da câmera, `solidos` para contornos
  livres, objetos com arte recortada da pintura. Teste: `test_cenas`.
- `level_builder.caminho_layout`: monta outra área a partir de outro JSON.
- Ferramentas: `tools/cena.py` (molde, montar, objeto, conferir). Moldes das 8 salas em `docs/arte/cenas/`.
- Piloto: sala 8 pintada pela IA (1 painel) com a física por baixo, ainda não ligada.

## Tamanho das salas **[decidido para a área 2: 11 salas + chefe, ver docs/07]**
Fase 1: de 1 a 3 telas por sala (sala 2 e salas 5-6 com 3; salas 3 e 4 com 2 de altura). 8 salas.
Fase 2: 4 a 6 telas por sala (ex.: 5x1 corredor, 3x2 caverna, 2x3 poço), 10 a 12 salas, mais 1 sala de chefe.
Uma sala grande pede pontos de referência para não perder a Lume: um marco pintado por tela (árvore, cachoeira,
pedra com forma), e um Pouso a cada 3 salas.

O motor aguenta sem mudança: câmera já limita por sala e desliza na vertical; a pintura de uma sala de 6 telas
são ~6 painéis da IA e ~8 peças de 2048 px.

## O que o Jean decidiu (2026-12-16)
Detalhes da área 2 em docs/07-area2-mangue.md.
1. Área 2: Mangue Calado, manguezal à noite, prata da lua e verde-lodo; os guarás são a única cor quente.
2. Raiz-gancho: a Lume lança uma raiz até um nó de raiz brilhante, é puxada até ele e pode se soltar com
   impulso; o Assobio mostra os nós escondidos. Ganho na sala M4, pela Raiz-mestra e pelo eco da ave de luz.
3. Bichos: três novos (chama-maré, baiacu, maruim) e quatro das Raízes com arte nova (morcego, aranha,
   taturana, lacraia). Regra nova: água funda devolve ao último chão seguro e apaga 1 de luz.
4. Chefe: o socó-boi; a maré sobe só na fase 2 da luta. Final: a Lume reacende as flores do ninhal e a tela
   pergunta "Quem calou o mangue?".
5. Penas: 6 na área 2, a última na plataforma alta da sala 2 das Raízes.
6. Volta às Raízes: a Fenda fica aberta, M11 liga de volta a M2, e o gancho abre o galho alto da sala 8 e a
   plataforma alta da sala 2.
7. Arte: gerada no Gemini do Jean, painel por painel (sem gastar créditos do ElevenLabs).
8. Canon: o Boitatá levou o canto de vários bichos, revelado aos poucos; na área 2 ninguém o nomeia.

## Ordem de trabalho (marcos)
1. **Fase 1 pintada**: 33 painéis + 14 objetos (12 plataformas dormentes, parede rachada, trama de raízes);
   os galhos-poleiro da Fenda viram objetos da cena. Para cada sala: molde → painéis → montar → objetos →
   conferir → ligar `"cena"` → testes. Começar pela sala 8 (piloto), depois 7, 1, 2, 5, 6, 3, 4.
2. **Poses de bicho caído** (`bichos/<nome>_caido_placeholder.png`, de costas) para os 5 bichos que levam bicada: o jogo já
   usa se existir; hoje vira o desenho de cabeça para baixo.
3. **Memória das pinturas no celular**: ativar compressão de textura (ETC2/ASTC) nas peças das cenas; uma tela
   pintada sem compressão ocupa ~10 MB de memória de vídeo.
4. **Área 2 no papel** **[feito, docs/07]**: mapa das salas, bichos, chefe, roteiro e penas.
5. **Troca de área**: porta que leva a outro layout, área salva no GameState, mapa da pausa por área.
6. **Layout da área 2 em blocos crus** e teste de travessia (como `test_runner` faz na fase 1).
7. **Raiz-gancho** (código e teste), depois dos pontos do mapa.
8. **Pintar a área 2** pelo mesmo processo.
9. **Bichos e chefe**, depois **celular**: 60 fps no aparelho do Jean, controles de toque do gancho.

## Riscos
- A IA não acerta a borda de pisar: o `conferir` mostra; ajustar o layout ao desenho (ou `solidos`) e repetir.
- Emendas entre painéis: cada painel recebe o vizinho pintado e 25% de sobra; `montar` mistura a sobra aos poucos.
- Memória no celular: carregar só a sala e as vizinhas (já feito) e comprimir as peças (marco 3).
- Objeto recortado com fundo junto: a edição da IA tem de mudar só o retângulo; o recorte só olha ali dentro.
