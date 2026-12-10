# 04 - Tarefas (versão atual: v0.7; próxima: semana 6, mini-chefe da Fenda)

## Feito no v0.1
- [x] Projeto Godot 4.3 + repo + build web (GitHub Pages)
- [x] Movimento: correr, pular variável, coyote/buffer, esquivar, escalar (código pronto)
- [x] Combate: bico, besouro, dano, luz da lamparina, morte e retorno ao Pouso
- [x] Assobio: pulso que acorda plataformas, revela ecos, atordoa besouros
- [x] Planar: pena dourada libera; queda lenta segurando o pulo
- [x] 8 salas de Raízes em blocos crus + atalho + 2 Pousos + save local
- [x] Título, pausa, registro, mapa simples, HUD de luz, tela final (pergunta)
- [x] Controles de toque + teclado + gamepad nas mesmas ações

## Feito do v0.2 ao v0.7
- [x] v0.2: plataformas dormentes acordam com o canto; botões de toque nos cantos; texto do título
- [x] v0.3: arte refeita no estilo da referência (silhueta, mata azul-petróleo, flora luminosa)
- [x] v0.4: parallax em 4 camadas com lua única, tiles espelhados (sem emendas)
- [x] v0.5: plataformas dormentes alcançáveis + teste de travessia
- [x] v0.6: Vão largo atravessável planando + testes de planar
- [x] v0.7: planar corrigido; sprites animados (Lume, besouro, morcego); memória do planar;
      portas com arte; HUD com nome da sala; botões de toque com ícones

## Pendências de regra (confirmar com o Jean)
- [ ] Inimigo "morcego" existe no código (scripts/enemies/bat.gd) mas não está em docs/01 nem docs/02
- [ ] Arte nova sem "placeholder" no nome (regra 4 do CLAUDE.md)

## Próximas (critério de pronto entre parênteses)
- [ ] Semana 6: mini-chefe da Fenda (rouxinol; fases 1 e 2, 3 afinações, final de libertar e avisar; jogável do início ao fim no PC e no celular)
      Arte: prompts para o Nano Banana prontos (presa, chefe em 4 poses, nota de canto, cena final)
- [ ] Sons placeholder: pulo, assobio, dano, pouso (efeitos livres, ex. sonniss/freesound)
- [x] Preset de export Android (APK debug arm64) + CI que gera o APK a cada push
- [ ] Testar o APK no celular (roda a 60 fps no aparelho do Jean)
- [ ] Ajuste de valores de movimento jogando no celular e no PC (pular confortável nas 8 salas)
- [ ] Câmera: limites por sala, olhar para cima/baixo (câmera não mostra fora do mapa)
- [ ] Névoa (parallax já tem 4 camadas no v0.4)
