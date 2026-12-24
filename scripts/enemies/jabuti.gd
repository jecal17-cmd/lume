extends "res://scripts/enemies/bicho.gd"
## Jabuti-brasa (docs/15): anda devagar com o casco aceso; o casco queima quem cai em cima e a bicada nele
## resvala. A cabeca, na frente, leva a bicada. O Assobio o faz se recolher por 4 s: o casco se apaga e
## aguenta a Lume em cima. 2 de vida.

const VEL := 42.0
const RECOLHE := 4.0

@export var patrulha := 260.0

var _estado := "anda"       # anda | casco
var _t := 0.0
var _dir := -1.0
var _x0 := 0.0
var _degrau: StaticBody2D

func _init() -> void:
	nome = "jabuti"
	pose_ref = "anda_1"
	largura_arte = 124.0        # o casco quase da altura da Lume: aguenta ela em cima
	tamanho = Vector2(92, 58)
	cor = Color(0.4, 0.26, 0.2)
	hp = 2

func _iniciar() -> void:
	_x0 = global_position.x
	pose = "anda_1"
	_degrau = StaticBody2D.new()
	_degrau.collision_layer = 0
	_degrau.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(84, 14)
	cs.shape = r
	cs.one_way_collision = true
	cs.position = Vector2(0, -22)
	_degrau.add_child(cs)
	add_child(_degrau)
	add_collision_exception_with(_degrau)

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	if _estado == "anda":
		pose = "anda_%d" % _quadro(_t, 4, 4.0)
		velocity.x = VEL * _dir
		var longe := absf(global_position.x - _x0) > patrulha and signf(global_position.x - _x0) == _dir
		var beira := is_on_floor() and not test_move(global_transform.translated(Vector2(_dir * 56.0, 0)), Vector2(0, 20))
		if is_on_wall() or longe or beira:
			_dir = -_dir
	else:
		pose = "casco"
		velocity.x = 0.0
		if _t >= RECOLHE:
			_estado = "anda"
			_t = 0.0
			_degrau.collision_layer = 0
	move_and_slide()
	sprite.flip_h = _dir > 0.0

func estado() -> String:
	return _estado

func pode_levar_bicada() -> bool:
	var p := _jogador()
	return _estado == "anda" and p != null and signf(p.global_position.x - global_position.x) == _dir \
		and p.global_position.y > global_position.y - 60.0

func pode_ferir() -> bool:
	return _estado == "anda"

func _ao_assobio(_s: float) -> void:
	_estado = "casco"
	_t = 0.0
	_degrau.collision_layer = 1

func _ao_morrer() -> void:
	_degrau.collision_layer = 0

func _tinta() -> Color:
	return Color(0.6, 0.6, 0.7) if _estado == "casco" else Color.WHITE

func _desenho_provisorio(c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-44, 18), Vector2(-34, -16), Vector2(0, -28), Vector2(34, -16), Vector2(44, 18)]), c)
	if _estado == "anda":
		draw_circle(Vector2(52 * _dir, 6), 11.0, c.lightened(0.3))
		draw_arc(Vector2(0, 10), 34.0, PI * 1.1, PI * 1.9, 12, Color(1.0, 0.55, 0.2), 5.0)
	draw_rect(Rect2(-34, 18, 14, 11), c.lightened(0.2))
	draw_rect(Rect2(20, 18, 14, 11), c.lightened(0.2))
