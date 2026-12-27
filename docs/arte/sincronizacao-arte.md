# Arte nova (Gemini / Nano Banana 3) – o que entrou e o que falta ligar

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Atualizado em 2026-12-11. Leia antes de mexer em sprites. Fonte das imagens: folhas aprovadas pelo Jean
(`docs/arte/lume_folha_*.jpg`) e as imagens geradas a partir dos prompts da avaliação v0.9.

## Já substituído (o jogo usa sem mudar código)
- Lume: `lume_idle`, `lume_walk_1..8` (3 quadros distintos em ciclo), `lume_jump`, `lume_fall`, `lume_glide`,
  `lume_dodge_1..3`, `lume_peck`, `lume_placeholder`. Mesma escala de antes (ave com ~98 px de altura,
  pés na mesma linha). Telas novas: 192x160 px. A Lume NÃO é coruja: ave espiritual da arte conceitual.
- Morcego: `bat_1`, `bat_2` (voo), `bat_hit`, `bat_death_1/2`. Olha para a direita, como antes.
- Chefe rouxinol: `rouxinol_chefe_ouvindo` e `rouxinol_chefe_canto`.
- Chefe `idle` e `cansado` refeitos com a mesma luz de noite das outras poses.
- `cena_final_fenda`: refeita com a Lume nova no lugar da coruja.
- Nota do canto: `nota_canto_placeholder` = nota baixa (roxa).

## Já ligados no código (2026-12-11)
Tudo da lista abaixo, menos `lume_escalar` (sem cipó no mapa) e as poses de salto não usadas.
Novos: `rouxinois_dormindo_placeholder.png` (recorte do .jpg) e `sala3_poco_largo` (horizontal).

## Arquivos novos (lista original) (próximas tarefas, já aprovadas pelo Jean)
- Lume: `lume_assobio`, `lume_escalar`, `lume_dano` (_placeholder).
- Morcego fluido: `bat_voo_1..8`, `bat_pendurado`, `bat_solta`, `bat_aviso`, `bat_mergulho`, `bat_atordoado`.
  Comportamento proposto: pendurado -> solta e cai 0,3 s -> voo irregular (~11 Hz) -> aviso 0,4 s ->
  mergulho em arco -> recua; o Assobio atordoa e ele cai.
- Chefe guardião (3 poleiros): `rouxinol_chefe_ameaca`, `rouxinol_chefe_carga_baixa`, `rouxinol_chefe_salto`,
  `poleiro_alto`, `poleiro_raiz`, `laje_rachada`, `nota_alta`, `nota_baixa`.
- Fenda: `flor_apagada`, `penas_caidas`.
- Fundos por sala em `assets/art/fundos/`: `fenda_camara`, `sala3_poco`, `sala5_tunel`, `sala6_vao`
  (refeito, com o abismo), `rouxinois_dormindo`. Hoje o jogo usa um fundo único
  (game.gd), então falta um fundo por sala.

## Vídeos de flashback
Prompts em `/mnt/project-files/lume-design/prompts-videos-flashback.md` (fora do repo). Mestre do treino na
memória = a "ave grande de luz" do eco "duas aves" (confirmado pelo Jean). Vídeos em `assets/video/` como Ogg Theora (.ogv), o único
formato que o VideoStreamPlayer do Godot 4.3 toca. Prontos: `flashback_assobio_placeholder.ogv` (ave de luz assobia e acorda as plataformas, Lume observa), `flashback_planar_placeholder.ogv` (ave de luz
plana sobre o abismo, Lume observa) e `flashback_boitata_placeholder.ogv` (refeito em 2026-12-13: chamas
acesas, o rouxinol preso canta notas violeta pedindo ajuda, as chamas se apagam uma a uma, o Boitatá de escamas âmbar sobe e
suga as notas do bico; o rouxinol fica sem voz). No jogo (hud.mostrar_lembranca): Assobio no eco-lição da entrada da sala 3 (a Lume já começa sabendo assobiar),
Planar ao pegar a pena dourada e Boitatá no final, depois de soltar a presa. Toque na tela ou botão de ação pula.

## Corrida da Lume
`lume_run_01..12_placeholder.png` (192x160): ciclo tirado de um vídeo do Gemini (correndo no lugar, fundo magenta),
12 quadros espaçados ao longo de 21 quadros do vídeo. Substitui os `lume_walk_*` na corrida; `lume_walk_1` segue no arranque.

## Rouxinol chefe animado, raízes e ícone
`assets/art/rouxinol/parado_01..48` e `voo_01..12` (placeholder): quadros tirados de vídeos do Gemini;
ficam um pouco mais apagados que as poses antigas. `raizes_porta_placeholder.png`: raízes que trancam o atalho.
`assets/icon/`: ícone provisório do app (192 e adaptativo 432).

## Movimento dos itens e vinheta
Os itens usam o desenho parado com `itens_vivos_placeholder.gdshader` e `scripts/objects/vivo.gd`.
A vinheta (`assets/video/vinheta_bentevi.ogv`) é a versão paisagem do vídeo de `feira-viva/docs/arte/vinheta/`.

## Sala 4, descida e dueto
`fundos/sala4_parede_fundo_placeholder.jpg` (parede rachada)
foram gerados no Gemini com o fundo do túnel como referência de estilo. `video/flashback_duas_aves_placeholder.ogv`: a ave de luz e a
pequena em dueto (imagem de referência tirada do vídeo do Assobio). `audio/batidas_placeholder.wav`: sintetizado em Python (madeira, pedra e raiz).

## Transição raízes → subterrâneo
`mapa_raizes_placeholder.jpg` (em docs/arte): mapa em corte das 8 partes, referência da composição (a sala 8 fica sob a floresta,
ligada pelo poço e por um túnel). Para compor sem emendas: `tile_terra_placeholder.png` (terra e pedra pintadas no Gemini, sem espelhar),
`fundos/sala7_descida_fundo_placeholder.jpg` (parede do fundo do poço, um só quadro do topo ao breu, `fundo_exato`), bordas com contorno irregular e escurecimento (`irregular`, `escurece` nos blocos) e
`raizes_penduradas_placeholder.png` (raízes que descem das bordas; Gemini, fundo magenta removido).
`bat_chao_placeholder.png`: morcego atordoado deitado no chão (Gemini, fundo magenta removido).
`tile_raizes_placeholder.png`: massa de raízes do labirinto da sala 5 (Gemini); a textura fica presa ao mundo, então blocos vizinhos continuam a mesma pintura.

## Rouxinol chefe: canto, ouvindo e cansado animados (2026-12-12)
`assets/art/rouxinol/canto_01..36`, `ouvindo_01..40` e `cansado_01..54` (placeholder): vídeos do Gemini (Veo) feitos
a partir da pose desenhada sobre magenta, câmera parada. Trecho que fecha em laço escolhido pela menor diferença entre o
primeiro e o último quadro, 12 quadros por segundo, magenta retirado com desmistura da cor (os anéis de luz do canto ficam
semitransparentes), recorte centrado no corpo, pés na base, mesma altura da pose desenhada. Depois vieram `ameaca_01..54` e
`carga_baixa_01..50` (todas as poses do chefe agora animadas) e `dormindo_01..79` (os dois no galho depois da luta, no
lugar de `rouxinois_dormindo_placeholder.png`; o vídeo trouxe penas soltas no fundo, então o recorte guarda só a maior mancha
ligada). Por fim `preso_01..79` (2026-12-13): o rouxinol pequeno preso nas raízes respira assustado, se debate de leve e
abre o bico sem som; laço de 6,6 s, mesma altura de `rouxinol_preso_placeholder.png`. A `fenda_luta.gd` já anima os quadros
sozinha enquanto a presa está presa.

## Sala 7 inteira (2026-12-12)
`fundos/sala7_inteira_fundo_placeholder.jpg` (1920x1980, `fundo_exato`): um só quadro do Gemini, da floresta à noite no alto
ao poço de raízes embaixo, com a boca do poço na largura do buraco do jogo (26% a 77%). Substitui o fundo da antiga sala 7b,
que virou parte da sala 7: a câmera segue a Lume na descida sem trocar de enquadramento.

## Boitatá (2026-12-12)
`docs/arte/boitata_folha_fisionomia_placeholder.jpg`: folha de personagem (Gemini, a partir do Boitatá do vídeo do eco e no formato
da folha da Lume). `assets/art/boitata/boitata_parado`, `_bravo` e `_roubando_placeholder.png`: poses de lado, viradas para a
esquerda, fundo magenta retirado (no "roubando" o recorte poupa o violeta da corrente do canto). Ainda não entram no jogo.
`assets/art/boitata/parado_01..64` (2026-12-13): vídeo do Gemini a partir da pose parada; enrolado, chamas tremulando,
respiração lenta e uma passada de língua; laço de 5,3 s a 12 quadros por segundo, mesma altura da pose desenhada. Também
ainda não entra no jogo. `bravo_01..84` (2026-12-13): sibila de boca aberta, a juba de fogo cresce e as rachaduras brilham,
corpo balança ameaçando; laço de 7 s (a baforada de fogo que se solta do corpo foi tirada no recorte). `roubando_01..58`
(2026-12-13): de boca aberta, suga a corrente violeta de notas que entra pela esquerda; laço de 4,8 s (fecha menos liso que
os outros, porque a corrente corre). O recorte poupa o violeta e tira as notinhas soltas que o vídeo espalhou no fundo; a
corrente sai do quadro pela esquerda, mais comprida que na pose parada (984x604 contra 637x600, mesma altura da cobra).
Nenhum dos três entra no jogo ainda.


## Bichos das Raízes (2026-12-12)
Gerados no Gemini (Nano Banana) com a prancha de estilo (Lume, rouxinol, morcego e besouro) como
referência: uma folha por bicho, poses lado a lado, fundo magenta. Recorte: tira o magenta
(desmistura), separa as poses pela mancha maior, e todas as poses do bicho mantêm a mesma escala da
folha. Arquivos em assets/art/bichos/<bicho>_<pose>_placeholder.png, olhando para a direita.
- aranha: pendurada (o fio de seda da folha foi apagado; o jogo desenha o fio), encolhida
- sapo: parado, incha, salto, assustado
- formiga: andando_1, andando_2 (o jogo desenha a fila com uma formiga repetida)
- lacraia: andando_1, andando_2, costas
- taturana: andando, enrolada
- tatu: aberto, bola
No jogo, bicho.gd usa uma escala só por bicho, tirada da pose de referência (pose_ref), para o
sapo saltando continuar maior que o parado, como na folha. Ainda são quadros parados (sem vídeo).

## Poço alto, sala 3 (2026-12-13)
sala3_poco_alto_fundo_placeholder.jpg (2880x2160, fundo_exato): pintado no Gemini a partir do poço
antigo, com o chão só numa faixa fina embaixo (pedido de novo: na primeira versão o chão ocupava um
quarto da altura e ficaria no meio da sala). Substitui a pintura repetida espelhada, que mostrava emenda.

## Sala 4 alta (2026-12-13)
sala4_alta_fundo_placeholder.jpg (3840x2160, fundo_exato): pintado no Gemini a partir da parede antiga.
A rachada grande ficou no centro, onde está o eco (x 14400). O chão pintado começa a 89% da altura;
o fundo_rect tem 2315 de altura (7% esticado) para ele cair no chão do jogo (y 980).

## Cenas pintadas e bichos caídos (2026-12-16)
Arte de cenário passa a ser feita no modelo de docs/06-cenas-pintadas.md (pintura da sala inteira + física invisível,
objetos recortados da própria pintura). Moldes e pedidos por sala em `docs/arte/cenas/<sala>/pedido.md`.
Falta gerar, para o desfecho dos bichos: `bichos/<nome>_caido_placeholder.png` (sapo, taturana, tatu,
lacraia, aranha; as formigas não levam bicada), o bicho de costas, patas para cima, mesma escala e luz das outras poses, fundo transparente.

## Bichos do Mangue (2026-12-19)
Gerados no Gemini (folhas 4x3, fundo magenta, uma folha por grupo de movimentos) e recortados com
`tools/recortar_bichos.py` (mesma escala em todas as folhas do bicho; pés na base). Folhas originais em
`/mnt/project-files/mangue-bichos/folhas/`. Arquivos `assets/art/bichos/<bicho>_<pose>_placeholder.png`, olhando para a direita.
- chama_mare (garra grande à direita; o código espelha): parado_1..2, andando_1..6 (andar de lado), subir_1..2, escudo_1..2,
  descer, virar_1..3, dano, caido, atordoado, agachado, entrar_1..2, toca, sair.
- baiacu: nadando_1..8, parado_1..2, alerta, engolindo, inchando_1..2, inchado_1..4, inchado_susto, inchado_calmo,
  esvaziando_1..2, pisado, quique.
- maruim (um mosquito; o código desenha a nuvem com vários, cada um na sua fase de asa): voo_1..6, voo_cima, voo_baixo,
  mergulho, picando, susto, exausto.
O código troca de quadro por tempo e estado (andar a 9 quadros/s, garra em 2 passos, virar em 3, baiacu engole, incha em 2
passos, boia em 4 quadros e esvazia em 2). Sem `_desenho_provisorio`: se faltar o arquivo, cai no desenho simples.

### Arte do Mangue para bichos das Raízes (2026-12-19)
Quadros em `assets/art/bichos_mangue/`: `morcego_pescador_*` (voo 1-8, pendurado, aviso, mergulho 1-3, pesca, subida, solta, dano,
chao, caido), `aranha_mangue_*` (descendo 1-4, pendurada 1-2, bote, encolhida, subindo 1-2, dano, caido), `taturana_mangue_*`
(andando 1-8, enrolando, enrolada, dano, caido), `lacraia_mangue_*` (andando 1-8, alerta, dano, costas, caido).
O layout do Mangue tem `"variante": "mangue"`: `bicho.gd` procura `bichos_<variante>/<nome>_<variante>_<pose>` e cai na arte das
Raízes se faltar; `bat.gd` troca as texturas pelas do morcego-pescador. Raízes não muda (sem variante).
