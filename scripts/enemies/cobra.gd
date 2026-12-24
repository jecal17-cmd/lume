extends "res://scripts/enemies/bicho.gd"
## Cobra-cipo (docs/12): pendurada num galho, igual a um cipo, com a ponta a uns palmos do caminho. Quando
## a Lume passa embaixo ela encolhe (0,45 s) e da o bote para baixo; depois pende cansada 1,2 s. 2 de vida.
## O Assobio a faz subir e se enrolar no galho por 3 s: o caminho fica livre.

const ALCANCE_X := 95.0
const AVISO := 0.45
const DESCE := 900.0
const SOBE := 200.0
const CANSADA := 1.2
const ENROLADA := 3.0

@export var fio := 220.0         # quanto o bote desce

var _estado := "cipo"       # cipo | aviso | bote | cansada | sobe | enrolada
var _t := 0.0
var _casa := Vector2.ZERO
var _corda: Line2D

func _init() -> void:
	nome = "cobra"
	pose_ref = "cabeca"
	ancora_base = false
	tamanho = Vector2(30, 40)
	cor = Color(0.36, 0.45, 0.24)
	hp = 2

func _iniciar() -> void:
	pose = "cabeca"
	_casa = global_position
	_corda = Line2D.new()
	_corda.width = 13.0
	_corda.top_level = true
	_corda.z_index = -1
	_corda.default_color = Color(0.27, 0.34, 0.2)
	_corda.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_corda.end_cap_mode = Line2D.LINE_CAP_ROUND
	var c := "res://assets/art/bichos/cobra_corpo_placeholder.png"
	if ResourceLoader.exists(c):
		_corda.texture = load(c)
		_corda.texture_mode = Line2D.LINE_TEXTURE_TILE
		_corda.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_corda.default_color = Color.WHITE
		_corda.width = 20.0      # o pescoco da arte da cabeca (24 px x escala 0,83)
	add_child(_corda)

func _mover(delta: float) -> void:
	_t += delta
	var p := _jogador()
	match _estado:
		"cipo":
			pose = "cabeca"
			global_position = _casa + Vector2(sin(_t * 1.3) * 5.0, 0)
			if p != null and _t > 0.6 and absf(p.global_position.x - _casa.x) < ALCANCE_X \
					and p.global_position.y > _casa.y and p.global_position.y < _casa.y + fio + 120.0:
				_mudar("aviso")
		"aviso":
			pose = "aviso"
			global_position = _casa + Vector2(sin(_t * 40.0) * 3.0, -26.0 * minf(1.0, _t / 0.15))
			if _t >= AVISO:
				_mudar("bote")
		"bote":
			pose = "bote"
			global_position.x = _casa.x
			global_position.y = minf(global_position.y + DESCE * delta, _casa.y + fio)
			if global_position.y >= _casa.y + fio:
				_mudar("cansada")
		"cansada":
			pose = "cabeca"
			global_position.x = _casa.x + sin(_t * 5.0) * 8.0
			if _t >= CANSADA:
				_mudar("sobe")
		"sobe":
			pose = "cabeca"
			global_position.y = move_toward(global_position.y, _casa.y, SOBE * delta)
			if global_position.y <= _casa.y:
				_mudar("cipo")
		"enrolada":
			pose = "cabeca"
			global_position.y = move_toward(global_position.y, _casa.y - 130.0, 420.0 * delta)
			if _t >= ENROLADA:
				_mudar("sobe")
				global_position.y = _casa.y - 130.0
	if _estado == "sobe" and global_position.y < _casa.y:
		global_position.y = move_toward(global_position.y, _casa.y, SOBE * delta)
	_desenhar_corpo()

## O corpo sobe do pescoco ate o galho, com a curva de um cipo solto.
func _desenhar_corpo() -> void:
	var topo := _casa + Vector2(0, -190)
	var pts := PackedVector2Array()
	for i in 13:
		var k := i / 12.0
		var q := topo.lerp(global_position + Vector2(0, -12), k)
		q.x += sin(k * PI * 2.0 + _t * 1.5) * 9.0 * sin(k * PI)
		pts.append(q)
	_corda.points = pts

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func estado() -> String:
	return _estado

func pode_ferir() -> bool:
	return _estado in ["bote", "aviso", "cipo"]

func _ao_levar_dano(_de: Vector2) -> void:
	velocity = Vector2.ZERO
	_mudar("cansada")

func _ao_assobio(_s: float) -> void:
	_mudar("enrolada")

func _ao_morrer() -> void:
	_corda.visible = false

func _desenho_provisorio(c: Color) -> void:
	var boca := 10.0 if _estado == "bote" else 3.0
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -16), Vector2(11, -16), Vector2(boca, 18), Vector2(0, 8), Vector2(-boca, 18)]), c.lightened(0.1))
	draw_circle(Vector2(-6, -6), 2.5, Color(0.95, 0.85, 0.4))
	draw_circle(Vector2(6, -6), 2.5, Color(0.95, 0.85, 0.4))
