extends Area2D
## Item de colecao (ex.: a pena sem dono). Vai para o Registro.

const Vivo = preload("res://scripts/objects/vivo.gd")

@export var item_id := "pena_sem_dono"
@export var mensagem := "Você achou uma pena sem dono."

func _ready() -> void:
	body_entered.connect(_entrou)
	if GameState.data["items"].has(item_id):
		queue_free()
		return
	Vivo.dar_vida($Sprite2D, Vivo.PENA)
	Vivo.flutuar($Sprite2D)
	Vivo.faiscas(self, Color(1.0, 0.97, 0.85, 0.7), Vector2.ZERO, 4)

func _entrou(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	GameState.add_item(item_id)
	get_tree().call_group("hud", "mostrar_mensagem", mensagem)
	queue_free()
