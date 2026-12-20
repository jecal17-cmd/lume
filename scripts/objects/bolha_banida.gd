extends Area2D
## Um canto banido (docs/15): bolha de brasa com uma luz dentro. Assobiando perto, ela acende e responde uma
## nota. Depois do Boitata, todas subiram: a sala fica vazia.

const TONS := [1.0, 1.12, 1.25, 1.5, 1.68, 2.0]

var tom := 0
var raio := 46.0
var _t := 0.0
var _acesa := 0.0
var _som: AudioStreamPlayer2D

func _ready() -> void:
	add_to_group("bolhas_banidas")
	add_to_group("ouvintes")
	if GameState.data.get("coracao_curado", false):
		queue_free()
		return
	collision_layer = 16
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = raio
	cs.shape = c
	add_child(cs)
	_t = position.x * 0.01
	_som = AudioStreamPlayer2D.new()
	_som.stream = preload("res://assets/audio/assobio_placeholder.wav")
	_som.bus = "Efeitos"
	_som.volume_db = -12.0
	_som.pitch_scale = TONS[tom % TONS.size()] * 0.7
	add_child(_som)

func ouvir_assobio() -> void:
	_acesa = 1.0
	_som.play()

func acesa() -> bool:
	return _acesa > 0.0

func _process(delta: float) -> void:
	_t += delta
	_acesa = move_toward(_acesa, 0.0, delta * 0.4)
	queue_redraw()

func _draw() -> void:
	var c := Vector2(sin(_t * 0.6) * 8.0, sin(_t * 0.9) * 12.0)
	var a := 0.35 + 0.65 * _acesa
	draw_circle(c, raio * 1.5, Color(1.0, 0.5, 0.2, 0.08 + 0.14 * _acesa))
	draw_circle(c, raio, Color(0.9, 0.4, 0.15, 0.16))
	draw_arc(c, raio, 0, TAU, 36, Color(1.0, 0.65, 0.35, 0.75), 3.0)
	draw_arc(c + Vector2(-raio * 0.25, -raio * 0.25), raio * 0.5, PI * 1.05, PI * 1.45, 8, Color(1, 0.95, 0.85, 0.8), 3.0)
	for i in 3:
		var w := c + Vector2(cos(_t * 1.4 + i * TAU / 3.0), sin(_t * 1.1 + i * 2.0)) * raio * 0.35
		draw_circle(w, 5.0 + 3.0 * _acesa, Color(0.8, 1.0, 0.9, a))
