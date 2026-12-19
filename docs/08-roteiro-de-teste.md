# 08 — Roteiro de teste: jogar todas as fases

Pedido do Jean (19/12/2026): um teste para jogar todas as fases de ponta a ponta e achar onde a
Lume pode ficar presa. São duas partes: o teste de alcance, que roda sozinho, e o roteiro no
celular, que alguém joga.

## 1. Teste de alcance (automático)

`tools/alcance.py` joga a física da Lume (pulo, planar, gancho, cipó, portas) sobre o layout da
área e diz, na ordem em que as habilidades aparecem:

- se cada sala, item, eco e porta se alcança;
- onde a Lume pode ficar presa: um lugar que ela alcança, mas de onde não volta ao começo nem
  segue para a frente (cair na água ou no vão devolve ao mesmo chão, então fica presa de vez).

```
python3 tools/alcance.py raizes
python3 tools/alcance.py mangue --com planar
```

Sai com 0 se não achar problema e com 1 se achar. Os números de pulo, planar e gancho vêm de
`scripts/player/player.gd` e `scripts/player/gancho.gd`: se mudarem lá, mudar também no topo
de `tools/alcance.py`.

Limites do modelo: não sabe de inimigos (baiacu que quica, sapo), da luta da Fenda nem do socó.
O CI roda os dois comandos acima a cada envio.

Achados e corrigidos em 19/12: toco sem saída na Ponte de raízes (M3), eco da Fenda alto demais
para o Assobio (degraus nas pedras pintadas da sala 8) e subida da Árvore queimada (M9, um degrau
a mais).

Quando rodar: depois de mudar `data/*_layout.json`, `solidos`, blocos ou a física da Lume, e
antes de juntar no main.

## 2. Testes do Godot (automáticos)

Os mesmos que o CI roda (`.github/workflows/android-apk.yml`):

```
godot --headless res://test/test_runner.tscn
godot --headless res://test/test_dano.tscn
godot --headless res://test/test_bichos.tscn
godot --headless res://test/test_contato.tscn
godot --headless res://test/test_cenas.tscn
godot --headless res://test/test_areas.tscn
godot --headless res://test/test_gancho.tscn
godot --headless res://test/test_bichos_mangue.tscn
godot --headless res://test/test_mangue.tscn
godot --headless res://test/test_soco.tscn
```

## 3. Roteiro no celular (jogar do começo ao fim)

Começar com "Novo jogo". Em cada sala, marcar o que funcionou e anotar a sala e a hora do que
não funcionou (um print ajuda).

### Raízes (fase 1)

| Sala | O que fazer | Conferir |
|---|---|---|
| r1 Despertar | andar, pular, pegar a pena do alto | o assobio desperta as plataformas; pena_despertar |
| r1 → r2 | andar até a sala 2 | passa sem pular (rampa) |
| r2 Pena sem dono | pegar a pena sem dono; subir à pena alta | a Lume entra no oco das raízes e sai na sala 3 |
| r3 Poço das raízes | assobiar e subir pelas plataformas | a luz da lamparina igual em toda a plataforma; pena_poco; rachadura abre com o assobio |
| r4 Primeiro eco | assobiar perto do eco; abrir as raízes do canto (3 bicadas) | eco_ave no registro; pena_raiz; voltar do chão para o galho pela rampa de raízes |
| r5 Corredor dos besouros | passar pelas formigas e pela lacraia | formigas só de trás para a frente; lacraia colada no galho |
| r6 Vão largo | pegar a pena dourada (planar) e planar os vãos | pés no meio do caminho de pedra; taturana estica e encolhe |
| r7 Atalho e Pouso | descer até o Pouso; abrir o atalho | o atalho leva ao começo e volta |
| r8 Câmara da Fenda | luta do rouxinol | toda nota exige reação; eco_fenda |

### Mangue Calado (fase 2)

| Sala | O que fazer | Conferir |
|---|---|---|
| m1 Boca da Fenda | descer pelas plataformas de raiz | uma árvore por lugar, nada empilhado |
| m2 Lodo baixo | subir no cipó; passar pela água | animação de escalar; os nós ficam fechados até ter o gancho |
| m3 Ponte de raízes | atravessar pelas raízes, planando | do toco no meio da água, a raiz arqueada leva à frente |
| m4 Ninhal calado | pegar a Raiz-mestra (gancho) | Pouso m4 |
| m5 Primeiros nós | atravessar pelos nós; assobiar pendurada | pena_nos |
| m6 Copa do mangue | subir pela copa | pena_copa |
| m7 Canal da maré | sete nós seguidos | Pouso m7 |
| m8 a m12 | ainda sem pintura | conferir só o caminho |

### Sempre

- sair do jogo pelo menu e voltar ("Continuar"): a Lume aparece no Pouso ou na entrada da área,
  na tela;
- tirar o app da tela e voltar: abre a pausa e a Lume continua onde estava;
- cantar andando, pulando, planando e no cipó: a pose do movimento continua e as ondas saem do
  bico.
