# Prompts de imagem: luta da Fenda (Nano Banana)

## Como usar
1. Gere primeiro a **imagem base de cada rouxinol** (1A e 2A). Depois mande a base junto como referência em cada pose seguinte, pedindo "same character as the reference image". É isso que mantém o personagem igual entre as poses.
2. Mande junto também `assets/art/lume_idle.png` (e, se quiser, `memoria_planar.png`) como **referência de estilo** em todos os prompts.
3. O Gemini não gera fundo transparente de verdade. Por isso os prompts pedem fundo magenta chapado (#FF00FF), que eu removo depois. Se vier com sombra no chão ou degradê, peça de novo.
4. Gere em 1024x1024. Eu reduzo para o tamanho do jogo: a presa fica com ~96 px e o chefe com ~256 px (a Lume tem 128).
5. Os nomes de arquivo já levam "placeholder" (regra 4).

## Bloco de estilo (já incluído em cada prompt)
> Hand-painted 2D game sprite, storybook illustration style, soft painterly shading with visible brush texture, muted dusk palette of deep teal, petrol blue and warm brown, gentle rim light, clean readable silhouette, strict side view facing LEFT, full body visible, centered, no ground, no shadow, no text, isolated on a flat solid pure magenta (#FF00FF) background.

---

## 1. A criatura presa (rouxinol pequeno, jovem)
Visual: menor que a Lume, redondinho, plumagem marrom-clara e macia, olho grande e assustado. Está **preso pelo corpo** numa fenda de pedra, com raízes em volta das asas. O bico fica livre e entreaberto, mas não sai som nem luz dele, porque o canto foi roubado.

**1A. `rouxinol_preso_placeholder.png` (base)**
> Small young nightingale curled tightly into itself, round fluffy body, soft light-brown plumage with pale cream belly, slightly rusty tail tucked around the body, big dark frightened eye with thin pale eye-ring. Thin dark twisting roots wrap around its body and wings, holding it stuck inside a narrow crack of mossy dark stone. Its beak is free and slightly open, as if trying to sing, but nothing comes out. Sad, fragile, vulnerable mood. The crack and roots are part of the sprite. Hand-painted 2D game sprite, storybook illustration style, soft painterly shading with visible brush texture, muted dusk palette of deep teal, petrol blue and warm brown, gentle rim light, clean readable silhouette, strict side view facing LEFT, full body visible, centered, no ground, no shadow, no text, isolated on a flat solid pure magenta (#FF00FF) background.

**1B. `rouxinol_preso_solto_placeholder.png` (no final: fora da fenda, ainda sem canto)**
> Same character as the reference image: the small young nightingale, now freed from the roots and out of the stone crack, standing on its feet, wings slightly open, looking up with a hopeful but tired expression. Beak closed, quiet, a little sad: its voice is still missing. Hand-painted 2D game sprite, storybook illustration style, soft painterly shading with visible brush texture, muted dusk palette of deep teal, petrol blue and warm brown, gentle rim light, clean readable silhouette, strict side view facing LEFT, full body visible, centered, no ground, no shadow, no text, isolated on a flat solid pure magenta (#FF00FF) background.

---

## 2. O semelhante (mini-chefe, rouxinol adulto)
Visual: cerca de 2x o tamanho da Lume. É **outro indivíduo**, não a presa aumentada: mais alto e esguio, adulto e desgastado pela viagem, marrom-avermelhado mais escuro, cauda longa ruiva e aberta em leque, penas da nuca eriçadas, borda de uma asa rasgada, faixa acinzentada no peito e olho escuro com anel claro. O canto aparece como **notas de luz fria azul-violeta** (o "canto estrangeiro" que apaga chamas).

**2A. `rouxinol_chefe_idle_placeholder.png` (base)**
> Adult nightingale, large and imposing but elegant, tall slender body with long legs, darker reddish-brown plumage, long rufous tail spread like a fan, ruffled raised feathers on the nape, one wing with a torn ragged edge from a long journey, pale grey band across the chest, dark eye with a pale eye-ring, tense protective posture, standing alert. A stranger from a far-away land. Hand-painted 2D game sprite, storybook illustration style, soft painterly shading with visible brush texture, muted dusk palette of deep teal, petrol blue and warm brown, gentle rim light, clean readable silhouette, strict side view facing LEFT, full body visible, centered, no ground, no shadow, no text, isolated on a flat solid pure magenta (#FF00FF) background.

**2B. `rouxinol_chefe_canto_placeholder.png` (fase 1: ataque de canto)**
> Same character as the reference image: the adult nightingale singing powerfully, chest puffed out, head thrown slightly up, beak wide open, wings half raised, tail fanned. A few small glowing cold blue-violet musical light-ripples leave its beak. Hand-painted 2D game sprite, storybook illustration style, soft painterly shading with visible brush texture, muted dusk palette of deep teal, petrol blue and warm brown, gentle rim light, clean readable silhouette, strict side view facing LEFT, full body visible, centered, no ground, no shadow, no text, isolated on a flat solid pure magenta (#FF00FF) background.

**2C. `rouxinol_chefe_cansado_placeholder.png` (a abertura em que o bico acerta)**
> Same character as the reference image: the adult nightingale out of breath after singing, head lowered, beak half open, wings drooping to the sides, tail closed and low, eyes half shut, vulnerable. Hand-painted 2D game sprite, storybook illustration style, soft painterly shading with visible brush texture, muted dusk palette of deep teal, petrol blue and warm brown, gentle rim light, clean readable silhouette, strict side view facing LEFT, full body visible, centered, no ground, no shadow, no text, isolated on a flat solid pure magenta (#FF00FF) background.

**2D. `rouxinol_chefe_ouvindo_placeholder.png` (fase 2 e final: escuta o Assobio e se acalma)**
> Same character as the reference image: the adult nightingale calm and listening, head tilted to one side, feathers smoothed down, wings folded, tail resting, soft curious and surprised expression, no aggression. Hand-painted 2D game sprite, storybook illustration style, soft painterly shading with visible brush texture, muted dusk palette of deep teal, petrol blue and warm brown, gentle rim light, clean readable silhouette, strict side view facing LEFT, full body visible, centered, no ground, no shadow, no text, isolated on a flat solid pure magenta (#FF00FF) background.

---

## 3. Efeito
**3A. `nota_canto_placeholder.png` (a nota do canto que apaga a luz)**
> A single glowing musical note made of cold blue-violet light, soft wavy glow trailing behind it, slightly eerie and beautiful, small game projectile sprite, hand-painted storybook style, centered, no text, isolated on a flat solid pure magenta (#FF00FF) background.

A onda em anel, o brilho do dano e o tremor eu faço em código, sem imagem.

## Opcional (dá para ficar com placeholder feito em código)
- Cena final parada, como a `memoria_planar` (1200x675):
> Wide storybook illustration, same painted style and palette as the reference image. Inside a dark mossy cave chamber with a large crack in the stone wall, a small teal owl-like bird holding a glowing green lantern stands facing two nightingales: a large adult nightingale with a long rufous tail and a torn wing, and a small young nightingale sheltered beside it. The small bird gestures with one wing toward its lantern, whose flame is weak and flickering, while faint cold blue-violet musical notes fade in the air. The adult nightingale listens with its head tilted, understanding. Quiet, tender, melancholic mood, soft light from the lantern, floating motes of light, no text.
