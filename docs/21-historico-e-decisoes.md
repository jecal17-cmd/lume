# Histórico, decisões do Jean, erros e ramos (atualizado em 25/12/2026)

Fonte: chat do projeto, threads, PRs e ramos do GitHub. Sem spoilers de roteiro (isso fica em `narrativa-bastidores.md`).
Legenda: **[Jean]** pedido ou decisão dele; **[nossa]** escolha de uma IA, que ele pode mudar.

## 1. O que vale hoje (regras vigentes)
- A **main só recebe com o sim explícito do Jean**. "Sempre na main" (10/12) foi substituído por "não altere mais nada no main" (19/12). A ida de 24/12 22:57 (PR #31) foi autorização única e já foi usada; nova ida pede novo ok. Merge também só depois de cartão tocado por ele (recado do coordenador não vale).
- Trabalho em ramo `claude/...`; antes de aplicar correções, mostrar antes e depois em imagem (regra 11). Exceção: 19/12, "terminar o Lume" (regra 15), sem perguntas, tudo registrado em `09-plano-final.md`.
- Imagens novas: Gemini do Jean, pelo Chrome dele (cota ~15/dia, dividida entre threads). Não gastar ElevenLabs em imagem.
- Fundo magenta/verde chapado para recorte; movimento fluido igual ao andar da Lume (regras 16 e 17); Lume tem 2 asas e 2 patas, sem mãos (regra 12); colisão tem de bater com o desenho; coerência é de DESENHO (escala, altura da vista, bioma, transição desenhada), nunca só de cor.
- Ao mandar APK, dizer o que contém; o título do jogo mostra "build <commit> <ramo>".

## 2. Linha do tempo dos pedidos do Jean
- **10/12** APK de teste, sons e música placeholder (ElevenLabs, PR #2), mini-chefe da Fenda (v0.9). Avaliação do jogo; **ficar no Godot**.
- **10/12** "Me dá o APK" (APK v0.9 pelo Actions). Autorizou o merge do mini-chefe ("a outra IA já finalizou"). "Quero que ela volte sozinha depois de uns segundos": luz apagada pelo canto volta em 4 s. Liberou o domínio do ElevenLabs no ambiente; sons no PR #2.
- **11/12** Aprovou todos os itens da avaliação (chefe guardião de 3 poleiros, 1ª afinação com 1 nota, Assobio solta a presa, pergunta final nova, flores apagadas). Lume não é coruja; folhas v1 aprovadas ("eu gosto desse modelo"). Morcego fica, mais fluido. Ecos viram flashbacks (vídeos).
- **11/12** "Já substitua as imagens no main" e "gere os vídeos faltantes e inclua": arte nova (PR #3), vídeos Planar e Boitatá (PR #4) e Assobio (PR #5). Os vídeos vêm do Gemini e ele os baixa e anexa.
- **12 a 16/12** (feito em sessões do VS Code dele e threads que não aparecem na lista; só os PRs mostram): revisão técnica de 12/12 (PR #6 fechado, refeito no #8: morte por queda avisa uma vez, contato machuca enquanto encosta, ritmo da Fenda no relógio do jogo, pausa não abre sobre lembrança, CI roda teste, pacote `com.lumeocantoperdido`); fundos novos das salas 5 a 8 (#9 a #11), poço da volta da pena (#12), Boitatá animado a partir de vídeos do Gemini (58/84/64 quadros, ainda fora do jogo), câmera por sala, cenas pintadas das Raízes e contato (#13).
- **13 a 17/12** Correções da revisão técnica (PRs #7 a #13): fundos, chão alinhado, poço, fase 1 e 2 das cenas pintadas; regra 9 (cenário pintado, Godot só põe a física invisível).
- **17/12** "Leia a documentação e comece a fase 2": estrutura e mecânica primeiro, depois imagens no Gemini. Mangue M1 a M7 pintadas (PRs #14 a #23). Rejeitou a M2 do "Claude Duet" (vista aérea de delta, céu aberto, chão de tijolo): vista sempre ao nível da lama.
- **18/12** Fase 1: plataformas do Assobio e parede rachada feias; formigas passando por cima da Lume; lacraia atravessando laje e virando "graveto" (pedir fatias que dobram); geometria que acaba antes do desenho; Lume flutuando ao voltar à sala 1; rouxinol solto "parece foto pulando"; maior "cansado" não faz sentido. Feito no PR #22.
- **19/12** "Gere os sprites dos inimigos do mangue, movimentos naturais, não stop motion" (PRs #25 e #27). **"Não altere mais nada no main."** Depois subiu só as imagens dos bichos. Pediu o prompt "terminar o Lume" (guia: `roteiro-narrativo.md`, sem perguntas, contínuo).
- **20/12** Refazer a Lume no cipó (subida e descida com 6 quadros) com fundo rosa/verde; refazer M3 e M6 no estilo das outras. Mostrar antes de aplicar.
- **21/12** "Revise todas as imagens, crie coerência, com transição bem definida." **22/12 01:30** reprovou a versão por cor: o problema é o desenho (árvores baixas com raiz alta 1:1 com a Lume viram floresta 20:1; altura da raiz muda; falta entrada de caverna, subida, descida). Aprovou o estilo da M5 ("Sim, continue").
- **22/12** Toca misturada com a água reprovada (entrada em chão seco, água só ao lado e mais baixa). M1 a M3 jogadas no celular: "Terrível" (geometria fora da imagem, escala, emendas); "faça para todas as salas". Descida da Lume na M1 ruim. Sala 2: sombra nos troncos, andando dentro da água, parede no alto, Lume atrás do toco com lama livre à frente. Caranguejo: não tirar; **buraco/toca diferente por sala, com a terra do lugar** (idéia dele).
- **24/12** Sprite do gancho (a raiz que a Lume lança) e Lume pendurada, todos os movimentos, balanço livre com vários quadros, prende só nos pontos marcados. Tédio estilo Sonic (sequência dele; tempos finais 20 s, +10 s, +10 s; ao voltar, baforada inteira antes do comando). Aprovou os desenhos, "mais quadros". **Regra de fluidez** para todos os personagens (andar da Lume = modelo). Reprovou a prévia do tédio ("meio stop motion"): precisa vídeo do jogo rodando, não GIF de quadros.
- **24/12 22:57** Autorizou juntar tudo na main e gerar APK. **23:37** com prints: Margem do socó (M10) já estava certa, não baixar; toca dos caranguejos (entrada Canal da maré, saída Árvore queimada) a Lume passa por trás do cenário; M11 pintada ao nível da água mas fica acima da M10 (lama): repintar como galho alto, sem água. A Lume deve pisar no **meio** do caminho pintado.
- **25/12 (madrugada)** Voz: tédio "muito curto", "não parece tédio, parece só que ela é chiliquenta"; níveis com intervalo maior; o xilique só para quando o jogador voltar; baforada antes do movimento. "Só apareceu uma mão apontando pro jogador, que não deveria" (fogo do tédio, refeito sem mãos). "Pq tem um quadro de cabeça pra baixo?" (giro do gancho; ela se pendura de cabeça para baixo; passagem refeita com 4 poses de giro). Aprovou o gancho, tédio e bichos "mais quadros"; "está meio stop motion" levou à regra 17. Preocupação dele: um ramo aberto (VS Code, `mangue-m13-novo`) podia sobrescrever o trabalho; combinado: cada lado dá `git fetch`, sem force-push.
- **25/12** Colisão deve bater com o desenho (bichos e cenário); árvores grandes: **tronco sólido, passa por cima** (escolha dele no cartão); editor de geometria no jogo (Pausa > Geometria > Copiar, aplicar com `tools/aplicar_geometria.py`); **um APK completo** com tudo.

## 3. Escolhas nossas (não são decisões dele)
- Ordem das áreas no prompt final (Raízes, Fenda, Mangue, Grota, Mata, Marés, Sertão, Coração) e esqueleto pós-Mangue (roteiro não definia).
- Tecla V / botão Y / botão de toque do gancho; tela final da Fenda com "Continuar"; 2 nós na sala 2; final do socó pede Assobio perto do ninho (17/12, a confirmar).
- Mangue 6, 9, 10: manter árvores gigantes centrais e repintar só as pontas (22/12, ele pode pedir tudo baixo).
- Tocas (25/12, coordenador): manter a terra tingida da main; o buraco pintado fica parado em `claude/caranguejo-toca`.
- Árvores sólidas: piloto só na M2 (3 árvores, degrau de 90 px nas raízes), aguardando a opinião dele antes de M3 a M12.
- Limite da cota do Gemini por thread (~7 a 8 imagens por dia).

## 4. Erros e causas (para não repetir)
| Erro | Causa | Regra que ficou |
|---|---|---|
| Coerência por cor/tom (21/12) | Li "coerência" como paleta | Coerência é de desenho; medir escala, altura de vista, bioma, transição |
| Mangue 1 a 3 "terrível" (22/12) | Conferência só por testes automáticos e capturas; pintura esticada por warp por coluna; M1 4x maior que M2; tocos com colisão 60 px acima | Nunca warp (só deslocamento uniforme); conferir em 2340x1080 com `--toque` e `--debug-collisions`; testes não pegam isso |
| Sala 2: Lume no fundo da lama | Grade mede distância à superfície pintada, não se é a superfície certa | Perguntar: há chão pintado livre à frente e a Lume passa atrás de algo mais próximo? Só então baixar |
| Faixa preta/chão espelhado embaixo | Folga de 150 px da câmera de toque preenchida com espelho | `folga` por sala em `paineis.json`; nunca espelhar |
| Merge "em nome do Jean" sem cartão (21/12) | Regra permanente antiga | Só com cartão/sim dele |
| APK errado instalado (25/12) | APK de `pintura-areas`, base antiga, sem tédio/gancho/chão novo | Build no título; sempre dizer o conteúdo do APK |
| Teste do tédio/gancho intermitente | `test_visual_gancho` amostrava em quadro de render; o desenho atualiza na física | Amostrar no passo de física; não afrouxar limites |
| Prévia do tédio reprovada | GIF de poucos quadros, sem código contínuo | Vídeo do jogo a 30+ qps, conferido |
| Asa virando mão no Gemini | Prompt sem restrição | Pedir "sem mãos, sem dedos, sem braços" |
| Gemini: cota esgotada falsa | Modo voltou a Auto | Trocar para o modo certo (Hydrogen/Helio) e reenviar |
| Gemini copia a pintura antiga | Pintura velha junto do molde | Conversa nova por painel, só molde + estilo; pedido de correção na mesma conversa não gera imagem (exceto edição, às vezes) |
| Gemini erra altura do chão (~10 a 30 px; M11: ~118 px) e ignora vãos/posições horizontais | Limitação do modelo | Medir com régua, deslocar uniforme, misturar só o que bate |
| Chrome desconectava / aba travava ao digitar | Extensão, texto longo | Digitar por `execCommand('insertText')`; uma aba só |
| Container perde scripts em /home/user/work | Efêmero | Scripts úteis ficam em `tools/` no repositório |

## 5. Ramos e PRs (GitHub jecal17-cmd/lume, 25/12)
Autores no git: "Claude" = threads do projeto; "Jean" = commits feitos na máquina dele (Claude Code do VS Code, e o próprio Jean); "Instinct Agent" só aparece em `gh-pages` (APK web v0.8, 10/12). "Claude Duet" pintou M1/M2 em `fase2/pintura-mangue`.

**Main (24ed388, PR #31, 25/12):** gancho, tédio, fluidez, chão do Mangue baixado, toca (terra tingida), Mata C1 a C4, Mangue M2/M9 a M13 repintadas pelo VS Code. PRs #1 a #31 todos mesclados, exceto #6.

**Em andamento, fora da main (o mais novo é o 0xithr):**
- `claude/project-thread-0xithr` (774aebd): **APK completo**: main + Mata C5 + editor de geometria + colisões dos bichos + árvores sólidas M2 + M11 galho alto + build no título. Actions verde, run 51810161367. Base desta documentação.
- `claude/project-thread-90jkmv` (colisões), `claude/project-thread-na1tn9` (editor de geometria), `claude/m11-galho-alto-2` (M11), `claude/pintura-areas` (Mata C5, Jean): todos já dentro do 0xithr.
- `claude/caranguejo-toca`: buraco pintado fixo; conflita com a main; parado.
- `claude/m11-galho-alto`: moldes, substituído por `-2`.

**Já na main (podem ser removidos, só listar):** `caverna-agua-toca`, `coerencia-passagens-2`, `descida-lume-m1`, `mangue-m13-novo`, `mangue-m3-m13`, `mangue-novo`, `plano-final-20261219`, `project-thread-0rc1i1`, `-nr2qp7`, `-smk53l`, `-uwk7xb`, `-xdew99`, `-ysc5b8`, `regra-fluidez`, `sprites-inimigos`.

**Mesclados por squash (aparecem "à frente" da main, mas o PR foi aceito; descartáveis):** `ajuste/camera-por-sala` (inclui vídeo Boitatá fora do jogo), `chaos-alinhados`, `fundos-galhos`, `fundos-novos`, `poco-volta-da-pena`, `revisao-no-main`, `sala1-saida`, `fase2/contato-e-cenas`, `fase2/pintura-mangue` (obra do Duet, M2 descartada), `project-thread-2kenpz`, `-3wkh8t`, `-jfmxbs`, `-n6rgrc`, `-tgxrcj`, `-6ki71v`, `docs/contexto-19-12`, `propostas/*`.
**PR #6** (`correcoes-revisao`) fechado sem merge; o nome de pacote `com.lumeocantoperdido` já está na main por outro caminho.
**`gh-pages`:** APK web v0.8 do Instinct Agent, antigo.

## 6. Pedidos do Jean sem atendimento completo
Conferir com ele antes de dar por fechado:
1. **Toca dos caranguejos (22/12): ele pediu "uma pintura diferente de cada sala"** ("É exatamente ter uma pintura diferente de cada sala", caranguejo igual, sem tirar). Hoje vale a terra tingida da main, escolha do coordenador em 25/12, não dele. O buraco pintado está parado em `claude/caranguejo-toca` (feito M2, M4, M5, M7, M8; faltam M1, M6, M9, e M4/M5/M7/M8 precisam ficar diferentes). Ele ainda não foi consultado.
2. **Aros do gancho pintados nas M5 e M7** (parte do pedido de coerência de 21/12): ~11 imagens, parado por cota; hoje aros do jogo.
3. **Fluidez de todos os personagens (25/12)**: só código foi aplicado; faltam desenhos novos (Mapinguari 12 quadros, escorpião, chicote, jabuti, caracol, sapo e grilo pulando, Saci, Iara, cobra, moreia, louva-a-deus, soco-boi, medusa, ostra, tatu; garça do giro/balanço hoje recolorida). Docs/19.
4. **Terminar o Lume (20/12, "não deixe nada de fora")**: Mata só C1 a C5 pintadas (5 de 10 salas), Marés, Sertão e Coração (39 salas) sem pintura, Boitatá e final sem implementação; flashbacks e vídeos do Boitatá animado não tocam no jogo (nenhum código toca vídeo); Mergulho e Brasa indefinidos.
5. **Fase 1**: voo da presa ainda procedural (quadros reais de voo pedidos em 18/12); conferir no celular.
6. **Lume no cipó (20/12)**: ele pediu para mostrar antes de aplicar; está na main (PR #30) sem um "aprovo" explícito dele no registro.
7. **Reflexo de cabeça para baixo** sob as salas de água (ofertado em 25/12 "se quiser eu corrijo") e **2º gancho em Primeiros nós** (pulo mais perto da beira): aguardam resposta dele.
8. **APK completo e árvores sólidas (25/12)**: ele ainda não confirmou que testou (build 774aebd); opinião sobre as 3 árvores da M2 pendente; editor de geometria não testado em celular real; quando ele colar o JSON, aplicar.
9. **Arte sem "placeholder" no nome** (regra 4): decisão em aberto desde 10/12.
10. **Mangue 6, 9, 10**: ele pediu árvores na proporção; só as pontas foram repintadas (escolha nossa).
11. Pedido de 20/12 "atualize a documentação no main": docs estão em ramos; main só com sim dele.
12. Regra 15 (terminar sem perguntar) vs regra 11 (mostrar antes): conflitam; vale a 11 depois que ele reprovou trabalhos sem ver (22/12).

## 7. Pendências técnicas
- Jean: testar o APK completo (build 774aebd); opinar sobre as árvores sólidas da M2 antes de repetir em M3 a M12; dizer se quer o buraco pintado dos caranguejos; novo ok para ir à main.
- Gemini (cota): aros do gancho M5 (11) e M7 (14), garça do giro/balanço (hoje recolorida), andar do Mapinguari e lista em `19-fluidez.md`, sapo/grilo pulando, escorpião/chicote/jabuti/caracol andando.
- Mata C1 a C5 pintadas; áreas 5 a 7 (Marés, Sertão, Coração) ainda sem pintura (39 salas); decisão dele (22/12) pendente: deixar para depois de aprovar as 3 primeiras áreas.
- Mapinguari: movimento; Pausa > Geometria: ajustes dele voltam colados no chat.

## 26/12 - fundo em camadas (pedido do Jean)
"Quero que o fundo das salas tenha layers e sensação de movimento. Mantenha a arte atualizada na frente, como máscara. Para
todas as salas. Coloque isso na documentação como regra." Virou a regra 18 do CLAUDE.md e a seção "Fundo em camadas" de
docs/06. Leitura nossa: máscara automática da própria pintura + fundo distante procedural, sem imagem nova do Gemini.
