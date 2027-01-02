extends Area2D
## Brasa em arco (salamandra, Boitata): fere a Lume uma vez e se apaga no chao.

var vel := Vector2.ZERO
var grav := 1100.0
var raio := 13.0
var _t := 0.0

func _ready() -> void:
	add_to_group("brasas_cuspidas")
	collision_layer = 0
	collision_mask = 3
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = raio
	cs.shape = c
	add_child(cs)
	z_index = 3
	body_entered.connect(_bateu)
	Suave.corpo(self)

func _physics_process(delta: float) -> void:
	_t += delta
	vel.y += grav * delta
	position += vel * delta
	queue_redraw()
	if _t > 4.0:
		queue_free()

func _bateu(b: Node) -> void:
	if b.is_in_group("player") and b.has_method("levar_dano"):
		b.levar_dano(1, global_position)
	elif _t < 0.12:
		return
	Impacto.faiscas(get_parent(), global_position, Color(1.0, 0.55, 0.2), 8, 140.0)
	queue_free()

func _draw() -> void:
	draw_circle(Vector2.ZERO, raio * 1.7, Color(1.0, 0.45, 0.1, 0.25))
	draw_circle(Vector2.ZERO, raio, Color(1.0, 0.6, 0.2))
	draw_circle(Vector2.ZERO, raio * 0.5, Color(1.0, 0.95, 0.7))
