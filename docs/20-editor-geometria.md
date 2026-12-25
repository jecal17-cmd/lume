# 20 - Editor de geometria (pedido do Jean, 25/12/2026)

Ver e mexer, no celular, em tudo o que colide ou fere, e levar o resultado para o jogo final.

## Como usar
1. Pausa → **Geometria**. O jogo continua rodando com os contornos por cima da arte:
   magenta = chão e paredes, ciano tracejado = plataforma que se atravessa por baixo, azul = água,
   verde = corpo da Lume, azul-claro = ataque da Lume, laranja = corpo do bicho, vermelho = área de dano do bicho,
   amarelo = portas, nós, gatilhos. O nome do bicho aparece em cima.
2. **Editar** pausa o jogo e libera a edição. **Ocultar** tira os contornos.
3. Toque num contorno para escolher. Arrastar o fundo anda a câmera; dois dedos dão zoom (ou − e +).
   - Bloco ou água: 8 alças quadradas (cantos e lados); arrastar por dentro move.
   - Polígono (chão em curva, rampa, galho): pontos brancos arrastam; o losango no meio da aresta cria um ponto novo
     (toque e arraste). **Apagar ponto** remove o ponto escolhido.
   - Corpo ou área de dano de um bicho, e a Lume: alças de largura e altura, e arrastar por dentro desloca.
     Vale para todos os bichos do mesmo tipo. **Restaurar** volta ao original.
   - **Nova plataforma** põe um retângulo no centro da tela. **Atravessar / sólido** liga e desliga o "pisa por cima,
     sobe por baixo". **Apagar** some com o item (**Desfazer** traz de volta).
4. Tudo é salvo sozinho no aparelho e volta ao abrir o jogo. **Zerar** (2 toques) volta tudo ao original.

## Levar para o jogo final
- **Copiar** põe as mudanças na área de transferência (e grava `Downloads/lume_geometria.json`, se o Android deixar).
  **Ver texto** mostra o mesmo texto para copiar à mão. Cole numa conversa com o Claude, ou salve num arquivo.
- `python3 tools/aplicar_geometria.py edicoes.json` aplica ao `data/<area>_layout.json` e ao
  `data/formas_geometria.json` (`--seco` só mostra). Os itens são achados pelo valor original, não pela posição na lista,
  então não quebra se o layout mudou de ordem; rodar duas vezes é seguro.
- Depois disso o jogo (inclusive o final) já nasce com a geometria nova, sem precisar do arquivo do aparelho.

## Formato (versão 1)
`{"versao", "area", "layout", "blocos": [{"orig": [x,y,w,h], "novo": [x,y,w,h] | null}], "aguas": [...],
"solidos": [{"orig": [[x,y],...], "novo": [[x,y],...] | null, "vazado"?}], "solidos_novos": [{"pontos", "vazado"}],
"formas": {"<tipo>/<caminho do nó>": {"tam": [w,h], "pos": [x,y], "orig_tam", "orig_pos"}}}`
Arquivos no aparelho: `user://geometria_<layout>.json` (da área) e `user://formas_geometria.json` (corpos).
`res://data/formas_geometria.json` é o das formas já aplicadas ao jogo.

## Limites conhecidos
- Muda a física e o contorno. A arte não acompanha: em sala sem pintura (Raízes), os tijolos desenhados ficam onde estavam.
- Forma de bicho vale para quem nasce pelo layout; chefes e bichos criados por código não leem `formas`.
- Bichos que redimensionam o próprio corpo por código (ex.: caranguejo com `forma.scale`) mantêm esse ajuste por cima.
- O editor lê toque direto (exceção à regra 5 do CLAUDE.md): é ferramenta de desenvolvimento.
- Teste: `test/test_geometria.tscn`. Foto: `test/captura_geometria.tscn`.
