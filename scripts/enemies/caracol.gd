extends "res://scripts/enemies/bicho.gd"
## Caracol-de-pedra (Grota, docs/11): anda devagar com a cabeca de fora. Com a Lume perto, se fecha
## na casca (nao leva bicada e nao fere) e reabre depois de um tempo: a hora de bicar e quando ele sai.
## Assobio: fecha por 3 s e a casca serve de degrau.

const VEL := 34.0
const SUSTO := 150.0        # distancia em que ele se fecha
const FECHADO := 1.3
const ABERTO := 1.6         # fica de fora pelo menos isto antes de poder se fechar de novo
const DEGRAU := 3.0

@export var patrol_left := -160.0
@export var patrol_right := 160.0

var _estado := "anda"       # anda | casca | degrau
var _t := 0.0
var _x0 := 0.0
var _dir := 1.0
var _piso: CollisionShape2D

func _init() -> void:
	nome = "caracol"
	tamanho = Vector2(58, 44)
	cor = Color(0.45, 0.48, 0.5)
	hp = 2

func _iniciar() -> void:
	_x0 = global_position.x
	_t = ABERTO
	# a casca vira degrau so com o Assobio
	var sb := AnimatableBody2D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.sync_to_physics = false
	_piso = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(tamanho.x, 10)
	_piso.shape = r
	_piso.one_way_collision = true
	_piso.position = Vector2(0, -tamanho.y / 2.0 + 5.0)
	_piso.disabled = true
	sb.add_child(_piso)
	add_child(sb)
	add_collision_exception_with(sb)

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	match _estado:
		"anda":
			pose = "anda_%d" % _quadro(_t, 4, 5.0)
			velocity.x = _dir * VEL
			var x := global_position.x - _x0
			if (_dir > 0.0 and x >= patrol_right) or (_dir < 0.0 and x <= patrol_left) or is_on_wall():
				_dir = -1.0 if x > 0.0 else 1.0
			var p := _jogador()
			if _t >= ABERTO and p != null and global_position.distance_to(p.global_position) < SUSTO:
				_mudar("casca")
		"casca":
			pose = "casca"
			velocity.x = 0.0
			if _t >= FECHADO:
				_mudar("anda")
		"degrau":
			pose = "casca"
			velocity.x = 0.0
			if _t >= DEGRAU:
				_mudar("anda")
	move_and_slide()
	sprite.flip_h = _dir > 0.0      # a arte olha para a esquerda

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0
	_piso.set_deferred("disabled", novo != "degrau")

func pode_levar_bicada() -> bool:
	return _estado == "anda"

func pode_ferir() -> bool:
	return _estado == "anda"

func _ao_levar_dano(_de: Vector2) -> void:
	_mudar("casca")

func _ao_assobio(_s: float) -> void:
	_mudar("degrau")

func _ao_morrer() -> void:
	_piso.set_deferred("disabled", true)

func _tinta() -> Color:
	return Color(0.75, 0.95, 1.0) if _estado == "degrau" else Color.WHITE

func estado() -> String:
	return _estado

func _desenho_provisorio(c: Color) -> void:
	draw_circle(Vector2(0, 0), 22.0, c)
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU * 0.8, 18, c.darkened(0.35), 3.0)
	if _estado == "anda":
		draw_rect(Rect2(-30, 12, 60, 10), c.lightened(0.25))
		draw_line(Vector2(26 * _dir, 12), Vector2(36 * _dir, -8), c.lightened(0.25), 4.0)
