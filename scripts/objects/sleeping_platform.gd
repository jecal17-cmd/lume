extends StaticBody2D
## Plataforma dormente: nao colide e fica apagada ate o Assobio acorda-la.
## A forma de colisao fica SEMPRE ativa; o que muda e a camada (16 = area,
## detectavel pelo pulso; 1 = mundo, solida para o jogador). Com a forma
## desabilitada o pulso nao enxerga o corpo (bug do v0.1).

var _acordada := false
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("dormindo")
	collision_layer = 16
	sprite.modulate = Color(1, 1, 1, 0.30)

func acordar() -> void:
	if _acordada:
		return
	_acordada = true
	remove_from_group("dormindo")
	collision_layer = 1
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(0.75, 1.2, 0.85, 1.0), 0.3)
