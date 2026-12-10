extends Area2D
## Item de colecao (ex.: a pena sem dono). Vai para o Registro.

@export var item_id := "pena_sem_dono"
@export var mensagem := "Voce achou uma pena sem dono."

func _ready() -> void:
	body_entered.connect(_entrou)
	if GameState.data["items"].has(item_id):
		queue_free()

func _entrou(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	GameState.add_item(item_id)
	get_tree().call_group("hud", "mostrar_mensagem", mensagem)
	queue_free()
