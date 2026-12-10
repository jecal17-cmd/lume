extends Area2D
## Fim do prototipo: a pergunta sem resposta.

func _ready() -> void:
	body_entered.connect(_entrou)

func _entrou(body: Node) -> void:
	if body.is_in_group("player"):
		get_tree().call_group("hud", "mostrar_final")
