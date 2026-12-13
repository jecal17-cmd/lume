extends StaticBody2D
## Raizes que fecham o atalho: tres bicadas as derrubam.

signal cederam

var vida := 3

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group("inimigos")
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(70, 150)
	cs.shape = r
	add_child(cs)

func levar_dano(qtd: int, _de: Vector2) -> void:
	if vida <= 0:
		return
	vida -= qtd
	_lascas()
	var x := position.x
	var t := create_tween()
	t.tween_property(self, "position:x", x + 6.0, 0.04)
	t.tween_property(self, "position:x", x - 6.0, 0.08)
	t.tween_property(self, "position:x", x, 0.04)
	if vida <= 0:
		collision_layer = 0
		cederam.emit()

func _lascas() -> void:
	for i in 6:
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(-7, -2), Vector2(7, -3), Vector2(2, 4)])
		p.color = Color(0.36, 0.26, 0.17)
		p.position = position + Vector2(randf_range(-25, 25), randf_range(-60, 50))
		p.rotation = randf() * TAU
		get_parent().add_child(p)
		var t := p.create_tween()
		t.tween_property(p, "position", p.position + Vector2(randf_range(-50, 50), randf_range(40, 90)), 0.5)
		t.parallel().tween_property(p, "modulate:a", 0.0, 0.5)
		t.tween_callback(p.queue_free)
