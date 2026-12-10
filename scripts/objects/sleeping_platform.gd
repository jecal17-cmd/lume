extends StaticBody2D
## Plataforma dormente: intangivel e apagada ate o Assobio acorda-la.

var _acordada := false
@onready var sprite: Sprite2D = $Sprite2D
@onready var shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("dormindo")
	shape.disabled = true
	sprite.modulate = Color(1, 1, 1, 0.30)

func acordar() -> void:
	if _acordada:
		return
	_acordada = true
	remove_from_group("dormindo")
	shape.set_deferred("disabled", false)
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(0.75, 1.2, 0.85, 1.0), 0.3)
