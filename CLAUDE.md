# Regras de trabalho neste repositório (Lume)

1. Antes de codar, leia `docs/00-visao.md`, `docs/01-mecanicas.md`, `docs/02-prototipo.md` e `docs/03-arquitetura.md`.
   Para salas, layout ou arte de cenário, leia também `docs/06-cenas-pintadas.md`; para a fase 2, `docs/05-fase2.md`.
2. Uma tarefa por vez, com um commit pequeno. Mostre o diff antes de seguir.
3. Não invente mecânicas, poderes, áreas ou inimigos que não estão nos documentos. Se faltar algo ou parecer que algo novo ajudaria, PERGUNTE antes. O jogo é do Jean.
4. Arte e som: só placeholders até a semana 7 do plano. Nomes de arquivos provisórios levam "placeholder".
5. Plataformas: nada no núcleo pode existir só numa plataforma. Tudo de loja (Steam, Google Play) passa pela camada `Plataforma` (scripts/systems/plataforma.gd). Entrada sempre via ações do InputMap, nunca lendo tecla/botão/toque direto.
6. Versão do Godot fixa: 4.3. Não atualize sem pedir.
7. O roteiro com spoilers (`docs/narrativa-bastidores.md`) só entra no contexto quando a tarefa for de narrativa.
8. Teste cada tarefa no jogo rodando (e no celular, quando for de controle) antes de dar por pronta.
9. Cenário (decisão do Jean, 2026-12-16): plataformas e tudo o que se pisa ficam na pintura da sala; o Godot só põe a
   física invisível que corresponde a ela. Objetos de cenário (inclusive os que mexem ou somem) são desenhados pela IA
   com a sala como referência e na posição certa, nunca figuras coladas por cima. Processo em `docs/06-cenas-pintadas.md`.
10. Contato: nada atravessa o chão; pés de 0 a 6 px dentro da superfície; bicho derrubado cai, fica de costas e se apaga
   (`Desfecho`), nunca some de uma vez. Rode `test/test_contato.tscn` e `test/test_cenas.tscn` além do `test_runner`.
