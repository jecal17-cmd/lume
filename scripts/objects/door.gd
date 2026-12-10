extends Area2D
## Porta/atalho: teletransporta Lume para outro ponto (loop metroidvania).

@export var target := Vector2.ZERO
@export var mensagem := "Um atalho de volta ao comeco."
var _cd := 0.0

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)

func _ready() -> void:
	body_entered.connect(_entrou)

func _entrou(body: Node) -> void:
	if not body.is_in_group("player") or _cd > 0.0:
		return
	_cd = 1.0
	body.global_position = target
	body.velocity = Vector2.ZERO
	get_tree().call_group("hud", "mostrar_mensagem", mensagem)
