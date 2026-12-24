extends "res://scripts/enemies/bicho.gd"
## Calango-pedra (docs/14): com a Lume de frente para ele, vira pedra (a bicada resvala). De costas,
## corre ate ela. Virar de novo o pega correndo: ele leva 0,35 s para endurecer. 1 de vida.
## O Assobio o assusta: solta o rabo e foge por 2 s, sem ferir.

const VEL := 330.0
const VE := 620.0
const ENDURECE := 0.35
const FOGE := 2.0

var _estado := "pedra"      # pedra | corre | foge
var _t := 0.0
var _visto := 0.0
var _dir := -1.0

func _init() -> void:
	nome = "calango"
	pose_ref = "pedra"
	largura_arte = 72.0         # enrolado como pedra, na tela; correndo, com o rabo, fica com uns 130 px
	tamanho = Vector2(66, 30)
	cor = Color(0.5, 0.45, 0.4)
	hp = 1

func _iniciar() -> void:
	pose = "pedra"

func _olhada() -> bool:
	var p := _jogador()
	return p != null and signf(global_position.x - p.global_position.x) == signf(p.facing)

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	var p := _jogador()
	var d := p.global_position - global_position if p != null else Vector2(9999, 0)
	match _estado:
		"pedra":
			pose = "pedra"
			velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
			if _t > 0.4 and not _olhada() and absf(d.x) < VE and absf(d.y) < 160.0:
				_mudar("corre")
		"corre":
			pose = "corre_%d" % _quadro(_t, 4, 14.0)
			_dir = signf(d.x) if absf(d.x) > 6.0 else _dir
			velocity.x = VEL * _dir if _chao_adiante() else 0.0
			_visto = _visto + delta if _olhada() else 0.0
			if _visto >= ENDURECE or absf(d.x) > VE * 1.3:
				_mudar("pedra")
		"foge":
			pose = "corre_%d" % _quadro(_t, 4, 16.0)
			_dir = -signf(d.x) if d.x != 0.0 else _dir
			velocity.x = VEL * 1.1 * _dir if _chao_adiante() else 0.0
			if _t >= FOGE:
				_mudar("pedra")
	move_and_slide()
	sprite.flip_h = _dir > 0.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0
	_visto = 0.0

func estado() -> String:
	return _estado

func _chao_adiante() -> bool:
	return not is_on_floor() or test_move(global_transform.translated(Vector2(_dir * 44.0, 0)), Vector2(0, 20))

func pode_levar_bicada() -> bool:
	return _estado != "pedra"

func pode_ferir() -> bool:
	return _estado == "corre"

func _ao_assobio(_s: float) -> void:
	_mudar("foge")

func _desenho_provisorio(c: Color) -> void:
	if _estado == "pedra":
		c = Color(0.45, 0.45, 0.48)
	draw_colored_polygon(PackedVector2Array([Vector2(-34 * _dir, 12), Vector2(-10 * _dir, -8), Vector2(20 * _dir, -12), Vector2(36 * _dir, 0), Vector2(18 * _dir, 14)]), c)
	draw_line(Vector2(-10 * _dir, 2), Vector2(-46 * _dir, 12), c, 6.0)
