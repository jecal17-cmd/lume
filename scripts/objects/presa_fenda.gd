extends StaticBody2D
## Area bicavel da presa presa na Fenda: o bico nas raizes e o que chama o semelhante.

signal bicada

func _ready() -> void:
	add_to_group("inimigos")   # o bico da Lume so enxerga este grupo
	collision_layer = 4
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(120, 130)
	cs.shape = r
	cs.position = Vector2(0, -68)
	add_child(cs)

func levar_dano(_qtd: int, _de: Vector2) -> void:
	bicada.emit()
