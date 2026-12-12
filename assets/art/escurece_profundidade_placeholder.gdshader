shader_type canvas_item;
// Terra que escurece com a profundidade (y do mundo), igual em todo o bloco.
uniform float de = 0.0;       // y onde comeca a escurecer
uniform float ate = 1000.0;   // y onde chega ao minimo
uniform float minimo = 0.2;   // brilho no fundo

varying float mundo_y;

void vertex() {
	mundo_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	float t = smoothstep(de, ate, mundo_y);
	COLOR.rgb *= mix(1.0, minimo, t);
}
