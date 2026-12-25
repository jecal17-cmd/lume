extends Area2D
## Bolha de ar (docs/13): sobe devagar dentro da agua; tocar nela enche o folego do Mergulho.
## Estoura na superficie ou depois de 7 s.

const SOBE := 70.0
const DURA := 7.0
const RAIO := 34.0

var fixa := false          # bolsa de ar presa no teto do tunel: nao sobe e volta depois de usada
var _t := 0.0
var _gasta := 0.0

func _ready() -> void:
	add_to_group("bolhas_ar")
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = RAIO
	cs.shape = c
	add_child(cs)
	body_entered.connect(_tocou)
	Suave.corpo(self)

func _physics_process(delta: float) -> void:
	_t += delta
	_gasta = maxf(0.0, _gasta - delta)
	queue_redraw()
	if fixa:
		return
	position += Vector2(sin(_t * 3.0) * 18.0, -SOBE) * delta
	if _t > DURA or not _na_agua():
		Impacto.faiscas(get_parent(), global_position, Color(0.8, 0.95, 1.0, 0.8), 8, 90.0)
		queue_free()

func _na_agua() -> bool:
	for a in get_tree().get_nodes_in_group("agua_funda"):
		if Rect2(a.global_position, a.tamanho).has_point(global_position):
			return true
	return false

func _tocou(body: Node) -> void:
	if _gasta > 0.0 or not body.is_in_group("player") or body.get("nado") == null:
		return
	body.nado.respirar()
	Impacto.faiscas(get_parent(), global_position, Color(0.8, 0.95, 1.0, 0.8), 12, 130.0)
	if fixa:
		_gasta = 4.0
	else:
		queue_free()

func _draw() -> void:
	if _gasta > 0.0:
		return
	var r := RAIO * (1.0 + 0.05 * sin(_t * 4.0))
	draw_circle(Vector2.ZERO, r, Color(0.7, 0.92, 1.0, 0.18))
	draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(0.85, 0.97, 1.0, 0.8), 2.5)
	draw_arc(Vector2(-r * 0.2, -r * 0.2), r * 0.55, PI * 1.05, PI * 1.45, 8, Color(1, 1, 1, 0.9), 3.0)
