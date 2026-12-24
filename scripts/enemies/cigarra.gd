extends "res://scripts/enemies/bicho.gd"
## Cigarra muda (docs/12): pousada, bate as asas sem som. Com a Lume perto ela treme (0,5 s) e voa em
## linha reta para onde a Lume estava, bate no que houver e volta devagar ao pouso dela. O Assobio a faz
## tentar cantar: ela trava pousada, tremendo, por 3 s. 1 de vida.

const VE := 420.0
const AVISO := 0.5
const VEL := 470.0
const VOO_MAX := 1.1
const VOLTA := 150.0
const DESCANSO := 1.0

var _estado := "pousada"    # pousada | treme | voo | volta | canta
var _t := 0.0
var _casa := Vector2.ZERO
var _rumo := Vector2.LEFT
var _canta_t := 0.0

func _init() -> void:
	nome = "cigarra"
	pose_ref = "pousada"
	largura_arte = 76.0         # pousada, na tela (pouco mais da metade da Lume)
	ancora_base = false
	tamanho = Vector2(40, 30)
	cor = Color(0.5, 0.5, 0.36)
	hp = 1

func _iniciar() -> void:
	pose = "pousada"
	_casa = global_position
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

func _mover(delta: float) -> void:
	_t += delta
	var p := _jogador()
	sprite.position = Vector2.ZERO
	match _estado:
		"pousada":
			pose = "pousada"
			velocity = Vector2.ZERO
			if p != null and _t > DESCANSO and global_position.distance_to(p.global_position) < VE:
				_mudar("treme")
		"treme":
			pose = "pousada"
			velocity = Vector2.ZERO
			sprite.position.x = sin(_t * 70.0) * 2.5
			if p != null:
				_rumo = global_position.direction_to(p.global_position)
			if _t >= AVISO:
				_mudar("voo")
		"voo":
			pose = "voa_%d" % _quadro(_t, 2, 24.0)
			velocity = _rumo * VEL
			if _t >= VOO_MAX or (_t > 0.1 and get_slide_collision_count() > 0):
				_mudar("volta")
		"volta":
			pose = "voa_%d" % _quadro(_t, 2, 14.0)
			var d := _casa - global_position
			velocity = d.normalized() * VOLTA
			if d.length() < 6.0:
				global_position = _casa
				_mudar("pousada")
		"canta":
			pose = "pousada"
			velocity = Vector2.ZERO
			sprite.position.x = sin(_t * 90.0) * 1.5
			if _t >= _canta_t:
				_mudar("volta")
	# a volta passa pelos galhos: nao se prende em quina nenhuma
	collision_mask = 0 if _estado == "volta" else 1
	move_and_slide()
	if absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x > 0.0      # a arte olha para a esquerda

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func estado() -> String:
	return _estado

func pode_ferir() -> bool:
	return _estado != "canta"

func _ao_assobio(_s: float) -> void:
	_canta_t = 3.0
	_mudar("canta")

func _desenho_provisorio(c: Color) -> void:
	draw_circle(Vector2.ZERO, 12.0, c)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -4), Vector2(26, -14), Vector2(28, 2), Vector2(2, 6)]), Color(0.8, 0.85, 0.8, 0.5))
