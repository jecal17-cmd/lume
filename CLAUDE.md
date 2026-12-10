# Regras de trabalho neste repositório (Lume)

1. Antes de codar, leia `docs/00-visao.md`, `docs/01-mecanicas.md`, `docs/02-prototipo.md` e `docs/03-arquitetura.md`.
2. Uma tarefa por vez, com um commit pequeno. Mostre o diff antes de seguir.
3. Não invente mecânicas, poderes, áreas ou inimigos que não estão nos documentos. Se faltar algo ou parecer que algo novo ajudaria, PERGUNTE antes. O jogo é do Jean.
4. Arte e som: só placeholders até a semana 7 do plano. Nomes de arquivos provisórios levam "placeholder".
5. Plataformas: nada no núcleo pode existir só numa plataforma. Tudo de loja (Steam, Google Play) passa pela camada `Plataforma` (scripts/systems/plataforma.gd). Entrada sempre via ações do InputMap, nunca lendo tecla/botão/toque direto.
6. Versão do Godot fixa: 4.3. Não atualize sem pedir.
7. O roteiro com spoilers (`docs/narrativa-bastidores.md`) só entra no contexto quando a tarefa for de narrativa.
8. Teste cada tarefa no jogo rodando (e no celular, quando for de controle) antes de dar por pronta.
