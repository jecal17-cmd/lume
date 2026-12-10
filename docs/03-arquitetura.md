# 03 - Arquitetura

## Pastas
- scenes/: player/, enemies/, levels/raizes/, objects/, ui/
- scripts/: player/, enemies/, systems/ (game_state, plataforma), objects/, ui/, levels/
- assets/art/: placeholders ("placeholder" no nome)
- data/: raizes_layout.json (salas, blocos, objetos), itens.json, ecos.json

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
