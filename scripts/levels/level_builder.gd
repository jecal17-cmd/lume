extends Node2D
## Constroi uma area a partir do seu layout (data/areas.json diz qual; game.gd escolhe).
## Sala sem cena pintada: blocos desenhados (texturas) + objetos.
## Sala com cena pintada (docs/06-cenas-pintadas.md): a pintura da sala ja traz chao,
## paredes e plataformas; os blocos e "solidos" viram so fisica invisivel por cima dela.

const Vivo = preload("res://scripts/objects/vivo.gd")
const Geo = preload("res://scripts/systems/geometria.gd")
const TEXTURAS := {
	"chao": preload("res://assets/art/tile_chao.png"),
	"plataforma": preload("res://assets/art/platform_sleep_placeholder.png"),
	"parede": preload("res://assets/art/tile_parede.png"),
	"terra": preload("res://assets/art/tile_terra_placeholder.png"),
	"raizes": preload("res://assets/art/tile_raizes_placeholder.png"),
	"teto": preload("res://assets/art/tile_parede.png"),
}

const LUTAS := {
	"saci": preload("res://scripts/objects/saci_luta.gd"),
	"iara": preload("res://scripts/objects/iara_luta.gd"),
	"mapinguari": preload("res://scripts/objects/mapinguari_luta.gd"),
	"boitata": preload("res://scripts/objects/boitata_luta.gd"),
}

const SHADER_ESCURECE := preload("res://assets/art/escurece_profundidade_placeholder.gdshader")
const SHADER_EMENDA := preload("res://assets/art/fundo_emenda.gdshader")
const EMENDA := 0.3   # parte da pintura em que uma copia do fundo se mistura com a seguinte

const TRANSICAO_CAMERA := 0.35   # s para a camera passar para a sala vizinha
const FOLGA_TOQUE := 150.0       # chao a mais que a camera mostra, para os polegares
const TELA := Vector2(1920, 1080)  # uma tela de sala
const PASTA_CENAS := "res://assets/art/cenas/"
const Z_FUNDO := -10
const Z_LONGE := -12  # fundo distante, atras da pintura em mascara
const SHADER_FRENTE := preload("res://assets/art/camadas/frente_mascara.gdshader")
const SHADER_LONGE := preload("res://assets/art/camadas/fundo_longe.gdshader")
const Z_FRENTE := 5   # folhas e raizes pintadas na frente da Lume

## Trocar antes de entrar na arvore para montar outra area (fase 2) ou um layout de teste.
var caminho_layout := "res://data/raizes_layout.json"
## Mostra o contorno da fisica invisivel (rodar com: -- --fisico), para conferir com a pintura.
var mostrar_fisico := OS.get_cmdline_user_args().has("--fisico")

var layout: Dictionary = {}
var formas: Dictionary = {}      # tamanho/posicao dos corpos editados (geometria.gd)
var _player: Node2D
var _sala_atual := ""
var camera: Camera2D
var _rect_atual := Rect2()
var _camera_tween: Tween
var _trava_esq := -INF
var _folga := 0.0
var _fundos: Array = []          # [sprite, rect da sala, escala extra]
var _mat_brasas: ShaderMaterial  # o mesmo efeito das brasas apagadas do fundo (game.gd)
## sala_id -> {"pasta", "dados" (cena.json), "rect" (mundo), "escala", "no", "pecas": [[Sprite2D, caminho]]}
var _cenas := {}

func _ready() -> void:
	add_to_group("nivel")
	process_physics_priority = 100     # a camera segue a Lume depois de ela andar no passo
	var f := FileAccess.open(caminho_layout, FileAccess.READ)
	layout = JSON.parse_string(f.get_as_text())
	f.close()
	Geo.aplicar_layout(layout, Geo.ler(Geo.arquivo(caminho_layout)))   # edicoes do editor de geometria
	formas = Geo.formas_todas()
	_mat_brasas = get_parent().get("_mat_fundo") if get_parent() != null else null
	_ler_cenas()
	_construir_cenas()
	_construir_fundos()
	_construir_neblinas()
	_construir_enfeites()
	_construir_blocos()
	_construir_solidos()
	_construir_objetos()
	for n in get_children():   # apagados no editor de geometria: ficam na arvore (o editor desfaz), sem colisao
		if n.has_meta("geo") and n.get_meta("geo")[1].get("_apagado", false):
			Geo.apagar(n, true)

var _chegando := {}              # Sprite2D -> caminho da peca que vem da outra thread

func chamar_ponto_spawn() -> Vector2:
	var s: Array = layout.get("spawn", [200, 900])
	return Vector2(s[0], s[1])

func definir_alvo(p: Node2D) -> void:
	_player = p
	_montar_camera()

func _process(delta: float) -> void:
	if _player == null:
		return
	_olhar(delta)
	_receber_pecas()
	_mover_fundos_longe()
	for sala in layout.get("salas", []):
		var r: Array = sala["rect"]
		var rect := Rect2(r[0], r[1], r[2], r[3])
		if rect.has_point(_player.global_position):
			# a cada quadro: depois de um teleporte (Player.colocar_em) a queda volta a contar
			if "kill_y" in _player:
				_player.kill_y = rect.end.y + 320.0
			if _sala_atual != sala["id"]:
				_sala_atual = sala["id"]
				_limitar_camera(rect)
				carregar_cenas_perto(rect)
				GameState.add_room(sala["id"])
				get_tree().call_group("hud", "mostrar_sala", sala.get("nome", sala["id"]))
				if sala.has("mensagem"):
					get_tree().call_group("hud", "mostrar_mensagem", sala["mensagem"])
			break

## Salas com arte propria cobrem o parallax com ela.
func _construir_fundos() -> void:
	for sala in layout.get("salas", []):
		if not sala.has("fundo") or _cenas.has(sala["id"]):
			continue
		var r: Array = sala.get("fundo_rect", sala["rect"])
		var s := Sprite2D.new()
		s.texture = load("res://assets/art/fundos/%s_fundo_placeholder.jpg" % sala["fundo"])
		s.centered = false
		s.position = Vector2(r[0], r[1])
		s.z_index = -10
		add_child(s)
		if sala.get("fundo_exato", false):   # pintado sob medida: cobre o retangulo sem recorte
			s.scale = Vector2(r[2], r[3]) / s.texture.get_size()
		else:
			_fundos.append([s, Rect2(r[0], r[1], r[2], r[3]), sala.get("fundo_escala", 1.0)])
	_ajustar_fundos()

## O fundo cobre a sala (mais a folga) sem esticar: corta o que sobra nos lados.
## "fundo_escala" (salas maiores que uma tela) amplia a pintura a partir do topo, para o
## chao pintado descer ate o chao de verdade.
func _ajustar_fundos() -> void:
	for par in _fundos:
		var s: Sprite2D = par[0]
		var rect: Rect2 = par[1]
		var tam := s.texture.get_size()
		var altura := rect.size.y + _folga
		if rect.size.x > TELA.x * 1.2 or rect.size.y > TELA.y * 1.2:
			# sala maior que uma tela: a pintura se repete no tamanho de uma tela, em vez de
			# esticar (esticada 2-3 vezes, borrava). Cada copia entra por cima da anterior
			# com a borda esmaecida: sem emenda dura e sem o espelho (arvores simetricas).
			var esc := maxf(TELA.x / tam.x, TELA.y / tam.y) * float(par[2])
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR   # so na vertical: cobre a folga
			s.region_enabled = true
			s.scale = Vector2.ONE * esc
			for velha in s.get_children():
				velha.queue_free()
			var largura := rect.size.x / esc   # em pixels da pintura
			var passo := tam.x * (1.0 - EMENDA)
			s.region_rect = Rect2(0, 0, minf(tam.x, largura), altura / esc)
			var x := passo
			while x < largura:
				var copia := Sprite2D.new()
				copia.texture = s.texture
				copia.centered = false
				copia.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
				copia.region_enabled = true
				copia.region_rect = Rect2(0, 0, minf(tam.x, largura - x), altura / esc)
				copia.position = Vector2(x, 0)
				var m := ShaderMaterial.new()
				m.shader = SHADER_EMENDA
				m.set_shader_parameter("emenda", EMENDA)
				copia.material = m
				s.add_child(copia)
				x += passo
			continue
		var escala := maxf(rect.size.x / tam.x, altura / tam.y)
		var recorte := Vector2(rect.size.x, altura) / escala
		s.region_enabled = true
		s.region_rect = Rect2((tam - recorte) / 2.0, recorte)
		s.scale = Vector2.ONE * escala

## Neblina nos vaos: o fundo pintado tem pedra onde o mapa tem buraco; a neblina,
## transparente em cima e fechada embaixo, esconde essa pedra e mostra que ali se cai.
func _construir_neblinas() -> void:
	for n in layout.get("neblinas", []):
		if tem_cena_em(Vector2(n["x"], n["y"])):
			continue   # a pintura ja mostra o vao
		var w: float = n["w"]
		var h: float = n["h"]
		var meio := h * 0.35   # ate aqui a neblina vai fechando
		var cor := Color(n.get("cor", "3c5359"))
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, meio),
			Vector2(w, h), Vector2(0, h), Vector2(0, meio)])
		var transp := Color(cor, 0.0)
		var cheia := Color(cor, 0.97)
		p.vertex_colors = PackedColorArray([transp, transp, cheia, cheia, cheia, cheia])
		p.position = Vector2(n["x"], n["y"])
		p.z_index = -5   # na frente do fundo pintado, atras do chao e da Lume
		add_child(p)

## Com botoes na tela, a camera desce e mostra mais terra: a Lume fica acima dos polegares.
func definir_folga(toque: bool) -> void:
	_folga = FOLGA_TOQUE if toque else 0.0
	_ajustar_fundos()
	if camera != null and _rect_atual.has_area():
		camera.limit_bottom = int(_rect_atual.end.y + _folga)

## Enfeites sem colisao (sinais no chao), ancorados pela base.
func _construir_enfeites() -> void:
	for e in layout.get("enfeites", []):
		if tem_cena_em(Vector2(e["x"], e["y"])):
			continue   # na sala pintada, o enfeite vem pintado ou como objeto da cena
		var s := Sprite2D.new()
		var caminho := "res://assets/art/%s_placeholder.png" % e["arte"]
		if not ResourceLoader.exists(caminho):
			caminho = "res://assets/art/%s.png" % e["arte"]
		s.texture = load(caminho)
		# "pendurado": ancorado pelo topo (raizes que descem de uma borda)
		var meio := s.texture.get_height() / 2.0
		s.offset = Vector2(0, meio if e.get("pendurado", false) else -meio)
		s.position = Vector2(e["x"], e["y"])
		s.scale = Vector2.ONE * e.get("escala", 1.0)
		s.modulate.a = e.get("alfa", 1.0)
		s.z_index = -1
		add_child(s)
		if str(e["arte"]).begins_with("nota_"):   # notas soltas do canto flutuam
			Vivo.flutuar(s, 14.0, 0.2)

func _construir_blocos() -> void:
	for b in layout.get("blocos", []):
		var sb := StaticBody2D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		sb.position = Vector2(b["x"], b["y"])
		sb.set_meta("geo", ["bloco", b])
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(b["w"], b["h"])
		cs.shape = rect
		cs.position = Vector2(b["w"] / 2.0, b["h"] / 2.0)
		sb.add_child(cs)
		if b.get("tipo", "") == "plataforma":
			cs.one_way_collision = b.get("vazado", false)   # vazado: sobe por baixo, pisa por cima
		# paredes altas que fecham a sala vizinha (ex.: parede da sala 1 sobre a sala 2) tambem sao so fisica
		if tem_cena_em(Vector2(b["x"] + b["w"] / 2.0, b["y"] + minf(b["h"] / 2.0, 10.0))) \
				or tem_cena_em(Vector2(b["x"] + b["w"] / 2.0, b["y"] + b["h"] - 10.0)):
			sb.add_to_group("fisica_da_cena")   # o desenho esta na pintura: so a colisao
			if mostrar_fisico:
				sb.add_child(_contorno_fisico(PackedVector2Array([Vector2.ZERO, Vector2(b["w"], 0),
					Vector2(b["w"], b["h"]), Vector2(0, b["h"])]), b.get("vazado", false)))
			add_child(sb)
			continue
		if b.get("tipo", "") == "plataforma":
			if b.get("arte", "") == "pedra":   # ressalto da parede de pedra, em vez do galho
				sb.add_child(_arte_ressalto(b["w"], b["h"]))
			else:
				sb.add_child(_arte_plataforma(b["w"]))
			add_child(sb)
			continue
		var poly := Polygon2D.new()
		var pts := PackedVector2Array([Vector2(0,0), Vector2(b["w"],0), Vector2(b["w"],b["h"]), Vector2(0,b["h"])])
		poly.polygon = pts
		poly.uv = pts
		poly.texture = TEXTURAS.get(b.get("tipo", "chao"), TEXTURAS["chao"])
		poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
		poly.color = Color(b.get("cor", "ffffff"))
		if b.has("irregular"):   # borda viva so no desenho; a colisao segue reta
			poly.polygon = _contorno_irregular(b["w"], b["h"], b["irregular"], int(b["x"]) * 31 + int(b["y"]))
		# textura presa ao mundo: blocos vizinhos continuam a mesma pintura.
		# O chao so prende na horizontal: a grama do desenho fica sempre no topo, onde se pisa.
		# "sem_grama" (salas subterraneas): o chao comeca abaixo da faixa de grama da textura.
		var chao: bool = b.get("tipo", "chao") == "chao"
		var desloca := Vector2(b["x"], (SEM_GRAMA if b.get("sem_grama", false) else 0.0) if chao else float(b["y"]))
		var uv := PackedVector2Array()
		for p in poly.polygon:
			uv.append(p + desloca)
		poly.uv = uv
		if chao and not b.get("sem_grama", false) and not b.has("escurece") and _mat_brasas != null:
			poly.material = _mat_brasas   # as flores em brasa do chao tambem ficam apagadas
		if b.get("tipo", "") in ["terra", "raizes"]:
			poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # pinturas sem emenda, nao espelham
		if b.has("escurece"):    # mais fundo, mais escuro: funde com o breu do poco
			poly.material = _material_escurece(b)
		sb.add_child(poly)
		if b.get("galho_topo", false):   # laje que tambem e chao: o galho mostra onde pisar
			sb.add_child(_arte_plataforma(b["w"]))
		if b.get("tipo", "") == "chao" and not _tem_bloco_embaixo(b):
			sb.add_child(_terra(b["w"], b["h"]))
		add_child(sb)

## Escurece pela altura no mundo, pixel a pixel: com cor por vertice, a borda irregular
## (cheia de vertices) escurecia sozinha e virava uma faixa preta ao lado do poco.
## "escurece_de"/"escurece_ate" (y do mundo) dizem onde comeca e onde chega ao breu.
func _material_escurece(b: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_ESCURECE
	m.set_shader_parameter("de", float(b.get("escurece_de", b["y"])))
	m.set_shader_parameter("ate", float(b.get("escurece_ate", b["y"] + b["h"])))
	m.set_shader_parameter("minimo", float(b["escurece"]))
	return m

## Bloco logo abaixo (terra da parede do poco): a terra escura do chao ficaria por cima dele.
func _tem_bloco_embaixo(b: Dictionary) -> bool:
	for o in layout.get("blocos", []):
		if is_equal_approx(o["y"], b["y"] + b["h"]) and o["x"] <= b["x"] and o["x"] + o["w"] >= b["x"] + b["w"]:
			return true
	return false

const SEM_GRAMA := 44.0       # px da faixa de grama no topo de tile_chao.png

const PASSO_BORDA := 36.0
const RECUO_BORDA := 22.0      # para dentro do bloco
const SALIENCIA_BORDA := 8.0   # para fora: pouco, para a Lume nao parecer flutuar

## Contorno com os lados pedidos ("topo", "dir", "base", "esq") recortados como terra e raiz.
static func _contorno_irregular(w: float, h: float, lados: Array, semente: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var cantos := [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
	var nomes := ["topo", "dir", "base", "esq"]
	var normais := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	var pts := PackedVector2Array()
	for i in 4:
		var a: Vector2 = cantos[i]
		var b: Vector2 = cantos[(i + 1) % 4]
		pts.append(a)
		if nomes[i] in lados:
			var n := maxi(1, int(a.distance_to(b) / PASSO_BORDA))
			for k in range(1, n):
				var p := a.lerp(b, float(k) / n)
				pts.append(p + normais[i] * rng.randf_range(-RECUO_BORDA, SALIENCIA_BORDA))
	return pts

## So a parte desenhada do galho, repetida na largura, com o topo na superficie de pisar:
## a textura tem margem transparente, que deixava a colisao "no ar" sobre o desenho.
static func _arte_plataforma(largura: float) -> TextureRect:
	var recorte := AtlasTexture.new()
	recorte.atlas = TEXTURAS["plataforma"]
	recorte.region = Rect2(7, 5, 82, 16)
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(recorte.atlas.get_image().get_region(Rect2i(recorte.region)))
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.size = Vector2(largura / 1.5, 16)
	t.scale = Vector2.ONE * 1.5
	t.position = Vector2(0, -2)
	t.self_modulate = Color(1.3, 1.3, 1.3)   # o galho fino sumia no fundo; 1,7 brilhava demais
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## Ressalto de pedra: uma laje que sai da parede, nas cores das pedras pintadas, com o
## tampo claro em cima, a frente escurecendo para baixo, contorno escuro e sombra na parede.
static func _arte_ressalto(largura: float, altura: float) -> Node2D:
	var n := Node2D.new()
	var sombra := Polygon2D.new()
	sombra.polygon = PackedVector2Array([Vector2(4, altura), Vector2(largura - 4, altura),
		Vector2(largura - 14, altura + 16), Vector2(14, altura + 16)])
	sombra.color = Color(0, 0, 0, 0.45)
	n.add_child(sombra)
	var frente := Polygon2D.new()
	frente.polygon = PackedVector2Array([Vector2(0, 6), Vector2(largura, 6),
		Vector2(largura - 3, altura), Vector2(3, altura)])
	var claro := Color8(88, 102, 92)
	var escuro := Color8(46, 56, 52)
	frente.vertex_colors = PackedColorArray([claro, claro, escuro, escuro])
	n.add_child(frente)
	var tampo := Polygon2D.new()
	tampo.polygon = PackedVector2Array([Vector2(5, 0), Vector2(largura - 5, 0),
		Vector2(largura, 6), Vector2(0, 6)])
	tampo.color = Color8(128, 140, 122)
	n.add_child(tampo)
	var contorno := Line2D.new()
	contorno.points = PackedVector2Array([Vector2(5, 0), Vector2(largura - 5, 0), Vector2(largura, 6),
		Vector2(largura - 3, altura), Vector2(3, altura), Vector2(0, 6), Vector2(5, 0)])
	contorno.width = 2.0
	contorno.default_color = Color(0.08, 0.1, 0.1, 0.8)
	n.add_child(contorno)
	return n

## Terra escura sob o chao (so desenho), visivel quando a camera usa a folga.
func _terra(largura: float, topo: float) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(0, topo), Vector2(largura, topo),
		Vector2(largura, topo + FOLGA_TOQUE), Vector2(0, topo + FOLGA_TOQUE)])
	p.uv = p.polygon
	p.texture = TEXTURAS["parede"]
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	p.color = Color(0.4, 0.4, 0.45)
	return p

func _inst(cena: String, pos: Vector2, props := {}) -> Node2D:
	var n: Node2D = load(cena).instantiate()
	n.position = pos
	for k in props.keys():
		n.set(k, props[k])
	add_child(n)
	return n

func _construir_objetos() -> void:
	for p in layout.get("pousos", []):
		_inst("res://scenes/objects/pouso.tscn", Vector2(p["x"], p["y"]), {"pouso_id": p["id"]})
	for b in layout.get("besouros", []):
		_inst("res://scenes/enemies/beetle.tscn", Vector2(b["x"], b["y"]),
			{"patrol_left": b.get("esq", 0.0), "patrol_right": b.get("dir", 200.0), "hp": b.get("hp", 2)})
	for m in layout.get("morcegos", []):
		_inst("res://scenes/enemies/bat.tscn", Vector2(m["x"], m["y"]),
			{"hp": m.get("hp", 2), "fio": m.get("fio", -1.0), "variante": layout.get("variante", "")})
	for ps in layout.get("passagens", []):
		var n: StaticBody2D = preload("res://scripts/objects/passagem.gd").new()
		n.position = Vector2(ps["x"], ps["y"])
		n.id = ps["id"]
		n.modo = ps["modo"]
		n.tamanho = Vector2(ps["w"], ps["h"])
		add_child(n)
		_arte_da_cena(n, ps["id"])
	for b in layout.get("bichos", []):
		_bicho(b)
	for e in layout.get("ecos", []):
		_inst("res://scenes/objects/echo.tscn", Vector2(e["x"], e["y"]), {"eco_id": e["id"], "chamativo": e.get("chamativo", false)})
	if layout.has("licao_assobio"):
		var la: Dictionary = layout["licao_assobio"]
		var eco := _inst("res://scenes/objects/echo.tscn", Vector2(la["x"], la["y"]), {"eco_id": "licao_assobio", "licao": true})
		var area := CircleShape2D.new()
		area.radius = 130.0
		eco.get_node("CollisionShape2D").shape = area
	for i in layout.get("itens", []):
		_inst("res://scenes/objects/item.tscn", Vector2(i["x"], i["y"]),
			{"item_id": i["id"], "mensagem": i.get("mensagem", "Item encontrado.")})
	var i_dormente := 0
	for pd in layout.get("plataformas_dormentes", []):
		var n := _inst("res://scenes/objects/sleeping_platform.tscn", Vector2(pd["x"], pd["y"]))
		n.scale.x = pd.get("w", 96) / 96.0
		_arte_da_cena(n, pd.get("id", "dormente_%d" % i_dormente))
		i_dormente += 1
	for porta in layout.get("portas", []):
		_inst("res://scenes/objects/door.tscn", Vector2(porta["x"], porta["y"]),
			{"target": Vector2(porta["alvo"][0], porta["alvo"][1]), "mensagem": porta.get("mensagem", "..."),
			"quebravel": porta.get("quebravel", false), "area": porta.get("area", ""),
			"atalho": porta.get("atalho", "" if porta.has("area") else "atalho"),
			"requer": porta.get("requer", ""), "arte": porta.get("arte", true)})
	# fase 2 (docs/07): nos do Raiz-gancho, agua funda e a Raiz-mestra
	for i in layout.get("nos", []).size():
		var no: Dictionary = layout["nos"][i]
		var nid: String = no.get("id", "no_%d" % i)
		var n := Area2D.new()
		n.set_script(preload("res://scripts/objects/no_raiz.gd"))
		n.position = Vector2(no["x"], no["y"])
		n.escondido = no.get("escondido", false)
		n.pintado = no.get("pintado", false)
		n.no_id = nid
		add_child(n)
		_arte_da_cena(n, nid)
	for a in layout.get("aguas", []):
		var ag := Area2D.new()
		ag.set_meta("geo", ["agua", a])
		ag.set_script(preload("res://scripts/objects/agua_funda.gd"))
		ag.position = Vector2(a["x"], a["y"])
		ag.tamanho = Vector2(a["w"], a["h"])
		ag.mare = a.get("mare", [])
		ag.desenho_de_y = a.get("desenho_de_y", -INF)
		ag.desenhar = a.has("mare") or a.get("desenhar", false) or not tem_cena_em(ag.position + Vector2(a["w"], a["h"]) / 2.0)
		add_child(ag)
	for bo in layout.get("bolhas", []):      # bolsas de ar no teto dos tuneis (docs/13)
		var bn := Area2D.new()
		bn.set_script(preload("res://scripts/objects/bolha_ar.gd"))
		bn.position = Vector2(bo["x"], bo["y"])
		bn.fixa = true
		add_child(bn)
	if layout.has("raiz_mestra"):
		var rm: Dictionary = layout["raiz_mestra"]
		var raiz := Area2D.new()
		raiz.set_script(preload("res://scripts/objects/raiz_mestra.gd"))
		raiz.position = Vector2(rm["x"], rm["y"])
		add_child(raiz)
	# itens que dao poder: a Gota-mestra (Mergulho) e a Brasa-mestra (Brasa)
	for pm in layout.get("poderes", []):
		var pn := Area2D.new()
		pn.set_script(preload("res://scripts/objects/poder_mestre.gd"))
		pn.position = Vector2(pm["x"], pm["y"])
		pn.poder = pm["id"]
		add_child(pn)
	for es in layout.get("espinhos", []):
		var en := StaticBody2D.new()
		en.set_script(preload("res://scripts/objects/espinheiro.gd"))
		en.position = Vector2(es["x"], es["y"])
		en.id = es["id"]
		en.tipo = es.get("tipo", "espinhos")
		en.tamanho = Vector2(es["w"], es["h"])
		add_child(en)
		_arte_da_cena(en, es["id"])
	for so in layout.get("sopros", []):      # rajadas de vento quente (docs/14)
		var sn := Area2D.new()
		sn.set_script(preload("res://scripts/objects/sopro.gd"))
		sn.position = Vector2(so["x"], so["y"])
		sn.tamanho = Vector2(so["w"], so["h"])
		sn.forca = so.get("forca", -190.0)
		add_child(sn)
	var tom := 0
	for bb in layout.get("banidas", []):     # cantos banidos (docs/15)
		var bbn := Area2D.new()
		bbn.set_script(preload("res://scripts/objects/bolha_banida.gd"))
		bbn.position = Vector2(bb["x"], bb["y"])
		bbn.raio = bb.get("raio", 46.0)
		bbn.tom = tom
		tom += 1
		add_child(bbn)
	if layout.has("bolha_canto"):
		var bc := Area2D.new()
		bc.set_script(preload("res://scripts/objects/bolha_canto.gd"))
		bc.position = Vector2(layout["bolha_canto"][0], layout["bolha_canto"][1])
		add_child(bc)
	for d in layout.get("dicas", []):
		_inst("res://scenes/objects/dica.tscn", Vector2(d["x"], d["y"]),
			{"mensagem": d["mensagem"], "tamanho": Vector2(d["w"], d["h"])})
	for v in layout.get("cipos", []):
		_inst("res://scenes/objects/vine.tscn", Vector2(v["x"], v["y"]), {"altura": v.get("altura", 288.0), "pintado": v.get("pintado", false)})
	# narrativa (docs/10, docs/11): murais e o Cururu
	for mu in layout.get("murais", []):
		var mn := Area2D.new()
		mn.set_script(preload("res://scripts/objects/mural.gd"))
		mn.position = Vector2(mu["x"], mu["y"])
		mn.mural_id = mu["id"]
		add_child(mn)
	for cu in layout.get("cururus", []):
		var cn := Node2D.new()
		cn.set_script(preload("res://scripts/objects/cururu.gd"))
		cn.position = Vector2(cu["x"], cu["y"])
		cn.cururu_id = cu["id"]
		cn.olha = Vector2(cu["olha"][0], cu["olha"][1])
		add_child(cn)
	if layout.has("pena_dourada"):
		var pd2: Dictionary = layout["pena_dourada"]
		_inst("res://scenes/objects/feather_pickup.tscn", Vector2(pd2["x"], pd2["y"]))
	if layout.has("final"):
		var fn: Dictionary = layout["final"]
		_inst("res://scenes/objects/end_trigger.tscn", Vector2(fn["x"], fn["y"]))
	if layout.has("soco"):
		var sc: Dictionary = layout["soco"]
		var luta_s := Node2D.new()
		luta_s.name = "SocoLuta"
		luta_s.set_script(preload("res://scripts/objects/soco_luta.gd"))
		luta_s.arena_esq = sc["arena"][0]
		luta_s.arena_dir = sc["arena"][1]
		luta_s.piso_y = sc["piso"]
		luta_s.soco_pos = Vector2(sc["soco"][0], sc["soco"][1])
		luta_s.ninho = Vector2(sc["ninho"][0], sc["ninho"][1])
		luta_s.mare_y = sc["mare"]
		luta_s.refugio = Vector2(sc["refugio"][0], sc["refugio"][1])
		luta_s.ninho_pintado = sc.get("ninho_pintado", false)
		luta_s.pos_guaras = sc.get("guaras", [])
		luta_s.pos_flores = sc.get("flores", [])
		luta_s.escala_guara = sc.get("escala_guara", 0.55)
		if sc.has("ninho_frente"):
			luta_s.ninho_frente = Vector2(sc["ninho_frente"][0], sc["ninho_frente"][1])
		add_child(luta_s)
	if layout.has("curupira"):
		var cp: Dictionary = layout["curupira"]
		var luta_c := Node2D.new()
		luta_c.name = "CurupiraLuta"
		luta_c.set_script(preload("res://scripts/objects/curupira_luta.gd"))
		luta_c.arena_esq = cp["arena"][0]
		luta_c.arena_dir = cp["arena"][1]
		luta_c.piso_y = cp["piso"]
		luta_c.nicho = Vector2(cp["nicho"][0], cp["nicho"][1])
		add_child(luta_c)
	# lutas das areas 4 em diante (docs/12): o bloco do layout tem o nome do chefe
	for nome_l in LUTAS:
		if layout.has(nome_l):
			var ld: Dictionary = layout[nome_l]
			var ln := Node2D.new()
			ln.name = str(nome_l).capitalize() + "Luta"
			ln.set_script(LUTAS[nome_l])
			ln.arena_esq = ld["arena"][0]
			ln.arena_dir = ld["arena"][1]
			ln.piso_y = ld["piso"]
			ln.dados = ld
			add_child(ln)
	if layout.has("fenda"):
		var fd: Dictionary = layout["fenda"]
		var luta := Node2D.new()
		luta.name = "FendaLuta"
		luta.set_script(preload("res://scripts/objects/fenda_luta.gd"))
		luta.presa_pos = Vector2(fd["presa"][0], fd["presa"][1])
		luta.chefe_pos = Vector2(fd["chefe"][0], fd["chefe"][1])
		luta.arena_esq = fd["arena"][0]
		luta.arena_dir = fd["arena"][1]
		luta.piso_y = fd["chefe"][1]
		for nome in fd["poleiros"]:
			var pol: Array = fd["poleiros"][nome]
			luta.poleiros[nome] = Vector2(pol[0], pol[1])
		add_child(luta)

## Bichos novos (scripts/enemies/<tipo>.gd): o resto das chaves vira propriedade.
## "bloco" (lacraia) e um retangulo [x, y, w, h].
func _bicho(b: Dictionary) -> Node2D:
	var n: Node2D = load("res://scripts/enemies/%s.gd" % b["tipo"]).new()
	n.position = Vector2(b["x"], b["y"])
	for k in b.keys():
		if k in ["tipo", "x", "y"]:
			continue
		var v = b[k]
		if k == "bloco":
			v = Rect2(v[0], v[1], v[2], v[3])
		n.set(k, v)
	if layout.has("variante") and not b.has("variante"):
		n.set("variante", layout["variante"])   # arte da area (ex.: bichos do mangue)
	if b["tipo"] == "chama_mare":
		n.set("sala", _sala_em(n.position))     # a toca tem pintura propria em cada sala
	add_child(n)
	Geo.aplicar_formas(n, b["tipo"], formas)   # corpo e area de dano editados no editor de geometria
	return n

## Id da sala do layout que contem o ponto ("" se nenhuma).
func _sala_em(pos: Vector2) -> String:
	for sala in layout.get("salas", []):
		var r: Array = sala["rect"]
		if Rect2(r[0], r[1], r[2], r[3]).has_point(pos):
			return sala["id"]
	return ""

func _montar_camera() -> void:
	camera = Camera2D.new()
	camera.zoom = Vector2(1.35, 1.35)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_player.add_child(camera)
	camera.make_current()
	_cortar_camera()

## A camera alcanca a Lume aos poucos. A conta e nossa, no passo da fisica: com a interpolacao ligada, a suavizacao
## da Camera2D roda mais de uma vez por passo (ate o Godot 4.5.2) e a camera ficava dura. CAMERA_K da a mesma
## puxada de antes (position_smoothing_speed 6 a 60 quadros por segundo), agora igual em qualquer tela.
const CAMERA_K := 6.32           # 1/s
var _cam_pos := Vector2.ZERO
var _cam_desvio := Vector2.ZERO  # olhar para cima ou para baixo, espiar

func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(camera):
		return
	_cam_pos = _cam_pos.lerp(_player.global_position + _cam_desvio, 1.0 - exp(-CAMERA_K * delta))
	camera.global_position = _cam_pos

func _cortar_camera() -> void:
	_cam_pos = _player.global_position + _cam_desvio
	camera.global_position = _cam_pos
	camera.reset_physics_interpolation()

## Olhar em volta: parada no chao, segurar para cima ou para baixo desce ou sobe a camera.
## Um toque rapido continua sendo porta; andar, pular ou levar dano traz a camera de volta.
const OLHAR_ESPERA := 0.55
const OLHAR_DISTANCIA := 260.0
var _olhar_t := 0.0

func _olhar(delta: float) -> void:
	if camera == null:
		return
	var v := Input.get_axis("move_up", "move_down")
	var p := _player as CharacterBody2D
	if absf(v) < 0.6 or p == null or not p.is_on_floor() or p.velocity.length() > 5.0:
		_olhar_t = 0.0
	else:
		_olhar_t += delta
	var alvo := signf(v) * OLHAR_DISTANCIA if _olhar_t > OLHAR_ESPERA else 0.0
	if _espiada == null or not _espiada.is_valid():
		_cam_desvio.y = move_toward(_cam_desvio.y, alvo, delta * 900.0)

## O Cururu respondeu ao Assobio: a camera desliza ate o detalhe que ele aponta, para e volta.
var _espiada: Tween

func espiar(ponto: Vector2) -> void:
	if camera == null or _player == null or (_espiada != null and _espiada.is_valid()):
		return
	var ate := (ponto - _player.global_position).limit_length(900.0)
	_espiada = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_espiada.tween_property(self, "_cam_desvio", ate, 0.7).set_trans(Tween.TRANS_SINE)
	_espiada.tween_interval(1.0)
	_espiada.tween_property(self, "_cam_desvio", Vector2.ZERO, 0.6).set_trans(Tween.TRANS_SINE)

## A camera nao mostra fora da sala atual (o retangulo da sala no layout).
## Entre salas vizinhas os limites deslizam; em teleporte (porta, renascer) corta direto.
func _limitar_camera(rect: Rect2) -> void:
	var vizinha := _rect_atual.has_area() and (is_equal_approx(rect.position.x, _rect_atual.end.x)
		or is_equal_approx(rect.end.x, _rect_atual.position.x))
	var acima_abaixo := _rect_atual.has_area() and is_equal_approx(rect.position.x, _rect_atual.position.x) \
		and (is_equal_approx(rect.position.y, _rect_atual.end.y) or is_equal_approx(rect.end.y, _rect_atual.position.y))
	var rect_antes := _rect_atual
	_rect_atual = rect
	_player.kill_y = rect.end.y + 320.0   # cair alem da sala (vao, descida) devolve a Lume ao ultimo ponto seguro
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	if acima_abaixo:
		_deslizar_vertical(rect_antes, rect)
		return
	camera.limit_top = int(rect.position.y)
	camera.limit_bottom = int(rect.end.y + _folga)
	var esq := _borda_esq(rect)
	if not vizinha:
		camera.limit_left = int(esq)
		camera.limit_right = int(rect.end.x)
		_cortar_camera()
		return
	_deslizar_camera(esq, rect.end.x)

## Na luta, a camera fica dentro da arena para o chefe nao sair da tela.
func travar_camera(esq: float) -> void:
	_trava_esq = esq
	if camera == null or not _rect_atual.has_area():
		return
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	_deslizar_camera(_borda_esq(_rect_atual), _rect_atual.end.x)

func soltar_camera() -> void:
	travar_camera(-INF)

# a trava so vale na sala em que ela cai
func _borda_esq(rect: Rect2) -> float:
	return _trava_esq if _trava_esq > rect.position.x and _trava_esq < rect.end.x else rect.position.x

## Descida: os limites de cima e de baixo deslizam em vez de cortar.
func _deslizar_vertical(_de: Rect2, para: Rect2) -> void:
	var meia := get_viewport_rect().size.y / camera.zoom.y / 2.0
	var centro := camera.get_screen_center_position().y
	var de_topo := centro - meia
	var de_base := centro + meia
	var base_nova := para.end.y + _folga
	_camera_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_camera_tween.tween_method(func(t: float):
		camera.limit_top = int(lerpf(de_topo, para.position.y, t))
		camera.limit_bottom = int(lerpf(de_base, base_nova, t)), 0.0, 1.0, TRANSICAO_CAMERA)
	_camera_tween.tween_callback(func():
		camera.limit_top = int(para.position.y)
		camera.limit_bottom = int(base_nova))

func _deslizar_camera(esq: float, dir: float) -> void:
	# parte das bordas que estao na tela agora
	var meia := get_viewport_rect().size.x / camera.zoom.x / 2.0
	var centro := camera.get_screen_center_position().x
	var de_esq := centro - meia
	var de_dir := centro + meia
	_camera_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_camera_tween.tween_method(func(t: float):
		camera.limit_left = int(lerpf(de_esq, esq, t))
		camera.limit_right = int(lerpf(de_dir, dir, t)), 0.0, 1.0, TRANSICAO_CAMERA)

# ---------- cenas pintadas (docs/06-cenas-pintadas.md) ----------

## Sala com "cena" no layout e a pasta da cena com cena.json: a sala usa a pintura.
## Sem cena.json (arte ainda nao gerada), a sala segue desenhada como antes.
func _ler_cenas() -> void:
	for sala in layout.get("salas", []):
		if not sala.has("cena"):
			continue
		var pasta: String = sala["cena"]
		if not pasta.begins_with("res://"):
			pasta = PASTA_CENAS + pasta
		if not pasta.ends_with("/"):
			pasta += "/"
		if not FileAccess.file_exists(pasta + "cena.json"):
			continue
		var f := FileAccess.open(pasta + "cena.json", FileAccess.READ)
		var dados = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(dados) != TYPE_DICTIONARY:
			push_warning("cena.json invalido: " + pasta)
			continue
		# a pintura comeca no canto da sala ("origem" desloca, em px do mundo) e cobre "tamanho"
		# (px do mundo; em geral a sala mais a folga de baixo). Mover a sala no layout move a pintura.
		var sala_r := _rect_da_sala(sala)
		var o: Array = dados.get("origem", [0, 0])
		var t: Array = dados.get("tamanho", [sala_r.size.x, sala_r.size.y + FOLGA_TOQUE])
		_cenas[sala["id"]] = {"pasta": pasta, "dados": dados, "escala": float(dados.get("escala", 1.0)),
			"rect": Rect2(sala_r.position + Vector2(o[0], o[1]), Vector2(t[0], t[1])), "pecas": []}

func _rect_da_sala(sala: Dictionary) -> Rect2:
	var r: Array = sala["rect"]
	return Rect2(r[0], r[1], r[2], r[3])

## O ponto esta dentro de uma pintura de sala? (o chao fica na borda de baixo da sala, mas
## dentro da pintura, que desce a folga)
func tem_cena_em(p: Vector2) -> bool:
	return _cena_em(p) != ""

func _cena_em(p: Vector2) -> String:
	for id in _cenas:
		if _cenas[id]["rect"].has_point(p):
			return id
	return ""

## Pecas da pintura (quadros de ate 2048 px, para caber em qualquer celular). A textura so
## e carregada quando a sala esta perto da camera (carregar_cenas_perto), para poupar memoria.
func _construir_cenas() -> void:
	for id in _cenas:
		var c: Dictionary = _cenas[id]
		var no := Node2D.new()
		no.name = "Cena_" + str(id)
		no.position = c["rect"].position
		add_child(no)
		c["no"] = no
		var mat_frente: ShaderMaterial = _montar_camadas(c, no)
		for camada in ["fundo", "frente"]:
			for peca in c["dados"].get(camada, []):
				var sp := Sprite2D.new()
				if camada == "fundo" and mat_frente != null:
					sp.material = mat_frente
				sp.centered = false
				sp.position = Vector2(peca["x"], peca["y"]) * c["escala"]
				sp.scale = Vector2.ONE * c["escala"]
				sp.z_index = Z_FUNDO if camada == "fundo" else Z_FRENTE
				no.add_child(sp)
				c["pecas"].append([sp, c["pasta"] + str(peca["arquivo"])])

## Camadas da sala (tools/camadas_fundo.py): a pintura vira mascara na frente e o fundo distante anda por tras.
## Sem "camadas" no cena.json a sala fica como sempre foi. Devolve o material da pintura (ou null).
func _montar_camadas(c: Dictionary, no: Node2D) -> ShaderMaterial:
	if c["dados"].has("camadas_v2"):
		return _montar_camadas_v2(c, no)
	var cam: Dictionary = c["dados"].get("camadas", {})
	if cam.is_empty():
		return null
	var tam: Vector2 = Vector2(c["dados"]["tamanho"][0], c["dados"]["tamanho"][1]) * c["escala"]
	var m := ShaderMaterial.new()
	m.shader = SHADER_FRENTE
	m.set_shader_parameter("mascara", load(c["pasta"] + str(cam["mascara"])))
	m.set_shader_parameter("sala_pos", c["rect"].position)
	m.set_shader_parameter("sala_tam", tam)
	var longe := ColorRect.new()
	longe.name = "FundoLonge"
	longe.size = tam
	longe.z_index = Z_LONGE
	longe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ml := ShaderMaterial.new()
	ml.shader = SHADER_LONGE
	ml.set_shader_parameter("ceu", load(c["pasta"] + str(cam["ceu"])))
	ml.set_shader_parameter("ruido", _ruido_longe())
	ml.set_shader_parameter("tam", tam)
	longe.material = ml
	no.add_child(longe)
	c["longe"] = ml
	return m

## Camadas de verdade (tools/camadas_v2.py): a frente fica como mascara (chao, troncos, copas) e o fundo (ceu, agua,
## arvores distantes) anda por tras em velocidades diferentes. Cada camada tem fator < 1: anda esse tanto do que a camera anda.
func _montar_camadas_v2(c: Dictionary, no: Node2D) -> ShaderMaterial:
	var v2: Dictionary = c["dados"]["camadas_v2"]
	var esc: float = float(v2.get("escala_camadas", 2)) * c["escala"]
	var tam: Vector2 = Vector2(c["dados"]["tamanho"][0], c["dados"]["tamanho"][1]) * c["escala"]
	var vista: float = float(v2.get("vista", 1920))
	var m := ShaderMaterial.new()
	m.shader = SHADER_FRENTE
	m.set_shader_parameter("mascara", load(c["pasta"] + str(v2["frente"])))
	m.set_shader_parameter("sala_pos", c["rect"].position)
	m.set_shader_parameter("sala_tam", tam)
	var camadas: Array = []
	var ceu: Dictionary = v2["ceu"]
	camadas.append(_camada_v2(no, c, ceu["arquivo"], float(ceu["fator"]), Vector2.ZERO, esc, -16))
	var agua: Dictionary = v2["agua"]
	camadas.append(_camada_v2(no, c, agua["arquivo"], float(agua["fator"]), Vector2(0, float(agua["y"])) * c["escala"], esc, -15))
	var grupos := {}
	for a in v2["arvores"]:
		var f := float(a["fator"])
		if not grupos.has(f):
			var n := Node2D.new()
			n.z_index = -14 + grupos.size()
			no.add_child(n)
			grupos[f] = n
			camadas.append({"no": n, "fator": f})
		var comp: float = ((tam.x - vista) * f + vista) / tam.x   # a camada e mais curta que a sala: as arvores se juntam
		var sp := Sprite2D.new()
		sp.texture = load(c["pasta"] + str(a["arquivo"]))
		sp.centered = false
		sp.scale = Vector2.ONE * esc
		sp.position = Vector2(float(a["x"]) * comp, float(a["y"])) * c["escala"]
		grupos[f].add_child(sp)
	c["v2"] = camadas
	return m

func _camada_v2(no: Node2D, c: Dictionary, arq: String, f: float, pos: Vector2, esc: float, z: int) -> Dictionary:
	var n := Node2D.new()
	n.z_index = z
	no.add_child(n)
	var sp := Sprite2D.new()
	sp.texture = load(c["pasta"] + arq)
	sp.centered = false
	sp.scale = Vector2.ONE * esc
	sp.position = pos
	n.add_child(sp)
	return {"no": n, "fator": f}

static var _tex_ruido: NoiseTexture2D
func _ruido_longe() -> NoiseTexture2D:
	if _tex_ruido == null:
		var r := FastNoiseLite.new()
		r.frequency = 0.012
		r.fractal_octaves = 3
		_tex_ruido = NoiseTexture2D.new()
		_tex_ruido.width = 256
		_tex_ruido.height = 256
		_tex_ruido.seamless = true
		_tex_ruido.noise = r
	return _tex_ruido

## A camera diz ao fundo distante onde esta, para as nuvens andarem em outra velocidade.
func _mover_fundos_longe() -> void:
	if camera == null:
		return
	var centro := camera.get_screen_center_position()
	for id in _cenas:
		var c: Dictionary = _cenas[id]
		if c.has("longe") and c["rect"].grow(TELA.x).has_point(centro):
			(c["longe"] as ShaderMaterial).set_shader_parameter("camera", centro - c["rect"].position)
		if c.has("v2") and c["rect"].grow(TELA.x).has_point(centro):
			var vista: float = float(c["dados"]["camadas_v2"].get("vista", 1920))
			var largura: float = float(c["dados"]["tamanho"][0]) * c["escala"]
			var rel := clampf(centro.x - vista * 0.5 - c["rect"].position.x, 0.0, maxf(largura - vista, 0.0))
			for l in c["v2"]:
				(l["no"] as Node2D).position.x = (1.0 - l["fator"]) * rel

## Carrega a pintura das salas que tocam a regiao (a sala atual e as vizinhas) e solta as outras.
func carregar_cenas_perto(rect: Rect2) -> void:
	var perto := rect.grow(TELA.x)
	for id in _cenas:
		var c: Dictionary = _cenas[id]
		var usar: bool = perto.intersects(c["rect"])
		for par in c["pecas"]:
			var sp: Sprite2D = par[0]
			if not usar:
				sp.texture = null
				_chegando.erase(sp)
			elif sp.texture == null:
				if rect.intersects(c["rect"]):
					sp.texture = load(par[1])   # a sala da Lume nao pode esperar
					_chegando.erase(sp)
				elif not _chegando.has(sp):
					ResourceLoader.load_threaded_request(par[1])
					_chegando[sp] = par[1]

## As salas vizinhas carregam fora da thread principal: no maximo uma peca entra por quadro, sem engasgo.
func _receber_pecas() -> void:
	for sp in _chegando:
		var estado := ResourceLoader.load_threaded_get_status(_chegando[sp])
		if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		sp.texture = ResourceLoader.load_threaded_get(_chegando[sp]) if estado == ResourceLoader.THREAD_LOAD_LOADED \
				else load(_chegando[sp])
		_chegando.erase(sp)
		return

## Objeto que se mexe ou some (plataforma dormente, parede que quebra): desenhado pela IA
## dentro da pintura, recortado no lugar exato (tools/cena_recortar.py) e entregue ao objeto.
func _arte_da_cena(n: Node2D, id: String) -> void:
	var sala := _cena_em(n.position)
	if sala == "" or not n.has_method("usar_arte_da_cena"):
		return
	var c: Dictionary = _cenas[sala]
	var o: Dictionary = c["dados"].get("objetos", {}).get(id, {})
	if o.is_empty():
		return
	var tex: Texture2D = load(c["pasta"] + str(o["arquivo"]))
	var pos: Vector2 = c["rect"].position + Vector2(o["x"], o["y"]) * c["escala"]
	n.usar_arte_da_cena(tex, pos, c["escala"])

## Formas livres de chao, rampa, pedra ou galho (pontos no mundo), so fisica:
## "solidos": [{"pontos": [[x, y], ...], "vazado": false}]. Seguem o contorno da pintura.
func _construir_solidos() -> void:
	for so in layout.get("solidos", []):
		criar_solido(so)

## Um solido do layout (ou novo, vindo do editor).
func criar_solido(so: Dictionary) -> StaticBody2D:
	var pts := PackedVector2Array()
	for p in so["pontos"]:
		pts.append(Vector2(p[0], p[1]))
	var sb := StaticBody2D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.add_to_group("fisica_da_cena")
	sb.set_meta("geo", ["solido", so])
	var cp := CollisionPolygon2D.new()
	cp.polygon = pts
	cp.one_way_collision = so.get("vazado", false)
	sb.add_child(cp)
	if mostrar_fisico:
		sb.add_child(_contorno_fisico(pts, so.get("vazado", false)))
	add_child(sb)
	return sb

static func _contorno_fisico(pts: PackedVector2Array, vazado: bool) -> Line2D:
	var l := Line2D.new()
	l.points = pts
	l.closed = not vazado
	l.width = 3.0
	l.default_color = Color(0.2, 1.0, 1.0, 0.9) if vazado else Color(1.0, 0.2, 0.8, 0.9)
	l.z_index = 50
	return l
