# 08 — Roteiro de teste: jogar todas as fases

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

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
python3 tools/alcance.py mangue --com planar,gancho
```

Sai com 0 se não achar problema e com 1 se achar. Os números de pulo, planar e gancho vêm de
`scripts/player/player.gd` e `scripts/player/gancho.gd`: se mudarem lá, mudar também no topo
de `tools/alcance.py`.

Limites do modelo: não sabe de inimigos (baiacu que quica, sapo), da luta da Fenda nem do socó.
O CI roda `raizes` e `mangue --com planar` a cada envio; o `--com planar,gancho` roda-se à mão
antes de juntar no main.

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
godot --headless res://test/test_cipos.tscn
godot --headless res://test/test_poderes.tscn
godot --headless res://test/test_grota.tscn
godot --headless res://test/test_mata.tscn
godot --headless res://test/test_mares.tscn
godot --headless res://test/test_sertao.tscn
godot --headless res://test/test_coracao.tscn
godot --headless res://test/test_final.tscn
godot --headless res://test/test_suave.tscn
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
| m1 Boca da Fenda | descer pelos terraços de raiz ao lado das quedas d'água | uma árvore por lugar, nada empilhado; nada de floresta embaixo de paredão |
| m2 Lodo baixo | subir no cipó; passar pela água | animação de escalar; os nós ficam fechados até ter o gancho |
| m3 Ponte de raízes | atravessar pelas raízes, planando | sem segundo andar; do toco no meio da água, a raiz arqueada leva à frente |
| m4 Ninhal calado | pegar a Raiz-mestra (gancho); pular pelos tocos | Pouso m4; pés em cima dos tocos pintados |
| m5 Primeiros nós | atravessar pelos nós segurando o gancho; soltar o botão; assobiar pendurada | só fica pendurada com o botão seguro; solto, termina a viagem e cai; pena_nos |
| m6 Copa do mangue | subir pela árvore central: cipó, galho, cipó, gancho no aro, piso de cima, cipó | o cipó não vira a Lume de lado e no alto ela sobe ao galho; pena_copa |
| m7 Canal da maré | sete nós seguidos | Pouso m7 |
| m8 a m12 | ainda sem pintura | conferir só o caminho |

### Sempre

- sair do jogo pelo menu e voltar ("Continuar"): a Lume aparece no Pouso ou na entrada da área,
  na tela;
- tirar o app da tela e voltar: abre a pausa e a Lume continua onde estava;
- cantar andando, pulando, planando e no cipó: a pose do movimento continua e as ondas saem do
  bico.
