extends "res://scripts/enemies/bicho.gd"
## Escorpiao de cinza (docs/14): anda devagar e mantem as pincas na frente (a bicada de frente resvala).
## Perto, levanta o ferrao (0,55 s) e crava no chao adiante: fica preso 1,1 s, a hora de bicar. Por tras
## a bicada sempre pega. O Assobio o faz erguer a cauda e travar por 2 s.

const VEL := 55.0
const VE := 150.0
const AVISO := 0.55
const PRESO := 1.1
const TRAVA := 2.0
const ALCANCE := 96.0

@export var patrulha := 200.0

var _estado := "anda"       # anda | aviso | crava | trava
var _t := 0.0
var _dir := -1.0
var _x0 := 0.0

func _init() -> void:
	nome = "escorpiao"
	pose_ref = "anda_1"
	largura_arte = 112.0        # com as pincas e o rabo, na tela
	tamanho = Vector2(74, 40)
	cor = Color(0.42, 0.36, 0.36)
	hp = 2

func _iniciar() -> void:
	_x0 = global_position.x
	pose = "anda_1"

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	var p := _jogador()
	match _estado:
		"anda":
			pose = "anda_%d" % _quadro(_t, 4, 7.0)
			velocity.x = VEL * _dir
			if is_on_wall() or not _chao_adiante() or absf(global_position.x - _x0) > patrulha and signf(global_position.x - _x0) == _dir:
				_dir = -_dir
			if p != null and _t > 0.6:
				var d := p.global_position - global_position
				if absf(d.x) < VE and absf(d.y) < 90.0:
					_dir = signf(d.x) if d.x != 0.0 else _dir
					_mudar("aviso")
		"aviso":
			pose = "ergue"
			velocity.x = 0.0
			if _t >= AVISO:
				_mudar("crava")
				_ferroar(p)
		"crava":
			pose = "crava"
			velocity.x = 0.0
			if _t >= PRESO:
				_mudar("anda")
		"trava":
			pose = "ergue"
			velocity.x = 0.0
			if _t >= TRAVA:
				_mudar("anda")
	move_and_slide()
	sprite.flip_h = _dir > 0.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func estado() -> String:
	return _estado

func _chao_adiante() -> bool:
	if not is_on_floor():
		return true
	return test_move(global_transform.translated(Vector2(_dir * tamanho.x * 0.6, 0)), Vector2(0, 20))

func _ferroar(p: Node2D) -> void:
	if p == null or not p.has_method("levar_dano"):
		return
	var d := p.global_position - global_position
	if d.x * _dir > 10.0 and d.x * _dir < ALCANCE + 24.0 and absf(d.y) < 70.0:
		p.levar_dano(1, global_position, self)

func pode_levar_bicada() -> bool:
	if _estado in ["crava", "trava"]:
		return true
	var p := _jogador()
	return p != null and signf(p.global_position.x - global_position.x) != _dir

func pode_ferir() -> bool:
	return _estado in ["anda", "aviso"]

func _ao_assobio(_s: float) -> void:
	_mudar("trava")

func _tinta() -> Color:
	return Color(0.75, 0.9, 1.15) if _estado == "trava" else Color.WHITE

func _desenho_provisorio(c: Color) -> void:
	draw_rect(Rect2(-30, -4, 60, 22), c)
	draw_circle(Vector2(32 * _dir, 2), 10.0, c.lightened(0.1))
	var alto := _estado in ["aviso", "trava"]
	var ponta := Vector2(70 * _dir, 16) if _estado == "crava" else Vector2((-10 if alto else -26) * _dir, -50 if alto else -34)
	draw_polyline(PackedVector2Array([Vector2(-28 * _dir, 0), Vector2(-40 * _dir, -28), ponta]), c, 7.0)
	draw_circle(ponta, 6.0, Color(0.85, 0.5, 0.3))
