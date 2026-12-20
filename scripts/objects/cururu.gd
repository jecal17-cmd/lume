extends Node2D
## O Cururu (roteiro): um sapo velho e mudo, um por area, sempre olhando para um detalhe do cenario.
## Nao fala e nao fere. Quando a Lume chega perto, um fio de poeira de luz vai do olhar dele ate o
## detalhe. Se ela assobia, ele pisca e olha de novo.

const PERTO := 260.0
const TEX := "res://assets/art/cururu_%s_placeholder.png"

@export var cururu_id := "cururu_1"
@export var olha := Vector2.ZERO      # ponto do mundo para onde ele aponta

var _t := 0.0
var _pisca := 0.0
var _sprite: Sprite2D
var _luz: CPUParticles2D
var _player: Node2D

func _ready() -> void:
	add_to_group("cururus")
	add_to_group("ouvintes")
	_sprite = Sprite2D.new()
	_sprite.texture = _tex("parado")
	_sprite.flip_h = olha.x > global_position.x      # a arte olha para a esquerda
	add_child(_sprite)
	if _sprite.texture != null:
		_sprite.scale = Vector2.ONE * (72.0 / _sprite.texture.get_height())
		Pes.alinhar(_sprite, 0.0)
	_luz = CPUParticles2D.new()
	_luz.position = _olho()
	_luz.amount = 14
	_luz.lifetime = 2.4
	_luz.emitting = false
	_luz.direction = (olha - global_position - _olho()).normalized()
	_luz.spread = 3.0
	_luz.gravity = Vector2.ZERO
	var v := minf(olha.distance_to(global_position + _olho()), 900.0) / _luz.lifetime
	_luz.initial_velocity_min = v * 0.85
	_luz.initial_velocity_max = v
	_luz.scale_amount_min = 2.0
	_luz.scale_amount_max = 3.5
	_luz.color = Color(0.6, 1.0, 0.85, 0.8)
	var some := Gradient.new()
	some.set_color(0, Color(1, 1, 1, 0))
	some.add_point(0.25, Color.WHITE)
	some.set_color(2, Color(1, 1, 1, 0))
	_luz.color_ramp = some
	add_child(_luz)

func _tex(p: String) -> Texture2D:
	var c := TEX % p
	if ResourceLoader.exists(c):
		return load(c)
	c = "res://assets/art/bichos/sapo_parado_placeholder.png"
	return load(c) if ResourceLoader.exists(c) else null

func _olho() -> Vector2:
	return Vector2(18.0 * signf(olha.x - global_position.x), -54.0)

func _process(delta: float) -> void:
	_t += delta
	_pisca = maxf(0.0, _pisca - delta)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	_luz.emitting = apontando()
	if _sprite.texture != null:
		var fechado := _pisca > 0.0 or fmod(_t, 4.2) < 0.14
		_sprite.texture = _tex("piscando" if fechado else "parado")
		_sprite.scale.y = _sprite.scale.x * (1.0 + 0.015 * sin(_t * 1.8))
		Pes.alinhar(_sprite, 0.0)

func apontando() -> bool:
	return _player != null and _player.global_position.distance_to(global_position) < PERTO

func ouvir_assobio() -> void:
	_pisca = 0.5
	_luz.restart()
