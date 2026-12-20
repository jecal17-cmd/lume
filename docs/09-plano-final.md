# 09 - Plano final (painel de controle)

Trabalho pedido pelo Jean em 19/12/2026: levar o Lume do título ao final. Ramo `claude/plano-final-20261219`; nada na
main sem o sim dele. Marcar cada item só depois de testado no jogo.

## Linha de base (19/12, antes de mexer)
- 10 suítes do Godot: 0 falhas. `alcance.py` de raizes, mangue com planar e mangue com planar,gancho: OK.

## O que falta
### A. Mangue Calado
- [x] Pintura: M8, M9
- [ ] Pinturas: M10, M11, M12
- [ ] Nós do gancho pintados (20): M5 7 a 10, 14 de M7, 2 de M2
- [ ] Socó-boi (poses), ovos, guarás cinza e vermelhos, flores do ninhal, Raiz-mestra, ícone do gancho
- [ ] Ilustração final; lembranças `flashback_gancho` e `flashback_guaras`; ambiente sonoro
### B. Raízes
- [ ] Voo da presa solta, poses `_caido`, batidas reais, música com tom, câmera para cima e para baixo, névoa
- [ ] Compressão de textura no celular; 60 fps no aparelho (só o Jean confere)
### C. Áreas novas (layout, alcance, pintura, física, bichos, chefe, pistas, Pousos, testes)
- [ ] Grota de Pedra, Curupira
- [ ] Mata das Copas, Saci-redemoinho
- [ ] Manguezal das marés, Mergulho, Iara
- [ ] Sertão de Brasa, Brasa, Mapinguari
- [ ] Coração do Eco Profundo, Guardião de Brasa, volta à Fenda, final e final dos 12 ecos, créditos
### D. Narrativa
- [ ] 12 ecos, 20 itens, 6 murais, Cururu, reação da lamparina, trilha que cresce
### E. Acabamento
- [ ] Mapa por área, registro completo, créditos, toque dos poderes novos, export e CI
### F. Jogo gostoso
- [ ] Curva de dificuldade, opção de reduzir tremor, recompensas de exploração

## Decisões tomadas
- 19/12: cópia de trabalho no disco D:, porque o C: estava cheio. Não muda o repositório.
- 19/12: `alcance.py` lê UTF-8 (quebrava no Windows) e usa vários processos; grafo comparado com o antigo, sem diferença.
- 19/12, M8: o teto vira terra maciça até o alto da sala (é uma toca, não há floresta lá) e a galeria de baixo ganha
  parede à esquerda; antes a Lume podia sair andando do mapa.

## Folhas de revisão
Pasta `docs/arte/revisao/<data>/`, com uma linha aqui para cada sala.
- [M8 Toca dos caranguejos](arte/revisao/2026-12-19/m8.jpg): oito painéis; a física seguiu a pintura (parede direita nas
  galerias de cima, laje do meio 100 px maior, cipós terminando onde o desenho termina).
- [M9 Árvore queimada](arte/revisao/2026-12-19/m9.jpg): uma árvore só, pintada primeiro inteira e depois detalhada em
  seis painéis. Os três nós fazem parte dela. O cogumelo orelha-de-pau no tronco é o pouso de quem vem do terceiro nó.
