extends "res://scripts/enemies/bicho.gd"
## Fagulha (docs/15): um fogo pequeno que vigia. Roda em volta do lugar dela; com a Lume perto, encolhe
## (0,5 s), risca reto e volta devagar, mais fraca: a hora de bicar. O Assobio a faz dormir por 3 s.

const VE := 360.0
const AVISO := 0.5
const RISCO_VEL := 640.0
const RISCO := 0.55
const DORME := 3.0

var _estado := "ronda"      # ronda | aviso | risco | volta | dorme
var _t := 0.0
var _casa := Vector2.ZERO
var _v := Vector2.ZERO

func _init() -> void:
	nome = "fagulha"
	pose_ref = "ronda_1"
	ancora_base = false
	tamanho = Vector2(38, 38)
	cor = Color(1.0, 0.6, 0.25)
	hp = 1

func _iniciar() -> void:
	_casa = global_position
	collision_mask = 0
	pose = "ronda_1"

func _mover(delta: float) -> void:
	_t += delta
	var p := _jogador()
	match _estado:
		"ronda":
			pose = "ronda_%d" % _quadro(_t, 3, 8.0)
			global_position = global_position.lerp(_casa + Vector2(cos(_t * 1.6) * 70.0, sin(_t * 2.3) * 34.0), 4.0 * delta)
			if p != null and _t > 0.8 and global_position.distance_to(p.global_position) < VE:
				_mudar("aviso")
		"aviso":
			pose = "aviso"
			if _t >= AVISO and p != null:
				_v = (p.global_position - global_position).normalized() * RISCO_VEL
				_mudar("risco")
		"risco":
			pose = "risco"
			global_position += _v * delta
			if _t >= RISCO:
				_mudar("volta")
		"volta":
			pose = "ronda_%d" % _quadro(_t, 3, 5.0)
			global_position = global_position.move_toward(_casa, 110.0 * delta)
			if global_position.distance_to(_casa) < 8.0:
				_mudar("ronda")
		"dorme":
			pose = "dorme"
			global_position.y += sin(_t * 3.0) * 8.0 * delta
			if _t >= DORME:
				_mudar("volta")
	sprite.flip_h = _v.x > 0.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func estado() -> String:
	return _estado

func pode_ferir() -> bool:
	return _estado in ["ronda", "aviso", "risco"]

func _ao_assobio(_s: float) -> void:
	_mudar("dorme")

func _tinta() -> Color:
	return Color(0.55, 0.5, 0.6) if _estado == "dorme" else (Color(0.85, 0.8, 0.8) if _estado == "volta" else Color.WHITE)

func _desenho_provisorio(c: Color) -> void:
	var r := 12.0 if _estado == "aviso" else 18.0
	draw_circle(Vector2.ZERO, r * 1.6, Color(c, 0.25))
	draw_circle(Vector2.ZERO, r, c)
	draw_circle(Vector2(0, 3), r * 0.5, Color(1, 0.95, 0.7))
	draw_circle(Vector2(-5, -1), 2.0, Color.BLACK)
	draw_circle(Vector2(4, -1), 2.0, Color.BLACK)
