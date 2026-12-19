extends "res://scripts/enemies/bicho.gd"
## Taturana: lagarta lenta de espinhos nos galhos. Fere mesmo quando bicada (a excecao da
## regra do dano). 2 de vida. Assobio: se enrola numa bola baixa e parada por 3 s,
## e da para passar por cima.

const VEL := 28.0
# anda como mede-palmo: encolhe (arco) e estica (reta); so avanca enquanto estica
const PASSO_T := 0.55            # s de cada metade do passo

@export var patrol_left := -120.0
@export var patrol_right := 120.0

var _x0 := 0.0
var _dir := 1.0
var _enrolada := 0.0
var _passo := 0.0

func _init() -> void:
	nome = "taturana"
	pose_ref = "andando"
	tamanho = Vector2(50, 22)
	cor = Color(0.85, 0.65, 0.2)
	hp = 2
	fere_sempre = true

func _iniciar() -> void:
	_x0 = global_position.x
	pose = "andando"

func _mover(delta: float) -> void:
	velocity.y += GRAVIDADE * delta
	if _enrolada > 0.0:
		_enrolada -= delta
		velocity.x = 0.0
		pose = "enrolada"
		if _enrolada <= 0.0:
			_forma_hit.scale = Vector2.ONE
			_forma_hit.position.y = 0.0
	else:
		_passo += delta
		var esticando := fmod(_passo, PASSO_T * 2.0) >= PASSO_T
		pose = "esticada" if esticando else "andando"
		if variante != "":     # 8 quadros: a onda de contracao da cauda a cabeca
			pose = "andando_%d" % (1 + int(fmod(_passo, PASSO_T * 2.0) / (PASSO_T * 2.0) * 8.0) % 8)
		if _recuo <= 0.0:
			velocity.x = _dir * VEL * (2.0 if esticando else 0.0)
		var x := global_position.x - _x0
		if x < patrol_left:
			_dir = 1.0
		elif x > patrol_right:
			_dir = -1.0
	move_and_slide()
	sprite.flip_h = _dir < 0.0

func _ao_assobio(_s: float) -> void:
	_enrolada = 3.0
	# a bola e baixa: o espinho so pega quem encosta rente ao galho
	_forma_hit.scale = Vector2(0.6, 0.5)
	_forma_hit.position.y = tamanho.y * 0.25

func enrolada() -> bool:
	return _enrolada > 0.0

func _desenho_provisorio(c: Color) -> void:
	if _enrolada > 0.0:
		draw_circle(Vector2(0, 5), 11.0, c)
		return
	for i in 5:
		var x := -20.0 + i * 10.0
		draw_circle(Vector2(x, 2), 7.0, c)
		draw_line(Vector2(x, -4), Vector2(x, -14), Color(0.95, 0.9, 0.6), 2.0)
