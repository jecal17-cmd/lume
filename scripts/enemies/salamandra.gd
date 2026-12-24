extends "res://scripts/enemies/bicho.gd"
## Salamandra de brasa (docs/15): fica no lugar e cospe uma brasa em arco onde a Lume esta, depois de
## inchar o papo (0,7 s). Vazia, descansa 1,2 s. 2 de vida. O Assobio a faz engolir a brasa: ela soluca
## por 2,5 s.

const VE := 720.0
const INCHA := 0.7
const VAZIA := 1.2
const SOLUCO := 2.5
const G := 1100.0
const VOO := 0.95

var _estado := "espera"     # espera | incha | vazia | soluco
var _t := 0.0
var _dir := -1.0

func _init() -> void:
	nome = "salamandra"
	pose_ref = "parado"
	largura_arte = 118.0        # com o rabo, na tela
	tamanho = Vector2(72, 34)
	cor = Color(0.45, 0.22, 0.2)
	hp = 2

func _mover(delta: float) -> void:
	_t += delta
	velocity = Vector2(0.0, velocity.y + GRAVIDADE * delta)
	move_and_slide()
	var p := _jogador()
	var d := p.global_position - global_position if p != null else Vector2(9999, 0)
	match _estado:
		"espera":
			pose = "parado"
			if absf(d.x) < VE and absf(d.y) < 340.0:
				_dir = signf(d.x) if d.x != 0.0 else _dir
				if _t > 0.8:
					_mudar("incha")
		"incha":
			pose = "incha"
			if _t >= INCHA:
				_cuspir(d)
				_mudar("vazia")
		"vazia":
			pose = "cospe" if _t < 0.3 else "parado"
			if _t >= VAZIA:
				_mudar("espera")
		"soluco":
			pose = "incha" if fmod(_t, 0.6) < 0.2 else "parado"
			if _t >= SOLUCO:
				_mudar("espera")
	sprite.flip_h = _dir > 0.0

func _cuspir(d: Vector2) -> void:
	var b := Area2D.new()
	b.set_script(preload("res://scripts/objects/brasa_cuspida.gd"))
	b.position = position + Vector2(34.0 * _dir, -14)
	b.vel = Vector2(clampf(d.x, -VE, VE) / VOO, -G * VOO / 2.0 + d.y / VOO)
	b.grav = G
	get_parent().add_child(b)

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func estado() -> String:
	return _estado

func _ao_assobio(_s: float) -> void:
	_mudar("soluco")

func _desenho_provisorio(c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-40 * _dir, 14), Vector2(-14 * _dir, -6), Vector2(24 * _dir, -14), Vector2(38 * _dir, -2), Vector2(26 * _dir, 15)]), c)
	draw_circle(Vector2(22 * _dir, 6), 14.0 if _estado == "incha" else 6.0, Color(1.0, 0.5, 0.2, 0.8))
