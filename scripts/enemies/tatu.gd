extends "res://scripts/enemies/bicho.gd"
## Tatu-bola: rola como bola de uma ponta a outra do trecho dele (nao da para bicar,
## e a bola fere); parado, se abre por 1,5 s (hora de bicar). 3 de vida.
## Assobio: fecha e para de rolar onde esta; abre 1 s depois.

const ROLA := 300.0
const ABERTO := 1.5

@export var patrol_left := -260.0
@export var patrol_right := 260.0

var _x0 := 0.0
var _dir := 1.0
var _estado := "aberto"          # bola | aberto | fechado
var _t := 0.0

func _init() -> void:
	vida_corpo = false      # tem movimento proprio por cima das poses
	nome = "tatu"
	pose_ref = "bola"
	tamanho = Vector2(44, 34)
	cor = Color(0.55, 0.5, 0.45)
	hp = 3

func _iniciar() -> void:
	_x0 = global_position.x

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	match _estado:
		"bola":
			pose = "bola"
			velocity.x = _dir * ROLA
			var x := global_position.x - _x0
			if (_dir > 0.0 and x >= patrol_right) or (_dir < 0.0 and x <= patrol_left):
				_dir = -_dir
				_mudar("aberto")
		"aberto":
			pose = "aberto"
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if _t >= ABERTO:
				_mudar("bola")
		"fechado":
			pose = "bola"
			velocity.x = 0.0
			if _t >= 1.0:
				_mudar("aberto")
	move_and_slide()
	if _estado == "bola" and is_on_wall():
		_dir = -_dir
		_mudar("aberto")
	fere_sempre = _estado != "aberto"
	sprite.rotation = sprite.rotation + _dir * ROLA / 18.0 * delta if _estado == "bola" else 0.0
	sprite.flip_h = _dir < 0.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func _ao_morrer() -> void:
	sprite.rotation = 0.0

func pode_levar_bicada() -> bool:
	return _estado == "aberto"

func _ao_assobio(_s: float) -> void:
	if _estado == "bola":
		_mudar("fechado")

func estado() -> String:
	return _estado

func _desenho_provisorio(c: Color) -> void:
	if _estado == "aberto":
		draw_rect(Rect2(-22, -10, 44, 22), c)
		draw_circle(Vector2(20 * _dir, 0), 7.0, c)
	else:
		draw_circle(Vector2.ZERO, 17.0, c)
		draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 16, c.darkened(0.3), 2.0)

func _escala_arte() -> float:
	return 1.0      # a bola cobre o corpo
