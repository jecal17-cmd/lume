extends Area2D
## Porta/atalho: uma passagem visivel entre as raizes. Nao teleporta no
## toque — a Lume entra quando o jogador aperta Cima (loop metroidvania).

@export var target := Vector2.ZERO
@export var mensagem := "Um atalho de volta ao começo."
var _player: Node2D = null
var _cd := 0.0

func _ready() -> void:
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	if _player != null and _cd <= 0.0 and Input.is_action_just_pressed("move_up"):
		_cd = 1.5
		_player.global_position = target
		_player.velocity = Vector2.ZERO
		get_tree().call_group("hud", "mostrar_mensagem", mensagem)

func _entrou(body: Node) -> void:
	if body.is_in_group("player"):
		_player = body
		get_tree().call_group("hud", "botao_porta", true)
		get_tree().call_group("hud", "mostrar_mensagem", "Uma passagem entre as raízes. Cima para entrar.")

func _saiu(body: Node) -> void:
	if body == _player:
		_player = null
		get_tree().call_group("hud", "botao_porta", false)
