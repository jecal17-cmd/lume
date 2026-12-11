extends StaticBody2D
## Plataforma dormente: nao colide e fica apagada ate o Assobio acorda-la.
## A forma de colisao fica SEMPRE ativa; o que muda e a camada (16 = area,
## detectavel pelo pulso; 1 = mundo, solida para o jogador). Com a forma
## desabilitada o pulso nao enxerga o corpo (bug do v0.1).

const LevelArte = preload("res://scripts/levels/level_builder.gd")

var _acordada := false
var _arte: TextureRect
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("dormindo")
	collision_layer = 16
	# mesma arte das plataformas, sem a folha unica esticada: apagada ate o Assobio
	sprite.visible = false
	var largura: float = 96.0 * scale.x
	_arte = LevelArte._arte_plataforma(largura)
	_arte.scale.x /= scale.x
	_arte.modulate = Color(0.7, 0.75, 1.0, 0.45)
	add_child(_arte)

func acordar() -> void:
	if _acordada:
		return
	_acordada = true
	remove_from_group("dormindo")
	collision_layer = 1
	var t := create_tween()
	t.tween_property(_arte, "modulate", Color(0.8, 1.25, 0.95, 1.0), 0.3)
