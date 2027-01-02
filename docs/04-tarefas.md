# 04 - Tarefas (versão atual: v0.9, com o mini-chefe da Fenda)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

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

## Feito no v0.8 e v0.9
- [x] v0.8: arte do nível (chão, paredes, plataformas), câmera mais próxima, inimigos com HP e
      animações de dano/morte, caminhar e esquiva fluidos, tela inicial nova
- [x] v0.9: mini-chefe da Fenda (rouxinol): fase 1 de notas, 3 bicadas, fase 2 de contracanto
      (3 afinações), final com a presa solta e a cena da Lume explicando; morte reinicia a luta;
      9 testes novos no test_runner; anel do Assobio corrigido (virava disco cheio)

## Pendências de regra (confirmar com o Jean)
- [x] Inimigo "morcego" (scripts/enemies/bat.gd): o Jean decidiu manter, também o da arena da Fenda (2026-12-10). Descrito em docs/01 e docs/02, com o comportamento novo (2026-12-11)
- [ ] Arte nova sem "placeholder" no nome (regra 4 do CLAUDE.md)

## Feito depois da avaliação v0.9 (2026-12-11)
- [x] Fenda: chefe guardião (3 poleiros, bloqueio), avisos de nota, fase 2 que ensina (1, 2, 3 notas),
      abertura bicando as raízes, final encenado, pergunta "O que houve com os cantos dos animais dessa floresta?"
- [x] Fundos das salas 3, 5, 6 e 8; brasas do fundo apagadas, reacendendo perto da lamparina
- [x] Morcego fluido; ícones no lugar de teclas; silhueta própria nas salas

## Celular (análise de 2026-12-11)
- [x] "Novo jogo" pede confirmação; pausa, final e lembranças cobrem telas largas
- [x] "Voltar" do Android abre a pausa; pausa automática ao sair do app
- [x] Botões de menu maiores; área segura; foco para gamepad; textos com acento
- [x] Com toque, a câmera mostra mais chão e a Lume fica acima dos botões
- [x] Volume de música e de efeitos na pausa
- [x] CI aceita chave de assinatura fixa (segredo ANDROID_DEBUG_KEYSTORE_B64)
- [x] Criar o segredo no GitHub (Jean, 2026-12-11; chave PKCS12 gerada com openssl, copia em ~/lume-debug.keystore)
- [x] Atalho no toque: botão "cima" aparece na porta; "cima" e "baixo" aparecem dentro de um cipó

## Escalada
Código mantido para as próximas fases (decisão do Jean, 2026-12-11). Nenhuma sala do protótipo tem cipó;
os botões de toque de cima e baixo já aparecem dentro de um cipó.

## Ficou de fora (precisa de decisão ou arte)
- [ ] Sala 3 vertical, com 2 telas de altura (muda o layout e o teste de travessia)
- [ ] Cipó/escalar: o toque não tem botão de cima/baixo
- [x] Plataforma alta na sala 2 (o Planar não sobe): nós do Raiz-gancho levam a ela, e ali fica a pena 6 da área 2 (docs/07)
- [ ] Sinal do Boitatá, ou nada
- [ ] Música/sons com tom no resto do jogo

## Próximas (critério de pronto entre parênteses)
- [ ] Afinar a luta da Fenda jogando no PC e no celular (velocidade das notas, tempo cansado, ritmo)
- [ ] Gerar de novo a pose "ouvindo" do chefe com a cabeça inclinada (hoje está quase igual à "parado")
- [x] Sons placeholder: pulo, assobio, dano, pouso (efeitos livres, ex. sonniss/freesound)
- [x] Preset de export Android (APK debug arm64) + CI que gera o APK a cada push
- [ ] Testar o APK no celular (roda a 60 fps no aparelho do Jean)
- [ ] Ajuste de valores de movimento jogando no celular e no PC (pular confortável nas 8 salas)
- [x] Câmera: limites por sala (câmera não mostra fora do mapa)
- [x] Câmera: olhar para cima/baixo
- [x] Névoa (parallax e névoa por área; parallax já tem 4 camadas no v0.4)

## Retorno do teste no celular
- [x] Rouxinol com animação contínua (parado e voo), sombra e pés no chão, na raiz e no galho
- [x] Pedra da presa sólida: a Lume para nela
- [x] Eco que ensina o Assobio antes das plataformas dormentes
- [x] Plataformas: desenho alinhado à superfície de pisar
- [x] Atalho trancado por raízes até ser aberto pela sala 7; vale nos dois sentidos
- [x] Ícone do app (placeholder) e aviso de que o vídeo pode ser pulado
- [ ] Conferir tudo isso no celular
- [x] Vinheta Bentevi Apps na abertura (inteira 1x por dia, 1,5 s nas outras; toque pula)
- [x] "Mais jogos" no título: os outros jogos da Bentevi Apps, com Vertente, Cobertura e Correnteza (lista em `data/jogos.json`, tela em `scripts/ui/mais_jogos.gd`, `test_mais_jogos`; [antes e depois](arte/revisao/2026-12-26/mais_jogos.jpg))
- [x] Itens com movimento: ecos, penas, Pouso e notas (shader, flutuação e faíscas)
- [x] Ícone adaptativo com a arte dentro da área segura do Android

## Retorno do teste no celular, parte 2 (2026-12-12)
- [x] Eco da sala 4 numa parede de pedra rachada (fundo novo) e com vídeo próprio (dueto das duas aves)
- [x] Eco do final num galho muito alto, fora de alcance (Raiz-gancho, poder da próxima fase), com dica
- [x] Descida das raízes (sala 7b): degraus, vão largo que exige o Planar, câmera que desliza na vertical
- [x] Barulho da presa se debatendo (batidas de raiz, madeira e pedra) ouvido da descida; cala quando a luta começa
- [ ] Conferir no celular: descida, vão do fundo, som das batidas
- [ ] Trocar as batidas sintéticas por sons de verdade

## Fase 2: motor e arte (2026-12-16, ramo fase2/contato-e-cenas)
- [x] Contato e impacto: pés no chão (Lume, bichos, besouro), faíscas, pausa e tremor na bicada e no dano
- [x] Bicho derrubado cai de costas sem atravessar o chão e se apaga em brasas (todos os bichos, besouro e morcego)
- [x] Teste de contato (`test_contato`) e testes de combate no CI; `test_dano` corrigido (sobra do caso D)
- [x] Cena pintada: física invisível sob a pintura, `solidos`, peças carregadas perto da câmera, arte de objeto
- [x] `tools/cena.py` e moldes das 8 salas; piloto da sala 8 pintado pela IA
- [ ] Decisões do Jean listadas em docs/05-fase2.md ("O que só o Jean decide")
- [ ] Fase 1 pintada: 33 painéis + 14 objetos; ligar `"cena"` sala por sala
- [ ] Poses `_caido` dos 5 bichos que levam bicada (de costas)
- [x] Compressão de textura das peças pintadas no celular
- [x] Troca de área (porta para outro layout, área no save, mapa por área; `test_areas`)
- [x] Mangue Calado em blocos crus: 12 salas, entrada pela Fenda, atalho das escoras (`test_mangue`)
- [x] Raiz-gancho, Raiz-mestra, água funda (`test_gancho`)
- [x] Chama-maré, baiacu, maruim (`test_bichos_mangue`)
- [x] Socó-boi: bote, maré, final e "Quem calou o mangue?" (`test_soco`)
- [x] Volta às Raízes: nós nas salas 2 e 8, pena 6
- [x] Arte da área 2 no Gemini (pinturas, bichos, socó, M13 em 22/12; faltam os vídeos) e ligar `"cena"` nas salas do mangue
- [ ] Afinar gancho, maré e socó jogando no PC e no celular; controles de toque do gancho

## Correções dos prints do Jean (2026-12-19)
- [x] Rodada 1 (PR 24): saída da r2, emenda da r3, chão e raízes da r4, formigas e lacraia da r5, galho de entrada, chão da r6
- [x] Rodada 3 (PR 26): Lume no Pouso ao continuar, pose no cipó, Boca da Fenda, rampas, taturana, nota alta do rouxinol, teste de alcance e roteiro (docs/08)
- [x] Rodada 4 (PR 28): gancho só com o botão seguro, cipó no eixo e subida ao galho, sprites originais sem membros a mais, M1 e M4 repintadas, M3 sem segundo andar, M6 em dois níveis
- [x] Pintar os 20 nós do gancho que faltam (M5 7 a 10, M7, M2), quando o Gemini liberar e o Jean disser sim
- [x] Pintura de M8 a M12
- [ ] Profundidade em camadas (fora por enquanto, a pedido do Jean)
- [ ] Jogar o roteiro de docs/08 no celular

## Plano final (a partir de 2026-12-19)
O andamento do jogo completo (áreas 3 a 7, final, mapa, corrida, trilha) está em `docs/09-plano-final.md`.
