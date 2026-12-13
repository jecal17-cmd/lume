shader_type canvas_item;
// Copia do fundo que entra por cima da anterior: a borda esquerda aparece aos poucos,
// e a emenda some sem espelhar a pintura.

uniform float emenda = 0.3;   // fracao da largura da pintura usada na transicao

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.a *= smoothstep(0.0, emenda, UV.x);
	COLOR = c;
}
