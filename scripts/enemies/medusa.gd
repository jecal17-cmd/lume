extends "res://scripts/enemies/bicho.gd"
## Agua-viva (docs/13): sobe e desce devagar no caminho de quem nada e fere quem encosta. Bicada nao
## adianta: o bico passa. O Assobio a acende e ela desce murcha por 3 s: a hora de passar por cima.

const MURCHA := 3.0

@export var sobe := 180.0         # quanto vai para cima e para baixo do lugar dela
@export var periodo := 5.0

var _t := 0.0
var _murcha := 0.0
var _y0 := 0.0
var _x0 := 0.0
var _desce := 0.0

func _init() -> void:
	nome = "medusa"
	pose_ref = "aberta"
	ancora_base = false
	tamanho = Vector2(58, 62)
	cor = Color(0.5, 0.7, 0.85)
	hp = 999

func _iniciar() -> void:
	_y0 = global_position.y
	_x0 = global_position.x
	_t = fmod(_x0 * 0.013, periodo)
	collision_mask = 0
	pose = "aberta"

func _mover(delta: float) -> void:
	_murcha = maxf(0.0, _murcha - delta)
	_desce = move_toward(_desce, sobe * 0.9 if _murcha > 0.0 else 0.0, 170.0 * delta)
	if _murcha <= 0.0:
		_t += delta
	var k := fmod(_t, periodo) / periodo
	pose = "fechada" if fmod(_t, 1.2) > 0.8 or _murcha > 0.0 else "aberta"
	global_position = Vector2(_x0 + sin(_t * 0.7) * 14.0, _y0 + sin(k * TAU) * sobe + _desce)

func pode_levar_bicada() -> bool:
	return false

func pode_ferir() -> bool:
	return _murcha <= 0.0

func murcha() -> bool:
	return _murcha > 0.0

func _ao_assobio(_s: float) -> void:
	_murcha = MURCHA

func _tinta() -> Color:
	return Color(0.75, 1.35, 1.25) if _murcha > 0.0 else Color(1, 1, 1, 0.9)

func _desenho_provisorio(c: Color) -> void:
	var h := 24.0 if pose == "aberta" else 30.0
	draw_colored_polygon(PackedVector2Array([Vector2(-28, 4), Vector2(-20, -h * 0.7), Vector2(0, -h), Vector2(20, -h * 0.7), Vector2(28, 4)]), Color(c, 0.75))
	for i in 5:
		var x := -20.0 + i * 10.0
		draw_line(Vector2(x, 4), Vector2(x + sin(_t * 3.0 + i) * 6.0, 34), Color(c.lightened(0.3), 0.7), 2.0)
