# Lume

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Lume: o Canto Perdido. Metroidvania 2.5D em desenvolvimento - Bem-te-vi Apps.

## Onde o jogo está (19/12/2026)

- **Raízes (fase 1):** 8 salas pintadas no Gemini, dois poderes (Assobio e Planar), luz da lamparina como vida,
  Pouso (checkpoint/save), registro de ecos e itens, mapa simples e o mini-chefe da Fenda.
- **Mangue Calado (fase 2):** 12 salas com o Raiz-gancho, água funda, bichos novos e o socó-boi. Salas M1 a M7
  pintadas; M8 a M12 ainda com blocos provisórios. Detalhes em `docs/07-area2-mangue.md`.
- Arte provisória (nomes com "placeholder"). Andamento em `docs/04-tarefas.md`.

**Jogar no navegador:** veja a aba About / GitHub Pages deste repositório.

## Rodar no Godot

1. Instale o Godot 4.5.2 (versão fixa do projeto): https://godotengine.org/download/archive/4.5.2-stable/
2. Abra `project.godot` no editor.
3. F5 para jogar. Para Android, configure o Android SDK e os export templates (ver docs/03).
4. APK de teste: o GitHub Actions gera a cada push (aba Actions > execução > Artifacts).

## Testes

Os testes do Godot e o teste de alcance (onde a Lume pode ficar presa) estão em `docs/08-roteiro-de-teste.md`,
com o roteiro para jogar tudo no celular. O CI roda os dois a cada envio.

## Controles

| Ação | Teclado | Gamepad | Toque |
|---|---|---|---|
| Mover | Setas ou A/D | Direcional/analógico | Botões na tela |
| Pular / Planar | Z ou Espaço (segurar no ar plana) | A | Botão "pular" |
| Atacar | X | X | Botão "bico" |
| Assobiar | C | B | Botão "som" |
| Esquivar | Shift | RB | Botão "desvia" |
| Raiz-gancho (segurar para ficar pendurada) | V | Y | Botão do gancho (aparece depois da Raiz-mestra) |
| Pausa | Esc ou Enter | Start | (botão do sistema) |

## Estrutura

- `scenes/` - cenas (player, enemies, levels, objects, ui)
- `scripts/` - código GDScript (player, enemies, systems, objects, ui)
- `assets/art/` - arte provisória (tudo com "placeholder" no nome)
- `data/` - layout da área, itens e ecos em JSON
- `docs/` - os documentos do jogo (leia 00 a 03 antes de mexer)
- `CLAUDE.md` - regras de trabalho da IA neste repositório

## Como o Jean quer que o trabalho seja feito

O jogo é do Jean (Bem-te-vi Apps). As regras completas estão no `CLAUDE.md`; as principais:

- Nada de mecânica, poder, área ou inimigo novo sem perguntar a ele.
- Correções visuais: primeiro a proposta em imagem (antes e depois), depois a escolha dele, item por item.
  Trabalho num ramo novo; o main só recebe com o sim dele.
- Imagens novas são geradas no Gemini do Jean, pelo Chrome dele; não gastar créditos da ElevenLabs.
- Tudo o que se pisa fica na pintura da sala; o Godot só põe a física invisível que bate com ela.
- A Lume é um pássaro de 2 asas e 2 patas, sem membros a mais, com os sprites originais.
- Mangue coerente: uma árvore por lugar, mangues baixos e com galhos, nada empilhado, chão pintado onde se pisa.
- Gancho: a Lume só fica pendurada enquanto o botão está seguro.
- Godot 4.5.2 fixo; entrada sempre pelas ações do InputMap.
