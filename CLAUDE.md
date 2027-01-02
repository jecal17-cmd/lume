# Regras de trabalho neste repositório (Lume)

1. Antes de codar, leia `docs/00-visao.md`, `docs/01-mecanicas.md`, `docs/02-prototipo.md` e `docs/03-arquitetura.md`.
   Para salas, layout ou arte de cenário, leia também `docs/06-cenas-pintadas.md`; para a fase 2, `docs/05-fase2.md`.
   Histórico, decisões do Jean, erros e ramos: `docs/21-historico-e-decisoes.md`.
2. Uma tarefa por vez, com um commit pequeno. Mostre o diff antes de seguir.
3. Não invente mecânicas, poderes, áreas ou inimigos que não estão nos documentos. Se faltar algo ou parecer que algo novo ajudaria, PERGUNTE antes. O jogo é do Jean.
4. Arte e som: só placeholders até a semana 7 do plano. Nomes de arquivos provisórios levam "placeholder".
5. Plataformas: nada no núcleo pode existir só numa plataforma. Tudo de loja (Steam, Google Play) passa pela camada `Plataforma` (scripts/systems/plataforma.gd). Entrada sempre via ações do InputMap, nunca lendo tecla/botão/toque direto.
6. Versão do Godot fixa: 4.5.2 (mudança pedida pelo Jean em 25/12/2026; antes era a 4.3). Não atualize sem pedir.
   Script ou shader novo vai para o Git junto com o arquivo `.uid` que o Godot cria ao lado dele.
7. O roteiro com spoilers (`docs/narrativa-bastidores.md`) só entra no contexto quando a tarefa for de narrativa.
8. Teste cada tarefa no jogo rodando (e no celular, quando for de controle) antes de dar por pronta.
9. Cenário (decisão do Jean, 2026-12-16): plataformas e tudo o que se pisa ficam na pintura da sala; o Godot só põe a
   física invisível que corresponde a ela. Objetos de cenário (inclusive os que mexem ou somem) são desenhados pela IA
   com a sala como referência e na posição certa, nunca figuras coladas por cima. Processo em `docs/06-cenas-pintadas.md`.
10. Contato: nada atravessa o chão; pés de 0 a 6 px dentro da superfície; bicho derrubado cai, fica de costas e se apaga
   (`Desfecho`), nunca some de uma vez. Rode `test/test_contato.tscn` e `test/test_cenas.tscn` além do `test_runner`; mexeu no mangue, rode também
   `test_mangue`, `test_gancho`, `test_bichos_mangue` e `test_soco`, e `python3 tools/alcance.py mangue --com planar,gancho`
   e `python3 tools/alcance.py raizes` (roteiro completo em `docs/08-roteiro-de-teste.md`).
11. Como o Jean quer as correções (pedidos dele em 19/12/2026):
   - Antes de aplicar, mostre a proposta em imagem (folha de antes e depois, tirada do jogo ou da pintura) e espere
     a escolha dele, item por item. Trabalhe num ramo novo; o main só recebe com o sim dele.
   - Imagens novas (pinturas, sprites, objetos): gere no Gemini do Jean, pelo Chrome dele. Não gaste créditos da
     ElevenLabs.
12. A Lume é um pássaro: 2 asas e 2 patas, nenhum membro a mais (sem braços, sem terceira asa). Mantenha os sprites
   originais dela, nas mesmas poses e com a mesma aparência; só tire o que sobrar. Não redesenhe a Lume.
13. Mangue coerente (pedido do Jean): uma árvore por lugar, nada de árvore ou raiz em cima da copa de outra; mangues
   baixos e com galhos, nunca árvores altas sem galhos; onde a Lume pisa tem de haver chão ou galho pintado; embaixo
   de plataformas e barrancos só terra, lama e mangue (sem floresta sob paredão). Pontos do gancho pintados na cena.
   Processo em `docs/06-cenas-pintadas.md`.
14. Gancho (decisão do Jean, 19/12): a Lume só fica pendurada no nó enquanto o jogador segura o botão do gancho;
   solto, ela termina a viagem e cai. Cipó (aplicado com o "Aplicar tudo" dele, 19/12): ela fica presa ao eixo do
   cipó (esquerda e direita só viram) e, no alto, sobe sozinha ao galho. Ver `docs/07-area2-mangue.md`.
15. Autorização do Jean (19/12/2026, pelo prompt "terminar o Lume"): neste trabalho de conclusão não se pergunta nem se
   espera escolha dele (suspende o "PERGUNTE" da regra 3 e o "espere a escolha" da regra 11). O guia é
   `docs/roteiro-narrativo.md`; toda decisão fica em `docs/09-plano-final.md`, com as folhas de antes e depois em
   `docs/arte/revisao/`. A main continua só recebendo com o sim dele; as correções ele pede no fim.
16. Fundo para recorte (pedido do Jean, 20/12): sprite ou objeto gerado no Gemini sai sobre fundo chapado rosa
   (magenta #FF00FF) ou verde (#00FF00), sem sombra, chão, brilho em volta nem borda clara. Movimentos (andar,
   escalar, etc.) são ciclos de vários quadros, como o de caminhada, nunca um quadro só balançando por código.
   Processo em `docs/06-cenas-pintadas.md`.
17. Movimento fluido (pedido do Jean, 25/12): todo personagem (Lume, bichos, chefes, NPCs) se move como a Lume, e o andar
   da Lume é o modelo. Ciclo fechado de vários quadros na mesma postura, 12 a 18 quadros por segundo, ritmo preso à
   velocidade, movimento contínuo por código por cima (respiração, inclinação, amassar ao pousar) e transição curta entre
   estados; nunca poucas poses com pausas longas ("stop motion"). Regra completa em `docs/01-mecanicas.md`.
   Nunca misture quadros com transparência. Prévia de movimento: vídeo do jogo a 30 quadros por segundo ou mais, conferido antes de mostrar.
18. Fundo em camadas (pedido do Jean, 26/12, vale para TODAS as salas, também as novas): a pintura atual da sala fica na
   FRENTE, recortada como máscara (onde é céu, neblina ou fundo distante ela fica transparente); atrás dela há camadas de
   fundo que andam em velocidades diferentes da câmera (paralaxe) e se mexem sozinhas (nuvem, névoa, esporos, folhas, luz),
   dando sensação de movimento. A pintura da frente não é repintada nem deformada: chão e colisão continuam batendo.
   Sala nova: rodar `python3 tools/camadas_fundo.py <sala>` e conferir a máscara. Processo em `docs/06-cenas-pintadas.md`.
