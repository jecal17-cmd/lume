extends Area2D
## Cipo/raiz vertical: dentro dele, cima/baixo escala.

## Altura do cipo em px (o .tscn tem 288); o centro fica em position.
@export var altura := 288.0
## Cipo pintado na cena (docs/06): o Godot nao desenha outro por cima.
@export var pintado := false

func _ready() -> void:
	$Sprite2D.visible = not pintado
	if altura != 288.0:
		var forma: CollisionShape2D = $CollisionShape2D
		var r := RectangleShape2D.new()
		r.size = Vector2(40, altura)
		forma.shape = r
		$Sprite2D.scale.y = 3.0 * altura / 288.0
	body_entered.connect(func(b): _passou(b, true))
	body_exited.connect(func(b): _passou(b, false))

func _passou(b: Node, dentro: bool) -> void:
	if not b.is_in_group("player"):
		return
	if dentro:
		b.call("entrar_vine", self)
	else:
		b.call("sair_vine")
	get_tree().call_group("hud", "botao_cipo", dentro)
