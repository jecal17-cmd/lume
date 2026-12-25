# Área 6: Sertão de Brasa

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Entrada: o rio que seca, no fim do Manguezal das marés. Poder novo: **Brasa** (Brasa-mestra, s3). Guardião: o **Mapinguari**.
Dados em `data/sertao_layout.json`; teste em `test/test_sertao.tscn`; alcance:
`python tools/alcance.py sertao --com planar,gancho,mergulho --volta` (espinhos e teias fecham o caminho até a Brasa).

## Salas
| Sala | Nome | O que ensina ou guarda |
|---|---|---|
| s1 | Rio seco | Pouso; o primeiro calango-pedra |
| s2 | Fila das tochas | tochas de pedra apagadas; cinza fria |
| s3 | Casa das teias | Pouso; Brasa-mestra; a teia que ela abre; pena no alto |
| s4 | Chaminé queimada | subida; espinhos na saída |
| s5 | Vento quente | atravessar entre rajadas |
| s6 | Praça das brasas | Pouso, mural, Cururu |
| s7 | Poço de espinhos | descida; apito de barro, pena atrás dos espinhos |
| s8 | Rachadura fria | eco das chamas; Pouso antes da luta |
| s9 | Clareira do Mapinguari | luta |
| s10 | Descida fria | saída para o Coração do Eco Profundo |

## Brasa
Acende por 3 s num raio de 110 px, queima espinhos e teias e gasta 1 de luz, que volta em 10 s. O jogo mostra o custo
na lamparina e não explica.

## Bichos
| Bicho | O que faz | Assobio |
|---|---|---|
| Escorpião de cinza | de frente as pinças aparam; ergue o ferrão, crava e fica preso 1,1 s | trava com a cauda erguida |
| Calango-pedra | vira pedra quando a Lume olha; corre quando ela dá as costas | foge por 2 s sem ferir |
| Traça de cinza | acorda com a luz e pousa na lamparina; a Brasa a desfaz | fecha as asas e cai |

## Mapinguari
Coberto de espinhos secos: a bicada resvala até a Brasa queimá-los.
1. Anda, ergue os braços, soca: duas ondas pelo chão e o punho preso. Quatro bicadas.
2. Os espinhos voltam (e outra vez no terceiro acerto). A boca da barriga puxa o ar; o soco derruba pedras. Cinco bicadas.
3. Ele senta e treme: a brasa do peito se apagou. A Brasa da Lume a acende. Ele sai de cima da rachadura fria, que tapava
   com o corpo. Pergunta que fica: "Quem apaga o fogo sem deixar cinza quente?"
