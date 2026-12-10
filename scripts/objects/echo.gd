extends Area2D
## Eco: marca na parede, quase invisivel. O Assobio revela e registra.

@export var eco_id := "eco_1"
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("ecos")
	if GameState.data["echoes"].has(eco_id):
		sprite.modulate = Color(1, 1, 1, 0.9)
	else:
		sprite.modulate = Color(1, 1, 1, 0.12)

func revelar() -> void:
	if GameState.data["echoes"].has(eco_id):
		return
	GameState.add_echo(eco_id)
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 0.9, 0.5)
	get_tree().call_group("hud", "mostrar_mensagem", "Um eco apareceu na parede. Veja no Registro (pausa).")
