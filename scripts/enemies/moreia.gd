extends "res://scripts/enemies/bicho.gd"
## Moreia-do-mangue (docs/13): mora num buraco da raiz. Com a Lume na frente, mostra a cabeca (0,5 s) e
## da o bote reto para fora; recolhe devagar, e e ai que leva a bicada. 2 de vida. O Assobio a assusta:
## ela some no buraco por 3 s.

const AVISO := 0.5
const BOTE_VEL := 780.0
const RECOLHE_VEL := 130.0
const PARADA := 0.5
const ESCONDE := 3.0

@export var dir := -1.0           # para que lado o buraco abre
@export var alcance := 260.0

var _estado := "toca"       # toca | aviso | bote | fora | recolhe | some
var _t := 0.0
var _casa := Vector2.ZERO
var _corpo: Line2D

func _init() -> void:
	nome = "moreia"
	pose_ref = "cabeca"
	ancora_base = false
	tamanho = Vector2(54, 30)
	cor = Color(0.34, 0.4, 0.28)
	hp = 2

func _iniciar() -> void:
	suave = false      # o corpo dela e uma linha desenhada no mundo, da toca a cabeca
	_casa = global_position
	collision_mask = 0
	pose = "cabeca"
	_corpo = Line2D.new()
	_corpo.top_level = true
	_corpo.width = 24.0
	_corpo.z_index = -1
	_corpo.default_color = Color(0.3, 0.35, 0.24)
	_corpo.begin_cap_mode = Line2D.LINE_CAP_ROUND
	var c := "res://assets/art/bichos/moreia_corpo_placeholder.png"
	if ResourceLoader.exists(c):
		_corpo.texture = load(c)
		_corpo.texture_mode = Line2D.LINE_TEXTURE_TILE
		_corpo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_corpo.default_color = Color.WHITE
	add_child(_corpo)

func _mover(delta: float) -> void:
	_t += delta
	var p := _jogador()
	var fora := (global_position.x - _casa.x) * dir
	match _estado:
		"toca":
			pose = "cabeca"
			fora = move_toward(fora, -30.0, 200.0 * delta)
			if p != null and _t > 0.7:
				var d := p.global_position - _casa
				if d.x * dir > 0.0 and absf(d.x) < alcance + 60.0 and absf(d.y) < 70.0:
					_mudar("aviso")
		"aviso":
			pose = "cabeca"
			fora = move_toward(fora, 12.0, 200.0 * delta)
			if _t >= AVISO:
				_mudar("bote")
		"bote":
			pose = "bote"
			fora = minf(fora + BOTE_VEL * delta, alcance)
			if fora >= alcance:
				_mudar("fora")
		"fora":
			pose = "cabeca"
			if _t >= PARADA:
				_mudar("recolhe")
		"recolhe":
			pose = "cabeca"
			fora = move_toward(fora, -30.0, RECOLHE_VEL * delta)
			if fora <= -30.0:
				_mudar("toca")
		"some":
			fora = move_toward(fora, -30.0, 600.0 * delta)
			if _t >= ESCONDE:
				_mudar("toca")
	global_position = Vector2(_casa.x + fora * dir, _casa.y + sin(_t * 4.0) * 4.0 * clampf(fora / 80.0, 0.0, 1.0))
	sprite.flip_h = dir > 0.0      # a arte olha para a esquerda
	_corpo.points = PackedVector2Array([_casa - Vector2(40.0 * dir, 0), _casa.lerp(global_position, 0.5) + Vector2(0, sin(_t * 5.0) * 6.0), global_position - Vector2(16.0 * dir, 0)])
	_corpo.visible = fora > -10.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func estado() -> String:
	return _estado

func pode_levar_bicada() -> bool:
	return _estado in ["bote", "fora", "recolhe"]

func pode_ferir() -> bool:
	return _estado in ["bote", "fora"]

func _ao_levar_dano(_de: Vector2) -> void:
	velocity = Vector2.ZERO
	_mudar("recolhe")

func _ao_assobio(_s: float) -> void:
	_mudar("some")

func _ao_morrer() -> void:
	_corpo.visible = false

func _desenho_provisorio(c: Color) -> void:
	draw_circle(Vector2(6 * -dir, 0), 14.0, c)
	var boca := 10.0 if _estado == "bote" else 3.0
	draw_colored_polygon(PackedVector2Array([Vector2(-4 * dir, -12), Vector2(26 * dir, -boca), Vector2(10 * dir, 0), Vector2(26 * dir, boca), Vector2(-4 * dir, 12)]), c.lightened(0.1))
	draw_circle(Vector2(4 * dir, -6), 2.5, Color(0.9, 0.85, 0.5))
