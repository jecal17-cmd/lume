extends Area2D
## Cipo/raiz vertical: dentro dele, cima/baixo escala.

func _ready() -> void:
	body_entered.connect(func(b): if b.is_in_group("player") and b.has_method("entrar_vine"): b.entrar_vine())
	body_exited.connect(func(b): if b.is_in_group("player") and b.has_method("sair_vine"): b.sair_vine())
