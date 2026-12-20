extends Node2D
## Soco-boi (chefe do Mangue, docs/07): garca grande e listrada que perdeu o canto grave.
## So o corpo e o bico; quem decide o que ele faz e a luta (scripts/objects/soco_luta.gd).
## O bico (a cabeca) e um StaticBody2D no grupo "inimigos": fere quando da o bote e, preso,
## leva a bicada da Lume. Parado, cansado, dormindo e cantando sao poses inteiras (assets/art/soco); no aviso,
## no bote e preso ele vira um boneco de pecas: corpo, pescoco (Line2D com as penas) e cabeca, que vai ate o bico.

signal bicado

const TAM := 2.2                 # grande como as penas, as pegadas e o ninho pintados (pedido do Jean, 20/12)
const DENS := 1.56              # os recortes tem 1,56 px por unidade das medidas abaixo
const PESCOCO := 170.0 * TAM    # altura do ombro (de onde sai o bote) acima dos pes
const ALCANCE := 780.0          # o bote vai ate aqui
const RAIO_CABECA := 36.0

const TEX := {
	"parado": preload("res://assets/art/soco/soco_parado_placeholder.png"),
	"cansado": preload("res://assets/art/soco/soco_cansado_placeholder.png"),
	"dormindo": preload("res://assets/art/soco/soco_dormindo_placeholder.png"),
	"cantando": preload("res://assets/art/soco/soco_cantando_placeholder.png"),
	"corpo": preload("res://assets/art/soco/soco_corpo_placeholder.png"),
	"anda_1": preload("res://assets/art/soco/soco_anda_1_placeholder.png"),
	"anda_2": preload("res://assets/art/soco/soco_anda_2_placeholder.png"),
	"anda_3": preload("res://assets/art/soco/soco_anda_3_placeholder.png"),
	"anda_4": preload("res://assets/art/soco/soco_anda_4_placeholder.png"),
	"asas_1": preload("res://assets/art/soco/soco_asas_1_placeholder.png"),
	"asas_2": preload("res://assets/art/soco/soco_asas_2_placeholder.png"),
	"asas_3": preload("res://assets/art/soco/soco_asas_3_placeholder.png"),
	"asas_4": preload("res://assets/art/soco/soco_asas_4_placeholder.png"),
	"pescoco": preload("res://assets/art/soco/soco_pescoco_placeholder.png"),
	"cabeca": preload("res://assets/art/soco/soco_cabeca_placeholder.png"),
	"cabeca_aberta": preload("res://assets/art/soco/soco_cabeca_aberta_placeholder.png"),
}
# x dos pes em cada recorte (as figuras olham para a esquerda)
const PES := {"parado": 115.0, "cansado": 141.0, "dormindo": 122.0, "cantando": 127.0, "corpo": 64.0,
	"anda_1": 126.8, "anda_2": 126.8, "anda_3": 126.8, "anda_4": 126.8,
	"asas_1": 134.5, "asas_2": 120.3, "asas_3": 135.4, "asas_4": 133.8}
const DENS_CICLO := 1.24         # as folhas de andar e de bater asas vieram menores
const ASAS := [1, 2, 2, 3, 4]    # sobe, segura no alto, empurra o ar
const FPS_ASAS := 7.0
const PASSO := 46.0              # unidades (x TAM) que ele anda em cada quadro
const GOLA := Vector2(-36.0, -180.0)      # de onde o pescoco sai do corpo
const CRANIO := Vector2(172.0, 46.0)      # centro da cabeca no recorte dela (bico para a esquerda)
const CRANIO_ABERTA := Vector2(160.0, 62.0)
const ESCALA_CABECA := 0.62               # as cabecas da folha de pecas vieram maiores que a das poses
const LUAR := Color(0.82, 0.9, 0.98)

var olhando := -1.0
var pose := "parado"            # parado | asas | aviso | bote | preso | cansado | dormindo | cantando
var vulneravel := false
var acertou_lume := false       # o ultimo bote pegou a Lume
var cabeca: StaticBody2D
var _fere: Area2D
var _cabeca_pos := Vector2.ZERO # relativa aos pes
var _t := 0.0
var _x_antes := INF
var _andou := 0.0               # distancia andada: move o ciclo das pernas
var sopro := 0.0                # s batendo as asas sem sair do lugar (o vento que guarda o ninho)
var _parou := 1.0               # s desde o ultimo passo
var _vis: Node2D                # tudo olha para a esquerda; espelha com olhando
var _inteiro: Sprite2D
var _corpo: Sprite2D
var _pescoco: Line2D
var _cab: Sprite2D
var _cab_vis := Vector2.ZERO    # cabeca desenhada (segue a de verdade com um pouco de atraso)

func _ready() -> void:
	_montar_arte()
	cabeca = StaticBody2D.new()
	cabeca.collision_layer = 4
	cabeca.collision_mask = 0
	cabeca.add_to_group("inimigos")
	cabeca.set_script(preload("res://scripts/enemies/soco_cabeca.gd"))
	cabeca.soco = self
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = RAIO_CABECA + 6.0
	f.shape = c
	cabeca.add_child(f)
	add_child(cabeca)
	_fere = Area2D.new()
	_fere.collision_layer = 0
	_fere.collision_mask = 2
	var f2 := CollisionShape2D.new()
	var c2 := CircleShape2D.new()
	c2.radius = RAIO_CABECA
	f2.shape = c2
	_fere.add_child(f2)
	cabeca.add_child(_fere)
	_fere.body_entered.connect(_tocou)
	descansar_cabeca()

func ombro() -> Vector2:
	return Vector2(0, -PESCOCO)

## Cabeca na posicao de descanso (pescoco esticado, bico para a frente).
func descansar_cabeca() -> void:
	_cabeca_pos = ombro() + Vector2(46.0 * olhando, -50.0) * TAM
	cabeca.position = _cabeca_pos

## Aviso de 0,4 s: o pescoco se recolhe.
func recolher() -> void:
	pose = "aviso"
	_cabeca_pos = ombro() + Vector2(-20.0 * olhando, 10.0) * TAM
	cabeca.position = _cabeca_pos

## Ponto (global) ate onde o bote chega mirando em alvo.
func ponta_do_bote(alvo: Vector2) -> Vector2:
	var o := global_position + ombro()
	return o + (alvo - o).limit_length(ALCANCE)

func cabeca_global() -> Vector2:
	return cabeca.global_position

func mover_cabeca_para(global_p: Vector2) -> void:
	_cabeca_pos = global_p - global_position
	cabeca.position = _cabeca_pos

func ferindo(sim: bool) -> void:
	_fere.set_deferred("monitoring", sim)

func _tocou(body: Node) -> void:
	if pose == "bote" and body.is_in_group("player") and body.has_method("levar_dano"):
		if body.levar_dano(1, cabeca.global_position, cabeca):
			acertou_lume = true

func olhar_para(x: float) -> void:
	if pose in ["parado", "cansado"]:
		olhando = signf(x - global_position.x) if absf(x - global_position.x) > 4.0 else olhando
		if pose == "parado":
			descansar_cabeca()

func _process(delta: float) -> void:
	_t += delta
	_atualizar_arte(delta)
	queue_redraw()

func _montar_arte() -> void:
	_vis = Node2D.new()
	_vis.modulate = LUAR
	add_child(_vis)
	_inteiro = Sprite2D.new()
	_inteiro.centered = false
	_vis.add_child(_inteiro)
	_corpo = Sprite2D.new()
	_corpo.centered = false
	_corpo.texture = TEX["corpo"]
	_corpo.scale = Vector2.ONE / DENS
	_corpo.position = Vector2(-PES["corpo"], -_corpo.texture.get_height() / DENS)
	_vis.add_child(_corpo)
	_pescoco = Line2D.new()
	_pescoco.texture = TEX["pescoco"]
	_pescoco.texture_mode = Line2D.LINE_TEXTURE_TILE    # as penas se repetem; esticado, nao vira borracha
	_pescoco.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_pescoco.joint_mode = Line2D.LINE_JOINT_ROUND
	_pescoco.width = 50.0
	var grosso := Curve.new()      # fino perto da cabeca, mais largo na gola
	grosso.add_point(Vector2(0, 0.8))
	grosso.add_point(Vector2(1, 1.0))
	_pescoco.width_curve = grosso
	var some := Gradient.new()      # a base se perde nas penas do peito
	some.offsets = PackedFloat32Array([0.0, 0.86, 1.0])
	some.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_pescoco.gradient = some
	_vis.add_child(_pescoco)
	_cab = Sprite2D.new()
	_cab.centered = false
	_cab.scale = Vector2(ESCALA_CABECA, ESCALA_CABECA) / DENS
	_vis.add_child(_cab)

func _atualizar_arte(delta: float) -> void:
	_vis.scale = Vector2(-olhando, 1.0) * TAM
	var pecas := pose in ["aviso", "bote", "preso"]
	_inteiro.visible = not pecas
	_corpo.visible = pecas
	_pescoco.visible = pecas
	_cab.visible = pecas
	if not pecas:
		var qual := _quadro_inteiro(delta)
		var dens := DENS_CICLO if qual.begins_with("a") else DENS
		var t: Texture2D = TEX[qual]
		_inteiro.texture = t
		var respira := 1.0 + (0.012 * sin(_t * (1.2 if pose == "dormindo" else 2.0)) if dens == DENS else 0.0)
		_inteiro.scale = Vector2(1.0, respira) / dens
		_inteiro.position = Vector2(-PES[qual], -t.get_height() * respira / dens)
		_cab_vis = Vector2(-70.0, -215.0)
		return
	var alvo := Vector2(_cabeca_pos.x * -olhando, _cabeca_pos.y) / TAM   # espaco de quem olha para a esquerda
	var dir := Vector2.LEFT
	if pose == "aviso":
		alvo = Vector2(-6.0, -236.0)      # recolhe para tras e para cima, como uma mola
		_cab_vis = _cab_vis.lerp(alvo, 1.0 - exp(-14.0 * delta))
	else:
		_cab_vis = alvo
		dir = (alvo - GOLA).normalized()
		if pose == "preso":
			_cab_vis += Vector2(sin(_t * 38.0) * 2.5, 0).rotated(dir.angle() + PI / 2.0)
	# pescoco em S: quanto mais longe a cabeca, mais reto
	var longe := clampf(GOLA.distance_to(_cab_vis) / 260.0, 0.0, 1.0)
	var c1 := _cab_vis - dir * 60.0 * (1.0 - longe * 0.5)
	var c2 := GOLA + Vector2(-34.0, -44.0) * (1.0 - longe)
	var pts := PackedVector2Array()
	for i in 15:
		pts.append(_cab_vis.bezier_interpolate(c1, c2, GOLA + Vector2(18, 34), i / 14.0))
	_pescoco.points = pts
	var aberta := pose == "bote"
	_cab.texture = TEX["cabeca_aberta" if aberta else "cabeca"]
	_cab.offset = -(CRANIO_ABERTA if aberta else CRANIO) * DENS
	_cab.position = _cab_vis
	_cab.rotation = wrapf(dir.angle() - PI, -PI, PI)
	_cab.modulate = Color(1.25, 1.2, 1.0) if vulneravel else Color.WHITE

## Parado, ele vira passos quando a luta o leva de um lugar a outro; "asas" e o vento que chama a mare.
func _quadro_inteiro(delta: float) -> String:
	var dx := 0.0 if _x_antes == INF else position.x - _x_antes
	_x_antes = position.x
	_parou = 0.0 if absf(dx) > 0.2 else _parou + delta
	sopro = maxf(0.0, sopro - delta)
	if pose == "asas" or (sopro > 0.0 and pose == "parado"):
		return "asas_%d" % ASAS[int(_t * FPS_ASAS) % ASAS.size()]
	if pose == "parado" and _parou < 0.12:
		_andou += dx * olhando       # andando de costas, as pernas voltam
		return "anda_%d" % (1 + posmod(int(floor(_andou / (PASSO * TAM))), 4))
	return pose

func _draw() -> void:
	if pose == "preso":
		# o bico preso balanca: a hora de bicar
		var s := sin(_t * 30.0) * 3.0
		draw_arc(_cabeca_pos, RAIO_CABECA + 12.0 + s, 0.0, TAU, 24, Color(1, 1, 0.7, 0.6), 3.0)
