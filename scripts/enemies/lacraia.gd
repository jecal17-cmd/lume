extends "res://scripts/enemies/bicho.gd"
## Lacraia: anda em volta de um bloco de raiz (em cima, pelo lado, por baixo).
## So pode ser bicada quando esta em cima (no chao). 2 de vida.
## Assobio: se esta no teto ou na parede, solta e cai de costas, atordoada 2,5 s;
## depois anda no chao onde caiu.

const VEL := 80.0

@export var bloco := Rect2(0, 0, 400, 70)   # o retangulo que ela contorna

var _s := 0.0                    # distancia andada no contorno
var _estado := "contorno"        # contorno | caindo | atordoada | chao
var _t := 0.0
var _dir := 1.0
var _x0 := 0.0

func _init() -> void:
	nome = "lacraia"
	pose_ref = "andando_1"
	largura_arte = 150.0
	tamanho = Vector2(120, 20)
	cor = Color(0.6, 0.25, 0.12)
	hp = 2

func _iniciar() -> void:
	_s = clampf(global_position.x - bloco.position.x, 0.0, bloco.size.x)
	pose = "andando_1"

func _perimetro() -> float:
	return 2.0 * (bloco.size.x + bloco.size.y)

## Ponto e lado do contorno: topo (para a direita), dir (desce), base (para a esquerda), esq (sobe).
func _no_contorno(s: float) -> Array:
	var w := bloco.size.x
	var h := bloco.size.y
	var a := tamanho.y / 2.0
	s = fposmod(s, _perimetro())
	var o := bloco.position
	if s < w:
		return [o + Vector2(s, -a), "topo"]
	s -= w
	if s < h:
		return [o + Vector2(w + a, s), "dir"]
	s -= h
	if s < w:
		return [o + Vector2(w - s, h + a), "base"]
	s -= w
	return [o + Vector2(-a, h - s), "esq"]

func lado() -> String:
	return _no_contorno(_s)[1] if _estado == "contorno" else "chao"

func _mover(delta: float) -> void:
	_t += delta
	pose = "andando_%d" % (1 + int(_t * 6.0) % 2)
	match _estado:
		"contorno":
			_s += VEL * delta
			var r: Array = _no_contorno(_s)
			global_position = r[0]
			rotation = {"topo": 0.0, "dir": PI / 2.0, "base": PI, "esq": -PI / 2.0}[r[1]]
		"caindo":
			rotation = PI
			velocity.y += GRAVIDADE * delta
			velocity.x = 0.0
			move_and_slide()
			if is_on_floor():
				_mudar("atordoada")
		"atordoada":
			pose = "costas"
			velocity.x = 0.0
			velocity.y += GRAVIDADE * delta
			move_and_slide()
			if _t >= 2.5:
				rotation = 0.0
				_x0 = global_position.x
				_mudar("chao")
		"chao":
			velocity.y += GRAVIDADE * delta
			velocity.x = _dir * VEL
			if absf(global_position.x - _x0) > 160.0:
				_dir = -signf(global_position.x - _x0)
			move_and_slide()
			if is_on_wall():
				_dir = -_dir
			sprite.flip_h = _dir < 0.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func pode_levar_bicada() -> bool:
	return lado() in ["topo", "chao"] or _estado == "atordoada"

func pode_ferir() -> bool:
	return _estado != "atordoada"

func _ao_levar_dano(de: Vector2) -> void:
	if _estado == "contorno":
		_s -= signf(de.x - global_position.x) * 30.0
	else:
		velocity.x = signf(global_position.x - de.x) * 200.0

func _ao_assobio(_s2: float) -> void:
	if _estado == "contorno" and lado() != "topo":
		velocity = Vector2.ZERO
		_mudar("caindo")
	elif _estado == "chao":
		_mudar("atordoada")

func _tinta() -> Color:
	return Color(0.7, 0.9, 1.0) if _estado == "atordoada" else Color.WHITE

func estado() -> String:
	return _estado

func _desenho_provisorio(c: Color) -> void:
	for i in 6:
		var x := -24.0 + i * 9.6
		draw_circle(Vector2(x, 0), 6.0, c)
		draw_line(Vector2(x, 0), Vector2(x - 3, 9), c, 2.0)
