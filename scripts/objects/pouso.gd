extends Area2D
## Pouso: lamparina de pedra. Ao tocar, Lume recupera a luz e o jogo salva.

const Vivo = preload("res://scripts/objects/vivo.gd")

@export var pouso_id := "pouso_1"
var _ativo := false
@onready var sprite: Sprite2D = $Sprite2D
var _som := AudioStreamPlayer.new()

func _ready() -> void:
	body_entered.connect(_entrou)
	_som.stream = preload("res://assets/audio/pouso_placeholder.wav")  # placeholder (regra 4)
	_som.bus = "Efeitos"
	add_child(_som)
	Vivo.dar_vida(sprite, Vivo.CHAMA)
	if GameState.data.get("checkpoint_id", "") == pouso_id:
		_marcar_ativo()

func _entrou(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if not _ativo:
		_ativo = true
		_marcar_ativo()
		_som.play()
		GameState.set_checkpoint(pouso_id, global_position + Vector2(0, -40))
		get_tree().call_group("hud", "mostrar_mensagem", "Pouso: luz recuperada, jogo salvo.")
	if body.has_method("restaurar_luz"):
		body.restaurar_luz()

func _marcar_ativo() -> void:
	_ativo = true
	sprite.modulate = Color(1.3, 1.3, 1.1)
	Vivo.faiscas(self, Color(1.0, 0.7, 0.25, 0.9), Vector2(0, -62))
