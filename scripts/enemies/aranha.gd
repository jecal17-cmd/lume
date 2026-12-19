extends "res://scripts/enemies/bicho.gd"
## Aranha-caranguejeira: mora no teto. Quando a Lume passa embaixo, desce no fio,
## fica 1 s parada balancando (hora de bicar) e sobe de volta. 2 de vida.
## Assobio: recolhe o fio e some no teto por 3 s.

const DESCE := 520.0
const SOBE := 220.0
const PARADA := 1.0
const ESPERA := 1.2
const ALCANCE_X := 110.0

@export var fio := 300.0        # quanto o fio desce a partir do ninho

var _ninho := Vector2.ZERO
var _estado := "alto"            # alto | desce | parada | sobe | escondida
var _t := 0.0
var _linha: Line2D

func _init() -> void:
	nome = "aranha"
	pose_ref = "encolhida"
	ancora_base = false
	tamanho = Vector2(38, 30)
	cor = Color(0.35, 0.22, 0.15)
	hp = 2

func _iniciar() -> void:
	_ninho = global_position
	_linha = Line2D.new()
	_linha.width = 2.0
	_linha.default_color = Color(0.85, 0.85, 0.8, 0.7)
	_linha.top_level = true
	_linha.z_index = -1
	add_child(_linha)
	pose = "pendurada"
	_t = ESPERA     # a primeira descida nao espera

func _mover(delta: float) -> void:
	_t += delta
	var p := _jogador()
	match _estado:
		"alto":
			pose = "encolhida"
			if p != null and _t >= ESPERA and absf(p.global_position.x - _ninho.x) < ALCANCE_X \
					and p.global_position.y > _ninho.y:
				_mudar("desce")
		"desce":
			pose = "pendurada"
			if variante != "":
				pose = "descendo_%d" % _quadro(_t, 4, 10.0)     # as patas ondulam na descida
			global_position.y = minf(global_position.y + DESCE * delta, _ninho.y + fio)
			if global_position.y >= _ninho.y + fio:
				_mudar("parada")
		"parada":
			pose = "pendurada"
			if variante != "":
				pose = "pendurada_%d" % _quadro(_t, 2, 3.0)
			global_position.x = _ninho.x + sin(_t * 6.0) * 10.0
			if _t >= PARADA:
				_mudar("sobe")
		"sobe", "escondida":
			pose = "encolhida"
			if variante != "" and _estado == "sobe":
				pose = "subindo_%d" % _quadro(_t, 2, 6.0)
			global_position.x = move_toward(global_position.x, _ninho.x, 60.0 * delta)
			var vel := SOBE * (3.0 if _estado == "escondida" else 1.0)
			global_position.y = maxf(global_position.y - vel * delta, _ninho.y)
			if _estado == "sobe" and global_position.y <= _ninho.y:
				_mudar("alto")
			elif _estado == "escondida" and _t >= 3.0:
				_mudar("alto")
	_linha.points = PackedVector2Array([_ninho + Vector2(0, -40), global_position])
	_linha.visible = global_position.y > _ninho.y + 4.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func _ao_levar_dano(_de: Vector2) -> void:
	_mudar("sobe")

func _ao_morrer() -> void:
	_linha.visible = false

func _ao_assobio(_s: float) -> void:
	_mudar("escondida")

func pode_ferir() -> bool:
	return _estado in ["desce", "parada"]

func pode_levar_bicada() -> bool:
	return _estado != "escondida"

func estado() -> String:
	return _estado

func _desenho_provisorio(c: Color) -> void:
	draw_circle(Vector2.ZERO, 15.0, c)
	for i in 4:
		var y := -9.0 + i * 6.0
		draw_line(Vector2(-12, y), Vector2(-24, y + 8), c, 3.0)
		draw_line(Vector2(12, y), Vector2(24, y + 8), c, 3.0)
