extends Control
## Mapa do mundo (menu de pausa, pedido do Jean em 20/12/2026). A silhueta de cada sala sai do proprio
## layout (o vao entre chao, teto e paredes), com uma cor por area. So aparece o que a Lume ja visitou;
## a sala vizinha fica como sombra. Da para arrastar, aproximar, ligar a posicao da Lume e por marcas.

const CEL := 30.0                     # px do jogo por pixel da silhueta
const VERTICAL := 1.7                 # as salas sao compridas: um pouco mais altas no mapa, para ler
const ZOOMS := [1.0, 2.0, 3.5, 6.0]
const MAX_MARCAS := 20
const ARRASTO := 14.0                 # menos que isso e toque, nao arrasto
const COR_LUME := Color(0.6, 1.0, 0.85)
const COR_POUSO := Color(1.0, 0.8, 0.45)
const COR_PORTA := Color(0.75, 0.82, 1.0)
const COR_ECO := Color(0.78, 0.62, 1.0)
const COR_CURURU := Color(0.6, 0.85, 0.35)
const COR_MARCA := Color(1.0, 0.45, 0.4)
const Dados = preload("res://scripts/systems/dados.gd")

const SHADER := "shader_type canvas_item;
uniform vec4 cor : source_color;
void fragment() {
	vec4 m = texture(TEXTURE, UV);
	// contorno com a mesma grossura na tela em qualquer aproximacao
	vec2 d = fwidth(UV) * 1.8;
	float perto = min(min(texture(TEXTURE, UV + vec2(d.x, 0.0)).r, texture(TEXTURE, UV - vec2(d.x, 0.0)).r),
		min(texture(TEXTURE, UV + vec2(0.0, d.y)).r, texture(TEXTURE, UV - vec2(0.0, d.y)).r));
	float dentro = smoothstep(0.42, 0.52, m.r);
	float borda = 1.0 - smoothstep(0.35, 0.55, perto);
	float vista = smoothstep(0.35, 0.65, m.g / max(m.r, 0.01));
	vec3 c = mix(cor.rgb * 0.36, vec3(0.16, 0.42, 0.56), smoothstep(0.3, 0.7, m.b) * 0.7);
	c = mix(c, cor.rgb, borda);
	COLOR = vec4(c, dentro * mix(0.22, 1.0, vista));
}"

var _areas: Array = []                # {id, nome, cor, desvio, layout, ret, no}
var _mundo := Rect2()
var _zoom := 0
var _centro := Vector2.ZERO
var _por_cima: Control
var _apertou := Vector2.INF
var _arrastou := false
var _t := 0.0

func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_por_cima = Control.new()
	_por_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_cima.set_anchors_preset(Control.PRESET_FULL_RECT)
	_por_cima.draw.connect(_desenhar_por_cima)
	add_child(_por_cima)

static func _rect(s: Dictionary) -> Rect2:
	var r: Array = s["rect"]
	return Rect2(r[0], r[1], r[2], r[3])

func _visitada(s: Dictionary) -> bool:
	return GameState.data["rooms"].has(s["id"])

## Monta tudo de novo (ao abrir o mapa): salas novas podem ter sido vistas.
func abrir() -> void:
	for a in _areas:
		a["no"].queue_free()
	_areas.clear()
	_mundo = Rect2()
	var todas := Dados.carregar(GameState.areas_path)
	var fila := 0.0
	for id in todas:
		var info: Dictionary = todas[id]
		var lay := Dados.carregar(info["layout"])
		var salas: Array = lay.get("salas", [])
		if salas.is_empty():
			continue
		var ret := _rect(salas[0])
		for s in salas:
			ret = ret.merge(_rect(s))
		var m: Dictionary = info.get("mapa", {"x": 0.0, "y": fila, "cor": "7fae9a"})
		fila += ret.size.y + 800.0
		var a := {"id": id, "nome": info["nome"], "cor": Color(m["cor"]), "desvio": Vector2(m["x"], m["y"]), "layout": lay, "ret": ret, "embaixo": m.get("nome_embaixo", false)}
		if not salas.any(_visitada):
			continue
		var no := TextureRect.new()
		no.texture = ImageTexture.create_from_image(_silhueta(lay, ret))
		no.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		no.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = _shader()
		mat.set_shader_parameter("cor", a["cor"])
		no.material = mat
		add_child(no)
		a["no"] = no
		_areas.append(a)
		for s in salas:
			if _visitada(s):
				var r := _rect(s)
				r.position += a["desvio"]
				_mundo = r if _mundo.size == Vector2.ZERO else _mundo.merge(r)
	move_child(_por_cima, -1)
	_mundo = _mundo.grow(1500.0)
	_zoom = 1 if _mundo.size.x > 45000.0 else 0
	centrar()

static var _sh: Shader
static func _shader() -> Shader:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = SHADER
	return _sh

## R = vao da sala, G = ja visitada, B = agua. Terra, paredes e tetos ficam de fora.
func _silhueta(lay: Dictionary, ret: Rect2) -> Image:
	var img := Image.create(int(ret.size.x / CEL) + 2, int(ret.size.y / CEL) + 2, false, Image.FORMAT_RGB8)
	var px := func(r: Rect2) -> Rect2i:
		var a := ((r.position - ret.position) / CEL).round() + Vector2.ONE
		var b := ((r.end - ret.position) / CEL).round() + Vector2.ONE
		return Rect2i(Vector2i(a), Vector2i((b - a).max(Vector2.ONE)))
	var salas: Array = lay["salas"]
	var vistas := salas.filter(_visitada)
	for s in salas:
		var r := _rect(s)
		if _visitada(s):
			img.fill_rect(px.call(r), Color(1, 1, 0))
		elif vistas.any(func(o): return _rect(o).grow(40.0).intersects(r)):
			img.fill_rect(px.call(r), Color(1, 0, 0))
	for ag in lay.get("aguas", []):
		var ra := Rect2(ag["x"], ag["y"], ag["w"], ag["h"])
		for s in vistas:
			var dentro := ra.intersection(_rect(s))
			if dentro.has_area():
				img.fill_rect(px.call(dentro), Color(1, 1, 1))
	for s in salas:
		_teto_torto(img, _rect(s), ret)
	var blocos: Array = lay.get("blocos", [])
	for b in blocos:
		var rb := Rect2(b["x"], b["y"], b["w"], b["h"])
		match b["tipo"]:
			"parede", "terra":
				img.fill_rect(px.call(rb), Color.BLACK)
			"teto":
				img.fill_rect(px.call(rb.grow_individual(0, 0, 0, 20)), Color.BLACK)
			"chao":
				for s in salas:
					var rs := _rect(s)
					var p := Vector2(rb.get_center().x, rb.position.y + 1.0)
					if rs.has_point(p):
						img.fill_rect(px.call(Rect2(rb.position, Vector2(rb.size.x, _fundo(b, blocos, rs) - rb.position.y))), Color.BLACK)
			"raizes":
				img.fill_rect(px.call(rb), Color.BLACK)
			"plataforma":
				img.fill_rect(px.call(Rect2(rb.position, Vector2(rb.size.x, CEL))), Color.BLACK)
	# a moldura da imagem fica vazia, para o contorno fechar
	var t := img.get_size()
	for r in [Rect2i(0, 0, t.x, 1), Rect2i(0, t.y - 1, t.x, 1), Rect2i(0, 0, 1, t.y), Rect2i(t.x - 1, 0, 1, t.y)]:
		img.fill_rect(r, Color.BLACK)
	return img

## O alto das salas e de pedra, raiz ou copa, nunca reto: um contorno torto, sempre igual para a mesma sala.
func _teto_torto(img: Image, r: Rect2, ret: Rect2) -> void:
	var x0 := int((r.position.x - ret.position.x) / CEL) + 1
	var y0 := int((r.position.y - ret.position.y) / CEL) + 1
	var larg := int(r.size.x / CEL)
	var fundo := r.size.y / CEL * 0.2
	for i in larg:
		var mx := (r.position.x / CEL + i) * 0.11
		var h := 0.45 + 0.25 * sin(mx) + 0.18 * sin(mx * 2.7 + 1.3) + 0.12 * sin(mx * 6.1 + 0.4)
		var canto := maxf(0.0, 1.0 - minf(i, larg - 1 - i) / 9.0)
		img.fill_rect(Rect2i(x0 + i, y0, 1, int(fundo * clampf(h + canto * canto * 1.4, 0.0, 1.9))), Color.BLACK)

## Ate onde vai a terra embaixo de um chao: o fim da sala, ou so a propria espessura se houver outro andar abaixo.
func _fundo(b: Dictionary, blocos: Array, sala: Rect2) -> float:
	for o in blocos:
		if o != b and o["tipo"] in ["chao", "teto"] and o["y"] > b["y"] + 200.0 and o["y"] < sala.end.y \
				and o["x"] < b["x"] + b["w"] and o["x"] + o["w"] > b["x"]:
			return b["y"] + b["h"]
	return sala.end.y

# ---------- navegacao ----------

func _escala() -> Vector2:
	var cabe := minf(size.x / _mundo.size.x, size.y / (_mundo.size.y * VERTICAL))
	return Vector2(1.0, VERTICAL) * minf(cabe, 0.05) * ZOOMS[_zoom]

func _para_tela(p: Vector2) -> Vector2:
	return (p - _centro) * _escala() + size / 2.0

func _para_mundo(q: Vector2) -> Vector2:
	return (q - size / 2.0) / _escala() + _centro

func posicao_lume() -> Vector2:
	var lume := get_tree().get_first_node_in_group("player") as Node2D
	for a in _areas:
		if a["id"] == GameState.area():
			return (lume.global_position if lume != null else a["ret"].get_center()) + a["desvio"]
	return _mundo.get_center()

func centrar() -> void:
	_centro = posicao_lume()
	_arrumar()

func aproximar(passo: int) -> void:
	_zoom = clampi(_zoom + passo, 0, ZOOMS.size() - 1)
	_arrumar()

func _arrumar() -> void:
	if _areas.is_empty():
		return
	var meio := size / 2.0 / _escala()
	for e in 2:
		if meio[e] * 2.0 >= _mundo.size[e]:
			_centro[e] = _mundo.get_center()[e]
		else:
			_centro[e] = clampf(_centro[e], _mundo.position[e] + meio[e], _mundo.end[e] - meio[e])
	for a in _areas:
		var no: TextureRect = a["no"]
		no.position = _para_tela(a["ret"].position + a["desvio"] - Vector2(CEL, CEL))
		no.size = Vector2(no.texture.get_size()) * CEL * _escala()

## Toque ou clique num lugar vazio poe uma marca; em cima de uma marca, tira.
func marcar(q: Vector2) -> void:
	var marcas: Array = GameState.data["marcas"]
	for m in marcas:
		if _para_tela(Vector2(m[0], m[1])).distance_to(q) < 30.0:
			marcas.erase(m)
			GameState.save_game()
			return
	if marcas.size() < MAX_MARCAS:
		var p := _para_mundo(q)
		marcas.append([p.x, p.y])
		GameState.save_game()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_apertou = ev.position
				_arrastou = false
			elif _apertou != Vector2.INF:
				if not _arrastou:
					marcar(ev.position)
				_apertou = Vector2.INF
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			aproximar(1)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			aproximar(-1)
		accept_event()
	elif ev is InputEventMouseMotion and _apertou != Vector2.INF:
		if _arrastou or ev.position.distance_to(_apertou) > ARRASTO:
			_arrastou = true
			_centro -= ev.relative / _escala()
			_arrumar()
		accept_event()
	elif ev.is_action_pressed("attack"):      # o bico devolve o foco aos botoes
		find_next_valid_focus().grab_focus()
		accept_event()
	elif ev.is_action_pressed("jump"):
		marcar(size / 2.0)
		accept_event()
	elif ev.is_action_pressed("whistle"):
		aproximar(1)
		accept_event()
	elif ev.is_action_pressed("dodge"):
		aproximar(-1)
		accept_event()
	elif ev.is_action("move_left") or ev.is_action("move_right") or ev.is_action("move_up") or ev.is_action("move_down"):
		accept_event()                        # as setas arrastam o mapa (_process), nao trocam o foco

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if has_focus():
		var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if v != Vector2.ZERO:
			_centro += v * 900.0 * delta / _escala()
			_arrumar()
	_por_cima.queue_redraw()

# ---------- icones ----------

func _desenhar_por_cima() -> void:
	var c := _por_cima
	var fonte := get_theme_default_font()
	if Opcoes.mapa_icones:
		_ligacoes(c)
		for a in _areas:
			_icones(c, a)
	for a in _areas:
		var vistas: Array = a["layout"]["salas"].filter(_visitada)
		var r := _rect(vistas[0])
		for s in vistas:
			r = r.merge(_rect(s))
		if not Rect2(Vector2.ZERO, size).intersects(Rect2(_para_tela(r.position + a["desvio"]), r.size * _escala())):
			continue
		var larg := fonte.get_string_size(a["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var p := _para_tela(Vector2(r.get_center().x, r.position.y) + a["desvio"]) - Vector2(larg / 2.0, 12.0)
		if a["embaixo"]:
			p.y = _para_tela(r.end + a["desvio"]).y + 32.0
		p = Vector2(clampf(p.x, 12.0, size.x - larg - 12.0), clampf(p.y, 30.0, size.y - 12.0))
		c.draw_string_outline(fonte, p, a["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0, 0, 0, 0.85))
		c.draw_string(fonte, p, a["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, a["cor"].lightened(0.35))
	for m in GameState.data["marcas"]:
		var q := _para_tela(Vector2(m[0], m[1]))
		c.draw_line(q, q - Vector2(0, 22), COR_MARCA, 3.0)
		c.draw_colored_polygon(PackedVector2Array([q - Vector2(0, 24), q + Vector2(17, -17), q - Vector2(0, 10)]), COR_MARCA)
	if Opcoes.mapa_posicao:
		var q := _para_tela(posicao_lume())
		c.draw_arc(q, 15.0 + 4.0 * sin(_t * 4.0), 0.0, TAU, 28, Color(COR_LUME, 0.8), 3.0)
		# um passarinho: corpo, bico e asa
		c.draw_circle(q, 8.0, COR_LUME)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(6, -4), q + Vector2(15, 0), q + Vector2(6, 4)]), COR_POUSO)
		c.draw_circle(q - Vector2(2, 1), 3.5, Color.WHITE)
	if has_focus() and _zoom > 0:
		var q := size / 2.0
		c.draw_line(q - Vector2(12, 0), q + Vector2(12, 0), Color(1, 1, 1, 0.5), 2.0)
		c.draw_line(q - Vector2(0, 12), q + Vector2(0, 12), Color(1, 1, 1, 0.5), 2.0)

func _vista_em(a: Dictionary, p: Vector2) -> bool:
	return a["layout"]["salas"].any(func(s): return _visitada(s) and _rect(s).grow(4.0).has_point(p - Vector2(0, 20)))

## Passagens entre duas areas conhecidas: pontilhado, como uma corrente de ar.
func _ligacoes(c: Control) -> void:
	for a in _areas:
		for p in a["layout"].get("portas", []):
			var de := Vector2(p["x"], p["y"])
			if p.get("area", "") == "" or not _vista_em(a, de):
				continue
			for b in _areas:
				if b["id"] != p["area"] or not p.has("alvo"):
					continue
				var ate := Vector2(p["alvo"][0], p["alvo"][1])
				if _vista_em(b, ate):
					var q0 := _para_tela(de + a["desvio"])
					var q1 := _para_tela(ate + b["desvio"])
					var n := int(q0.distance_to(q1) / 16.0)
					for i in range(1, mini(n, 600)):
						c.draw_circle(q0.lerp(q1, float(i) / n), 1.7, Color(1, 1, 1, 0.26))

func _icones(c: Control, a: Dictionary) -> void:
	var lay: Dictionary = a["layout"]
	var d: Vector2 = a["desvio"]
	for p in lay.get("portas", []):
		var m := Vector2(p["x"], p["y"])
		if p.get("area", "") != "" and _vista_em(a, m):
			icone(c, "passagem", _para_tela(m + d - Vector2(0, 100)))
	for p in lay.get("cururus", []):
		var m := Vector2(p["x"], p["y"])
		if _vista_em(a, m):
			icone(c, "cururu", _para_tela(m + d - Vector2(0, 100)))
	for p in lay.get("ecos", []):
		if GameState.data["echoes"].has(p["id"]):
			icone(c, "eco", _para_tela(Vector2(p["x"], p["y"]) + d))
	for p in lay.get("pousos", []):
		var m := Vector2(p["x"], p["y"])
		if _vista_em(a, m):
			icone(c, "pouso", _para_tela(m + d - Vector2(0, 100)))

static func icone(c: Control, tipo: String, q: Vector2) -> void:
	match tipo:
		"pouso":       # lamparina
			c.draw_circle(q, 10.0, Color(0.1, 0.08, 0.05))
			c.draw_circle(q, 7.0, COR_POUSO)
			c.draw_line(q + Vector2(-5, -11), q + Vector2(5, -11), COR_POUSO, 3.0)
		"passagem":    # arco
			c.draw_rect(Rect2(q - Vector2(7, 2), Vector2(14, 11)), COR_PORTA)
			c.draw_circle(q - Vector2(0, 2), 7.0, COR_PORTA)
			c.draw_rect(Rect2(q - Vector2(3, 1), Vector2(6, 10)), Color(0.08, 0.09, 0.14))
		"eco":
			c.draw_colored_polygon(PackedVector2Array([q - Vector2(0, 10), q + Vector2(8, 0), q + Vector2(0, 10), q - Vector2(8, 0)]), COR_ECO)
		"cururu":
			c.draw_circle(q, 7.0, COR_CURURU)
			c.draw_circle(q + Vector2(-5, -6), 3.5, COR_CURURU)
			c.draw_circle(q + Vector2(5, -6), 3.5, COR_CURURU)
		"lume":
			c.draw_circle(q, 8.0, COR_LUME)
		"marca":
			c.draw_line(q + Vector2(-5, 12), q + Vector2(-5, -11), COR_MARCA, 3.0)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-5, -12), q + Vector2(11, -6), q + Vector2(-5, 1)]), COR_MARCA)

## Faixa com o que cada sinal quer dizer (o HUD a poe embaixo do mapa).
static func legenda(c: Control) -> void:
	var fonte := c.get_theme_default_font()
	var x := 14.0
	for par in [["lume", "Lume"], ["pouso", "Pouso"], ["passagem", "Passagem"], ["eco", "Eco achado"], ["cururu", "Cururu"], ["marca", "Sua marca (toque no mapa)"]]:
		icone(c, par[0], Vector2(x, 18.0))
		c.draw_string(fonte, Vector2(x + 22.0, 27.0), par[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.85, 0.9, 0.87))
		x += 62.0 + fonte.get_string_size(par[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
