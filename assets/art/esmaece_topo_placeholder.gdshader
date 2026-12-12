shader_type canvas_item;
// O topo da imagem some no cenario de cima: alfa 0 em y0 (mundo) e cheio em y1.

uniform float y0 = 980.0;
uniform float y1 = 1180.0;

varying float mundo_y;

void vertex() {
	mundo_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.a *= smoothstep(y0, y1, mundo_y);
	COLOR = c;
}
