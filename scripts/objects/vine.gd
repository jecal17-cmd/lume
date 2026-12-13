extends Area2D
## Cipo/raiz vertical: dentro dele, cima/baixo escala.

func _ready() -> void:
	body_entered.connect(func(b): _passou(b, true))
	body_exited.connect(func(b): _passou(b, false))

func _passou(b: Node, dentro: bool) -> void:
	if not b.is_in_group("player"):
		return
	b.call("entrar_vine" if dentro else "sair_vine")
	get_tree().call_group("hud", "botao_cipo", dentro)
