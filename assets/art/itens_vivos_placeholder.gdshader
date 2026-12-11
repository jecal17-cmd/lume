shader_type canvas_item;
// Movimento dos itens sobre o desenho parado. modo: 0 eco (ondula e pulsa),
// 1 pena (a ponta balanca e um brilho percorre), 2 chama (so as cores quentes tremulam).

uniform int modo = 0;
uniform float fase = 0.0;

varying vec4 tinta;

void vertex() {
	tinta = COLOR;
}

void fragment() {
	vec2 p = UV;
	float t = TIME + fase;
	if (modo == 0) {
		p.x += sin(p.y * 14.0 - t * 4.0) * 0.030 + sin(p.y * 27.0 - t * 6.5) * 0.012;
		p.y += sin(p.x * 11.0 + t * 3.0) * 0.014;
	} else if (modo == 1) {
		p.x += sin(p.y * 5.0 + t * 2.6) * 0.045 * (1.0 - p.y);
	}
	vec4 c = texture(TEXTURE, p);
	if (modo == 0) {
		c.rgb *= 1.05 + 0.3 * sin(t * 3.1 - p.y * 6.0);
	} else if (modo == 1) {
		float faixa = fract(t * 0.35) * 2.4 - 0.5;
		c.rgb += vec3(1.0, 0.96, 0.8) * exp(-pow((p.y + p.x * 0.4 - faixa) / 0.07, 2.0)) * 0.55;
	} else {
		float chama = 0.5 * sin(t * 7.3) + 0.3 * sin(t * 13.1 + 1.7) + 0.2 * sin(t * 23.0 + 4.0);
		float quente = smoothstep(0.55, 0.85, c.r) * smoothstep(0.15, 0.4, c.r - c.b);
		c.rgb *= 1.0 + quente * 0.4 * chama;
		float d = distance(p * vec2(1.0, 1.5), vec2(0.5, 0.45 * 1.5));
		float halo = exp(-pow(d / 0.2, 2.0)) * (0.2 + 0.12 * chama);
		float a = c.a + halo * (1.0 - c.a);
		c.rgb = (c.rgb * c.a + vec3(1.0, 0.66, 0.25) * halo * (1.0 - c.a)) / max(a, 0.001);
		c.a = a;
	}
	COLOR = c * tinta;
}
