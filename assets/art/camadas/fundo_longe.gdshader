shader_type canvas_item;
// Fundo distante atras da pintura: ceu/neblina da propria sala (uma linha de cores por altura) com duas camadas de
// nuvem que andam mais devagar que a camera (paralaxe) e a deriva sozinhas.
uniform sampler2D ceu : filter_linear, repeat_disable;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec2 tam;
uniform vec2 camera;          // centro da camera, em coordenadas da sala
uniform vec3 clara = vec3(0.92, 0.96, 1.0);
uniform float forca = 0.3;
void fragment() {
	vec3 base = texture(ceu, vec2(0.5, UV.y)).rgb;
	vec2 p = UV * tam;
	float a = texture(ruido, (p - camera * 0.28) / 2100.0 + vec2(TIME * 0.0045, 0.0)).r;
	float b = texture(ruido, (p - camera * 0.5) / 1200.0 + vec2(TIME * 0.011, 0.37)).r;
	float n = smoothstep(0.45, 0.8, a) * 0.55 + smoothstep(0.5, 0.85, b) * 0.4;
	float alto = 1.0 - smoothstep(0.35, 0.95, UV.y);   // mais nuvem no alto, some perto do horizonte
	COLOR = vec4(mix(base, clara * (base.r + base.g + base.b) / 2.6, n * forca * (0.35 + 0.65 * alto)), 1.0);
}
