extends Area2D
## Dica de ambiente: uma frase quando a Lume passa por aqui (sem texto de historia, so o que ela percebe).

@export var mensagem := ""
@export var tamanho := Vector2(100, 100)

func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	cs.shape = r
	cs.position = tamanho / 2.0
	add_child(cs)
	body_entered.connect(_entrou)

func _entrou(body: Node) -> void:
	if body.is_in_group("player") and mensagem != "":
		get_tree().call_group("hud", "mostrar_mensagem", mensagem)
