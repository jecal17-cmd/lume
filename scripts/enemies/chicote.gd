extends "res://scripts/enemies/bicho.gd"
## Aranha-chicote (amblipigio, docs/11): patrulha tateando com as patas compridas. Com a Lume na
## frente e ao alcance, ergue as patas (aviso de 0,4 s) e chicoteia longe; depois se cansa 1 s
## (hora de chegar e bicar). Assobio: perde o rumo por 2 s.

const VEL := 60.0
const AVISO := 0.4
const GOLPE := 0.2
const CANSADO := 1.0
const ALCANCE := 190.0      # o chicote vai mais longe que o bico: entrar depois do golpe

@export var patrol_left := -220.0
@export var patrol_right := 220.0

var _estado := "anda"       # anda | aviso | golpe | cansado | tonto
var _t := 0.0
var _x0 := 0.0
var _dir := 1.0
var _chicote: Area2D
var _forma: CollisionShape2D

func _init() -> void:
	nome = "chicote"
	tamanho = Vector2(54, 30)
	cor = Color(0.35, 0.28, 0.26)
	hp = 2

func _iniciar() -> void:
	_x0 = global_position.x
	_chicote = Area2D.new()
	_chicote.collision_layer = 0
	_chicote.collision_mask = 2
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(ALCANCE, 34)
	_forma.shape = r
	_forma.disabled = true
	_chicote.add_child(_forma)
	add_child(_chicote)
	_chicote.body_entered.connect(_tocou)

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	var p := _jogador()
	match _estado:
		"anda":
			pose = "anda_%d" % _quadro(_t, 4, 7.0)
			velocity.x = _dir * VEL
			var x := global_position.x - _x0
			if (_dir > 0.0 and x >= patrol_right) or (_dir < 0.0 and x <= patrol_left) or is_on_wall():
				_dir = -1.0 if x > 0.0 else 1.0
			if p != null and absf(p.global_position.y - global_position.y) < 70.0:
				var d := (p.global_position.x - global_position.x) * _dir
				if d > 0.0 and d < ALCANCE:
					_mudar("aviso")
		"aviso":
			pose = "aviso"
			velocity.x = 0.0
			if _t >= AVISO:
				_chicote.position = Vector2(_dir * (tamanho.x / 2.0 + ALCANCE / 2.0), 0)
				_forma.set_deferred("disabled", false)
				_mudar("golpe")
		"golpe":
			pose = "golpe"
			velocity.x = 0.0
			if _t >= GOLPE:
				_parar_golpe()
				_mudar("cansado")
		"cansado":
			pose = "cansado"
			velocity.x = 0.0
			if _t >= CANSADO:
				_mudar("anda")
		"tonto":
			pose = "cansado"
			velocity.x = 0.0
			if _t >= 2.0:
				_mudar("anda")
	move_and_slide()
	sprite.flip_h = _dir > 0.0      # a arte olha para a esquerda

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func _parar_golpe() -> void:
	_forma.set_deferred("disabled", true)

func pode_ferir() -> bool:
	return _estado != "tonto"

func _ao_levar_dano(de: Vector2) -> void:
	velocity.x = signf(global_position.x - de.x) * 240.0
	_parar_golpe()
	_dir = signf(de.x - global_position.x)
	_mudar("cansado")

func _ao_assobio(_s: float) -> void:
	_parar_golpe()
	_mudar("tonto")

func _ao_morrer() -> void:
	_parar_golpe()

func _tinta() -> Color:
	return Color(0.7, 0.9, 1.0) if _estado == "tonto" else Color.WHITE

func estado() -> String:
	return _estado

func _escala_arte() -> float:
	return 1.7      # patas compridas

func _desenho_provisorio(c: Color) -> void:
	draw_rect(Rect2(-18, -8, 36, 16), c)
	for i in 3:
		draw_line(Vector2(-12 + i * 12, 0), Vector2(-26 + i * 26, 15), c, 3.0)
	var ponta := Vector2(60 * _dir, -20)
	if _estado == "aviso":
		ponta = Vector2(-10 * _dir, -60)
	elif _estado == "golpe":
		ponta = Vector2((27 + ALCANCE) * _dir, 4)
	draw_line(Vector2(16 * _dir, -4), ponta, c.lightened(0.4), 2.0)
