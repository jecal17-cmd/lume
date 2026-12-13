shader_type canvas_item;
// A floresta perdeu as chamas: o laranja em brasa do fundo vira cinza-azulado,
// e so reacende um pouco perto da lamparina da Lume.

uniform vec2 lampada = vec2(0.5);   // posicao na tela (0..1)
uniform float raio = 0.25;          // em fracao da altura da tela
uniform float aspecto = 1.7778;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float laranja = smoothstep(0.08, 0.28, c.r - c.b) * smoothstep(0.22, 0.5, c.r);
	float perto = 1.0 - smoothstep(raio * 0.35, raio, length((SCREEN_UV - lampada) * vec2(aspecto, 1.0)));
	float cinza = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 apagada = vec3(cinza) * vec3(0.72, 0.86, 1.08) * 0.75;
	c.rgb = mix(c.rgb, apagada, laranja * (1.0 - 0.7 * perto));
	COLOR = c;
}
