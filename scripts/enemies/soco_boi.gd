extends Node2D
## Soco-boi (chefe do Mangue, docs/07): garca grande e listrada que perdeu o canto grave.
## So o corpo e o bico; quem decide o que ele faz e a luta (scripts/objects/soco_luta.gd).
## O bico (a cabeca) e um StaticBody2D no grupo "inimigos": fere quando da o bote e, preso,
## leva a bicada da Lume. Desenho provisorio ate a arte (assets/art/soco_*_placeholder.png).

signal bicado

const PESCOCO := 170.0          # altura do ombro (de onde sai o bote) acima dos pes
const ALCANCE := 560.0          # o bote vai ate aqui
const RAIO_CABECA := 22.0

var olhando := -1.0
var pose := "parado"            # parado | aviso | bote | preso | cansado | dormindo | cantando
var vulneravel := false
var acertou_lume := false       # o ultimo bote pegou a Lume
var cabeca: StaticBody2D
var _fere: Area2D
var _cabeca_pos := Vector2.ZERO # relativa aos pes
var _t := 0.0

func _ready() -> void:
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
	_cabeca_pos = ombro() + Vector2(46.0 * olhando, -50.0)
	cabeca.position = _cabeca_pos

## Aviso de 0,4 s: o pescoco se recolhe.
func recolher() -> void:
	pose = "aviso"
	_cabeca_pos = ombro() + Vector2(-20.0 * olhando, 10.0)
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
	queue_redraw()

func _draw() -> void:
	var corpo := Color(0.42, 0.36, 0.26)
	var listra := Color(0.22, 0.18, 0.12)
	var o := ombro()
	# pernas finas
	draw_line(Vector2(-10, 0), Vector2(-6, -70), Color(0.5, 0.45, 0.25), 4.0)
	draw_line(Vector2(10, 0), Vector2(6, -70), Color(0.5, 0.45, 0.25), 4.0)
	# corpo listrado
	var baixo := 18.0 if pose in ["cansado", "dormindo"] else 0.0
	var corpo_c := Vector2(-18.0 * olhando, -110.0 + baixo)
	draw_set_transform(corpo_c, -0.35 * olhando, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, 56.0, corpo)
	draw_set_transform(Vector2.ZERO)
	for i in 4:
		draw_line(corpo_c + Vector2(-30 + i * 18, -22), corpo_c + Vector2(-26 + i * 18, 22), listra, 4.0)
	# pescoco ate a cabeca
	var cab := _cabeca_pos if pose != "dormindo" else corpo_c + Vector2(30.0 * olhando, -20.0)
	draw_line(o + Vector2(0, 30 + baixo), cab, corpo, 14.0)
	draw_circle(cab, RAIO_CABECA, corpo)
	# bico longo amarelado, na direcao do pescoco
	var dir := (cab - o).normalized() if pose in ["bote", "preso"] else Vector2(olhando, 0.15)
	var bico_cor := Color(0.95, 0.8, 0.35) if vulneravel else Color(0.85, 0.75, 0.4)
	draw_line(cab, cab + dir * 52.0, bico_cor, 6.0)
	draw_circle(cab + Vector2(6.0 * olhando, -6), 4.0, Color(1.0, 0.85, 0.2))
	if pose == "preso":
		# o bico preso balanca: a hora de bicar
		var s := sin(_t * 30.0) * 3.0
		draw_arc(cab, RAIO_CABECA + 10.0 + s, 0.0, TAU, 20, Color(1, 1, 0.7, 0.6), 3.0)
