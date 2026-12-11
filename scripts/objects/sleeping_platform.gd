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
	sprite.modulate = Color(1.6, 1.6, 1.8, 0.55)
	# contorno fraco: da para ver que ha algo ali, apagado, antes do Assobio
	var borda := Line2D.new()
	borda.name = "Borda"
	borda.points = PackedVector2Array([Vector2(0, 1), Vector2(96, 1)])
	borda.width = 3.0
	borda.default_color = Color(0.7, 0.75, 0.9, 0.55)
	add_child(borda)

func acordar() -> void:
	if _acordada:
		return
	_acordada = true
	remove_from_group("dormindo")
	collision_layer = 1
	$Borda.default_color = Color(0.65, 1.0, 0.75, 0.95)
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(1.2, 2.0, 1.4, 1.0), 0.3)
