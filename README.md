# Lume

Lume: o Canto Perdido. Metroidvania 2.5D em desenvolvimento - Bem-te-vi Apps.

## Protótipo (versão atual: v0.7)

A área Raízes com 8 salas, dois poderes (Assobio e Planar), luz da lamparina como vida, Pouso (checkpoint/save), registro de ecos e itens, e mapa simples. Arte provisória. Próximo passo: mini-chefe da Fenda (semana 6). Andamento em `docs/04-tarefas.md`.

**Jogar no navegador:** veja a aba About / GitHub Pages deste repositório.

## Rodar no Godot

1. Instale o Godot 4.3 (versão fixa do projeto): https://godotengine.org/download/archive/4.3-stable/
2. Abra `project.godot` no editor.
3. F5 para jogar. Para Android, configure o Android SDK e os export templates (ver docs/03).
4. APK de teste: o GitHub Actions gera a cada push (aba Actions > execução > Artifacts).

## Controles

| Ação | Teclado | Gamepad | Toque |
|---|---|---|---|
| Mover | Setas ou A/D | Direcional/analógico | Botões na tela |
| Pular / Planar | Z ou Espaço (segurar no ar plana) | A | Botão "pular" |
| Atacar | X | X | Botão "bico" |
| Assobiar | C | B | Botão "som" |
| Esquivar | Shift | RB | Botão "desvia" |
| Pausa | Esc ou Enter | Start | (botão do sistema) |

## Estrutura

- `scenes/` - cenas (player, enemies, levels, objects, ui)
- `scripts/` - código GDScript (player, enemies, systems, objects, ui)
- `assets/art/` - arte provisória (tudo com "placeholder" no nome)
- `data/` - layout da área, itens e ecos em JSON
- `docs/` - os documentos do jogo (leia 00 a 03 antes de mexer)
- `CLAUDE.md` - regras de trabalho da IA neste repositório
