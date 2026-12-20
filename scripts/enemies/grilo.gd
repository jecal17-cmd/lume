extends "res://scripts/enemies/bicho.gd"
## Grilo-da-gruta (docs/11): cego, so ouve. Da saltinhos no trecho dele; com a Lume perto, se agacha
## 0,4 s e salta nela. O Assobio o atrai: ele salta para onde ouviu o som. Da para leva-lo para longe
## ou para a agua.

const AVISO := 0.4
const ENTRE := 1.1
const OUVE := 340.0
const SALTO := Vector2(270.0, -560.0)
const SALTINHO := Vector2(120.0, -300.0)

@export var patrol_left := -200.0
@export var patrol_right := 200.0

var _estado := "parado"     # parado | agacha | salto
var _t := 0.0
var _dir := 1.0
var _x0 := 0.0
var _alvo_x := NAN          # de onde veio o Assobio
var _longo := false

func _init() -> void:
	nome = "grilo"
	tamanho = Vector2(44, 28)
	cor = Color(0.62, 0.52, 0.4)
	hp = 1

func _iniciar() -> void:
	_x0 = global_position.x
	_t = randf() * ENTRE

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	var p := _jogador()
	match _estado:
		"parado":
			pose = "parado"
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			if _t >= ENTRE and is_on_floor():
				var alvo := _alvo_x
				_longo = not is_nan(alvo)
				if is_nan(alvo) and p != null and global_position.distance_to(p.global_position) < OUVE:
					alvo = p.global_position.x
					_longo = true
				if _longo:
					_dir = signf(alvo - global_position.x)
				else:
					var x := global_position.x - _x0
					_dir = -1.0 if x > patrol_right else (1.0 if x < patrol_left else _dir)
				if _dir == 0.0:
					_dir = 1.0
				_mudar("agacha")
		"agacha":
			pose = "agacha"
			velocity.x = 0.0
			if _t >= AVISO:
				var s := SALTO if _longo else SALTINHO
				velocity = Vector2(s.x * _dir, s.y)
				_alvo_x = NAN
				_mudar("salto")
		"salto":
			pose = "salto"
			if _t > 0.1 and is_on_floor():
				_mudar("parado")
	move_and_slide()
	sprite.flip_h = _dir > 0.0      # a arte olha para a esquerda

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func _ao_assobio(_s: float) -> void:
	var p := _jogador()
	if p != null:
		_alvo_x = p.global_position.x
	if _estado != "salto":
		_dir = signf(_alvo_x - global_position.x) if not is_nan(_alvo_x) else _dir
		_longo = true
		_mudar("agacha")

func estado() -> String:
	return _estado

func _escala_arte() -> float:
	return 1.6      # as pernas de tras passam do corpo

func _desenho_provisorio(c: Color) -> void:
	draw_rect(Rect2(-20, -6, 40, 14), c)
	draw_line(Vector2(-12 * _dir, 0), Vector2(-24 * _dir, -18), c, 4.0)
	draw_line(Vector2(-24 * _dir, -18), Vector2(-28 * _dir, 13), c, 4.0)
	draw_line(Vector2(18 * _dir, -4), Vector2(44 * _dir, -20), c.lightened(0.3), 2.0)
