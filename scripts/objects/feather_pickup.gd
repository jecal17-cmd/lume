extends Area2D
## Pena dourada: libera o Planar (segurar o pulo no ar).

func _ready() -> void:
	body_entered.connect(_entrou)
	if GameState.data.get("planar", false):
		queue_free()

func _entrou(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	GameState.set_planar(true)
	if body is Player:
		body.can_planar = true
	get_tree().call_group("hud", "mostrar_mensagem", "Pena dourada! Agora voce plana: segure o pulo no ar.")
	queue_free()
