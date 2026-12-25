# 03 - Arquitetura

## Pastas
- scenes/: player/, enemies/, levels/raizes/, objects/, ui/
- scripts/: player/, enemies/, systems/ (game_state, plataforma), objects/, ui/, levels/
- assets/art/: placeholders ("placeholder" no nome)
- data/: raizes_layout.json (salas, blocos, objetos), itens.json, ecos.json
- assets/art/cenas/<sala>/: pintura da sala em peças + cena.json (docs/06-cenas-pintadas.md)
- docs/arte/cenas/<sala>/: moldes, pedidos e painéis pintados (trabalho, fora do jogo; .gdignore)
- tools/: `cena.py` (molde, montar, objeto, conferir). Fora do export.

## Layout (data/*_layout.json)
- `salas`: id, nome, rect [x, y, w, h]; `fundo` (modelo antigo) ou `cena` (pintura com física invisível).
- `blocos`: retângulos de colisão; numa sala sem cena também são desenhados.
- `solidos`: polígonos livres só de colisão (`pontos`, `vazado`), para seguir o contorno da pintura.
- Objetos: `plataformas_dormentes`, `passagens`, `portas`, `pousos`, `ecos`, `itens`, `bichos`, ... Objeto com
  arte da cena implementa `usar_arte_da_cena(tex, pos, escala)`.
- `level_builder.caminho_layout` escolhe o arquivo (outra área, teste). Rodar com `-- --fisico` mostra a física.

## Áreas (fase 2)
- `data/areas.json`: `{id: {nome, layout, musica}}` (`musica: ""` = silêncio). `game.gd` monta o nível da área
  salva (`GameState.area()`), no nó `Nivel`.
- Porta de área: em `portas`, `"area": "<id>"` e `alvo` = posição na outra área. Cima leva; `game.trocar_area`
  escurece, desmonta o nível, monta o da outra área e troca a música. Não depende do atalho das Raízes.
- Save: `area` e `checkpoint_area`. Morrer volta ao Pouso mesmo que ele seja de outra área. `rooms` é um só para
  todas as áreas (ids únicos: r1..r8, m1..m11). O mapa da pausa mostra as salas da área atual.
- Teste: `test/test_areas.tscn` (layouts próprios em `test/areas/`).
- Chaves do layout da fase 2: `nos` ({id, x, y, escondido}), `aguas` ({x, y, w, h}, y = superfície),
  `raiz_mestra` ({x, y}), `soco` (arena, piso, soco, ninho, mare, refugio), `cipos` com `altura`, `portas` com
  `atalho` (id do atalho com raízes), `requer` (flag do GameState) e `arte` (false = passagem já pintada).
- Opcionais: `pintado` em `nos` e `cipos` (o desenho já está na cena), `fio` em `morcegos` (comprimento da raiz em que
  ele pende; 0 = direto no galho pintado), `ninho_pintado`, `guaras` e `flores` em `soco`.
- Entrada: ação `gancho` (V, Y do controle, botão de toque depois da Raiz-mestra).

## Sistemas de combate
- `Impacto` (scripts/systems/impacto.gd): faíscas, pausa curta (Engine.time_scale) e tremor da câmera.
  `Impacto.ligado = false` nos testes.
- `Pes` (scripts/systems/pes.gd): alinha a base opaca da arte à base do corpo.
- `Desfecho` (scripts/enemies/desfecho.gd): derrubada, queda de costas e brasas, para todo bicho.
- Proteção da Lume conta tempo de jogo (`_relogio`), não do relógio do sistema: a pausa de impacto não a encurta.

## Convenções
- Código em GDScript, identação com TAB, nomes em português para o domínio (Assobio, Pouso, eco) e inglês para o técnico (speed, delta).
- Comunicação por grupos ("player", "inimigos", "dormindo", "ecos", "pulso", "hud") e sinais (light_changed, morreu).
- Camadas de colisão: 1 mundo, 2 jogador, 3 inimigos, 4 ataques do jogador, 5 áreas (pouso, eco, item, porta).
- Entrada: sempre ações do InputMap (move_left, move_right, move_up, move_down, jump, attack, whistle, dodge, pause). Toque, teclado e gamepad disparam as mesmas ações.
- Save: JSON local em user:// (GameState), igual em todas as plataformas.
- Loja: só via autoload Plataforma (scripts/systems/plataforma.gd). Versão vazia por padrão.

## Multiplataforma
- Tela lógica 1920x1080, stretch canvas_items, aspect expand (celulares 20:9 veem mais dos lados).
- UI dentro da área segura, textos >= 24 px na tela lógica.
- Export: Android (.aab), Windows (.exe), Linux (x86_64, ajuda no Steam Deck), Web (GitHub Pages).

## Regra de fluidez (Jean, 25/12/2026)
Todos os personagens se movimentam como a Lume e o andar dela: ciclo contínuo de 12 a 18 trocas de quadro por
segundo, corpo movido por código a cada quadro (ângulo, posição, velocidade) e poses só para asas, cauda, patas e
lanterna. Sem "stop motion" e sem mistura transparente entre poses. Conferir em vídeo do jogo a 30 fps ou mais.
