shader_type canvas_item;
// Lume parada: respira (so acima das pernas) e a chama da lamparina tremula.
// Medidas em pixels do desenho lume_idle (192x160).

const vec2 TAM = vec2(192.0, 160.0);
const float PERNAS = 95.0;              // daqui para baixo nada se mexe
const vec2 LAMPADA = vec2(137.0, 80.5);

uniform float folego = 0.028;           // quanto o corpo cresce ao inspirar
uniform float ritmo = 2.2;              // radianos por segundo (uns 3 s por respiracao)

varying vec4 tinta;

void vertex() {
	tinta = COLOR;                       // mantem o modulate (a Lume pisca ao levar dano)
}

void fragment() {
	vec2 p = UV * TAM;
	float ar = 0.5 - 0.5 * cos(TIME * ritmo);
	if (p.y < PERNAS) {
		p.y = PERNAS + (p.y - PERNAS) / (1.0 + folego * ar);
		float peito = exp(-pow((p.y - 70.0) / 18.0, 2.0));
		p.x = 96.0 + (p.x - 96.0) / (1.0 + 0.022 * ar * peito);
	}
	// tremor irregular: tres ondas que nao se repetem juntas
	float chama = 0.5 * sin(TIME * 7.3) + 0.3 * sin(TIME * 13.1 + 1.7) + 0.2 * sin(TIME * 23.0 + 4.0);
	float d = distance(p, LAMPADA);
	vec2 q = p;
	q.x += (1.0 - smoothstep(2.0, 7.0, d)) * 0.7 * sin(TIME * 11.0 + p.y * 0.6);
	vec4 c = texture(TEXTURE, q / TAM);
	float luz = (1.0 - smoothstep(7.0, 14.0, d)) * smoothstep(0.35, 0.65, c.g);
	c.rgb *= 1.0 + luz * 0.32 * chama;
	// halo em volta da lamparina
	float halo = exp(-pow(d / 11.0, 2.0)) * (0.22 + 0.14 * chama);
	float a = c.a + halo * (1.0 - c.a);
	c.rgb = (c.rgb * c.a + vec3(0.62, 1.0, 0.85) * halo * (1.0 - c.a)) / max(a, 0.001);
	c.rgb += vec3(0.62, 1.0, 0.85) * halo * 0.5 * c.a;
	COLOR = vec4(c.rgb, a) * tinta;
}
