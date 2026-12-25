# Área 7: Coração do Eco Profundo, volta à Fenda e final (SPOILERS)

> **Regra de movimento (Jean, 25/12/2026):** todo personagem se move como a Lume, e o andar da Lume é o modelo: fluido. Ver `docs/01-mecanicas.md`, seção "Movimento fluido".

Entrada: a descida fria, no fim do Sertão (pede `sertao_curado`). Sem poder novo: usa todos.
Dados em `data/coracao_layout.json`; testes `test/test_coracao.tscn` e `test/test_final.tscn`; alcance:
`python tools/alcance.py coracao --com planar,gancho,mergulho,brasa --volta`.

## Salas
| Sala | Nome | O que pede ou guarda |
|---|---|---|
| k1 | Boca quente | Pouso; salamandra |
| k2 | Ponte de cinza | gancho com fagulhas |
| k3 | Garganta acesa | subida; espinhos no alto (Brasa) |
| k4 | Lago morno | o paredão só se passa por baixo (Mergulho); Pouso |
| k5 | Corredor de espinhos | Brasa duas vezes; escama da última volta |
| k6 | Sala dos cantos | os doze cantos banidos, em bolhas que respondem ao Assobio; Pouso, mural, eco, a última palavra |
| k7 | Última vela | eco da canção guardada, Cururu, pavio curto, Pouso antes da luta |
| k8 | Volta do Boitatá | luta |
| k9 | A bolha diferente | a bolha que não abre; saída direta para a Fenda |

## Bichos
| Bicho | O que faz | Assobio |
|---|---|---|
| Fagulha | ronda, encolhe, risca reto; volta fraca (hora da bicada) | dorme 3 s |
| Salamandra | incha o papo e cospe uma brasa em arco | engole a brasa e soluça |
| Jabuti-brasa | casco aceso que queima; só a cabeça leva bicada | recolhe e apaga: vira degrau por 4 s |

## O Guardião de Brasa
Antes da luta a Lume ergue a lamparina e assobia. Ele ruge.
1. Sopro rente ao chão e brasas em arco; baixa a cabeça: três bicadas.
2. Some na terra e risca a arena em fogo, baixo (pular) ou alto (ficar no chão). Cada bicada devolve 1 de luz: a
   lamparina responde ao fogo dele.
3. Anéis de fogo com uma falha. Nem bico nem canto servem; a Brasa perto dele o faz parar, três vezes. É o mesmo fogo.
4. Ele baixa a cabeça. A ave grande de luz aparece acima da lamparina, desce e entra nela: a Lume se descobre
   (pedido do Jean, 22/12). Até aqui ela é a Lume pequena e preta; dali em diante é a ave branca, com o corpo e o
   tamanho da garça que a ensina e tudo o que é dela (olho branco que brilha, crista com pontas azuladas, bico curvo,
   cajado com a lamparina verde-água preso sob a asa). Fica assim (`garca` no save) e mais forte: a bicada vale 2 e
   alcança mais. A colisão é a mesma. As duas versões ficam no jogo. Os cantos sobem.
   Pergunta que fica: "De quem é a luz que você carrega?"

## O final, na Fenda
A bolha segue a Lume por todas as áreas. Perto dos dois rouxinóis a cena começa sozinha:
1. A bolha se abre sobre a presa. Ela canta três notas, e cada uma apaga a lamparina.
2. A Lume ergue a lamparina quase apagada. Os dois entendem, se calam e vão para casa.
3. O Boitatá chega e reacende a lamparina.
4. Com os 12 ecos: a mãe da Lume sai da lamparina, abre as asas e sobe. Sem eles, sobe só a luz.
5. A floresta acorda: luz de manhã, cantos, flores acesas. Créditos, e a tela "Os cantos voltaram para casa."
   "Continuar" devolve o jogo, com a manhã em todas as áreas.

## Decisões minhas (o Jean pode trocar)
- A luz da manhã cobre todas as áreas depois do final, inclusive as de caverna.
- O Boitatá da luta usa os quadros já aprovados (parado, bravo, roubando), 1 a cada 6, para pesar pouco no celular.
