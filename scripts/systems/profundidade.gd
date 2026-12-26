extends Node2D
## Profundidade e vida do fundo: camadas que andam em velocidades diferentes da camera (paralaxe) e o ar
## se mexendo (nevoa, esporos, vagalumes, folhas, raios de luz). So desenha por cima da pintura, nunca mexe nela:
## o chao pintado continua batendo com a colisao. Config por area em data/areas.json ("profundidade": nome do preset).
## fator < 1: longe (anda menos que a camera); fator > 1: perto (anda mais, passa na frente da Lume).

const Z_ATRAS := -3     # acima da pintura (-10), abaixo do que se pisa e da Lume
const Z_FRENTE := 6     # acima da Lume e das folhas pintadas (5)
const Z_LUZ := 7
const MARGEM := 160.0

## Presets: cada camada = {tipo, n, fator, tam:[min,max], cor, alfa, vento:[x,y], ...}
const PRESETS := {
	"raizes": {
		"atras": [
			{"tipo": "bolha", "n": 5, "fator": 0.6, "tam": [600, 950], "achatar": 0.45, "cor": "9fb8a8", "alfa": 0.08, "vento": [10, 0]},
			{"tipo": "bolha", "n": 20, "fator": 0.8, "tam": [5, 12], "cor": "dfeacb", "alfa": 0.45, "vento": [4, -6], "pisca": 0.8},
		],
		"frente": [
			{"tipo": "bolha", "n": 10, "fator": 1.3, "tam": [4, 9], "cor": "c9d8b8", "alfa": 0.4, "vento": [-6, 10], "pisca": 0.6},
		],
	},
	"grota": {
		"atras": [
			{"tipo": "bolha", "n": 6, "fator": 0.55, "tam": [600, 1000], "achatar": 0.5, "cor": "b8c0d0", "alfa": 0.09, "vento": [8, 0]},
			{"tipo": "bolha", "n": 18, "fator": 0.8, "tam": [4, 10], "cor": "e8ecf4", "alfa": 0.4, "vento": [2, -5], "pisca": 0.7},
		],
		"luz": [
			{"tipo": "raio", "n": 2, "fator": 0.35, "tam": [120, 220], "cor": "dfe8ff", "alfa": 0.06, "pulso": 0.2},
		],
	},
	"mata": {
		"atras": [
			{"tipo": "bolha", "n": 6, "fator": 0.55, "tam": [600, 1000], "achatar": 0.45, "cor": "b4c79a", "alfa": 0.09, "vento": [12, 0]},
			{"tipo": "bolha", "n": 14, "fator": 0.9, "tam": [24, 36], "cor": "f2e48a", "alfa": 0.75, "vento": [3, -2], "pisca": 1.4, "vaga": 36.0},
		],
		"luz": [
			{"tipo": "raio", "n": 3, "fator": 0.35, "tam": [140, 260], "cor": "f4eeb0", "alfa": 0.07, "pulso": 0.25},
		],
		"frente": [
			{"tipo": "folha", "n": 6, "fator": 1.2, "tam": [26, 40], "cor": "6b8a3c", "alfa": 0.9, "vento": [-24, 44]},
		],
	},
	"mangue": {
		"atras": [
			{"tipo": "bolha", "n": 7, "fator": 0.55, "tam": [650, 1100], "achatar": 0.42, "cor": "b4c8d4", "alfa": 0.11, "vento": [14, 0]},
			{"tipo": "bolha", "n": 22, "fator": 0.8, "tam": [6, 14], "cor": "e9f2c4", "alfa": 0.55, "vento": [7, -9], "pisca": 0.9},
			{"tipo": "bolha", "n": 12, "fator": 0.92, "tam": [26, 38], "cor": "ffe27a", "alfa": 0.8, "vento": [3, -2], "pisca": 1.6, "vaga": 40.0},
		],
		"luz": [
			{"tipo": "raio", "n": 3, "fator": 0.35, "tam": [140, 260], "cor": "fff1b8", "alfa": 0.075, "pulso": 0.25},
		],
		"frente": [
			{"tipo": "folha", "n": 7, "fator": 1.2, "tam": [26, 40], "cor": "5f7a3a", "alfa": 0.9, "vento": [-26, 48]},
		],
	},
}

class Camada extends Node2D:
	var cfg: Dictionary
	var tex: Texture2D
	var base: PackedVector2Array = PackedVector2Array()
	var fase: PackedFloat32Array = PackedFloat32Array()
	var tamanho: PackedFloat32Array = PackedFloat32Array()
	var cor: Color
	var t := 0.0
	var alvo: Camera2D
	var vista := Vector2(1920, 1080)

	func iniciar(c: Dictionary, textura: Texture2D, semente: int) -> void:
		cfg = c
		tex = textura
		cor = Color(c.get("cor", "ffffff"))
		var rng := RandomNumberGenerator.new()
		rng.seed = semente
		var n: int = c.get("n", 8)
		var tam: Array = c.get("tam", [20, 30])
		for i in n:
			base.append(Vector2(rng.randf(), rng.randf()))
			fase.append(rng.randf() * TAU)
			tamanho.append(rng.randf_range(float(tam[0]), float(tam[1])))

	func _process(delta: float) -> void:
		t += delta
		var cam := alvo if alvo != null else get_viewport().get_camera_2d()
		if cam == null:
			return
		alvo = cam
		vista = get_viewport_rect().size / cam.zoom
		queue_redraw()

	func _draw() -> void:
		if alvo == null:
			return
		var centro := alvo.get_screen_center_position()
		var origem := centro - vista * 0.5 - Vector2(MARGEM, MARGEM)
		var grade := vista + Vector2(MARGEM, MARGEM) * 2.0
		var fator: float = cfg.get("fator", 1.0)
		var vento: Array = cfg.get("vento", [0, 0])
		var v := Vector2(float(vento[0]), float(vento[1]))
		var tipo: String = cfg.get("tipo", "bolha")
		var alfa: float = cfg.get("alfa", 0.5)
		var pisca: float = cfg.get("pisca", 0.0)
		var vaga: float = cfg.get("vaga", 0.0)
		var achatar: float = cfg.get("achatar", 1.0)
		var pulso: float = cfg.get("pulso", 0.0)
		for i in base.size():
			var p := base[i] * grade + v * t - centro * fator
			p = Vector2(fposmod(p.x, grade.x), fposmod(p.y, grade.y))
			if vaga > 0.0:
				p += Vector2(sin(t * 0.7 + fase[i]), cos(t * 0.53 + fase[i] * 1.7)) * vaga
			var a := alfa
			if pisca > 0.0:
				a *= 0.45 + 0.55 * (0.5 + 0.5 * sin(t * pisca + fase[i]))
			if pulso > 0.0:
				a *= 0.6 + 0.4 * sin(t * pulso + fase[i])
			var c := Color(cor.r, cor.g, cor.b, a)
			var tam := tamanho[i]
			var pos := origem + p
			if tipo == "raio":
				_raio(pos, tam, c, fase[i])
			elif tipo == "folha":
				var giro := fase[i] + t * 0.9 + sin(t * 1.3 + fase[i]) * 0.8
				draw_set_transform(pos, giro, Vector2(1.0, 0.55 + 0.45 * absf(sin(t * 1.1 + fase[i]))))
				draw_texture_rect(tex, Rect2(-tam * 0.5, -tam * 0.5, tam, tam), false, c)
			else:
				draw_set_transform(pos, 0.0, Vector2(1.0, achatar))
				draw_texture_rect(tex, Rect2(-tam * 0.5, -tam * 0.5, tam, tam), false, c)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## Faixa de luz inclinada: do alto da tela para baixo, sumindo no fim.
	func _raio(topo: Vector2, largura: float, c: Color, f: float) -> void:
		var comp := vista.y * 1.25
		var desl := Vector2(-comp * 0.32, comp)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var meio := Vector2(largura * 0.5, 0.0)
		var fim := Color(c.r, c.g, c.b, 0.0)
		# duas metades: as bordas somem, o miolo e mais claro (sem aresta dura)
		draw_polygon(PackedVector2Array([topo, topo + meio, topo + meio + desl, topo + desl]), PackedColorArray([fim, c, fim, fim]))
		draw_polygon(PackedVector2Array([topo + meio, topo + meio * 2.0, topo + meio * 2.0 + desl, topo + meio + desl]), PackedColorArray([c, fim, fim, fim]))

var _atras: Array = []

static func _bolha() -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	return gt

static func _folha() -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0     # -1..1 ao longo da folha
			var w := pow(1.0 - absf(u), 0.7) * 0.42   # largura some nas pontas
			var d := absf((y + 0.5) / n * 2.0 - 1.0)
			if d < w and absf(u) < 0.95:
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 - d / w * 0.35))
	return ImageTexture.create_from_image(img)

func entrar_area() -> void:
	for f in get_children():
		f.queue_free()
	var nome: String = GameState.info_area().get("profundidade", "")
	if not PRESETS.has(nome):
		return
	var tb := _bolha()
	var tf := _folha()
	var z := {"atras": Z_ATRAS, "luz": Z_LUZ, "frente": Z_FRENTE}
	var sem := 7
	for grupo in ["atras", "luz", "frente"]:
		var pai := Node2D.new()
		pai.name = grupo
		pai.z_index = z[grupo]
		if grupo == "luz":
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			pai.material = m
		add_child(pai)
		for c in PRESETS[nome].get(grupo, []):
			var cam := Camada.new()
			cam.iniciar(c, tf if c["tipo"] == "folha" else tb, sem)
			sem += 11
			pai.add_child(cam)
