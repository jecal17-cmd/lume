shader_type canvas_item;
// A pintura da sala fica na FRENTE como mascara: onde a mascara e 0 (ceu, neblina) a pintura some e aparece o fundo
// distante, que anda em outra velocidade. Mascara em 1/8 da escala (tools/camadas_fundo.py).
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec2 sala_pos;
uniform vec2 sala_tam;
varying vec2 mundo;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec2 uv = clamp((mundo - sala_pos) / sala_tam, vec2(0.0), vec2(1.0));
	COLOR.a *= texture(mascara, uv).r;
}
