extends Area2D
## Pena dourada: libera o Planar (segurar o pulo no ar).

const VIDEO: VideoStream = preload("res://assets/video/flashback_planar_placeholder.ogv")

const Vivo = preload("res://scripts/objects/vivo.gd")

func _ready() -> void:
	body_entered.connect(_entrou)
	if GameState.data.get("planar", false):
		queue_free()
		return
	if not has_node("Sprite2D"):
		return
	Vivo.dar_vida($Sprite2D, Vivo.PENA)
	Vivo.flutuar($Sprite2D, 9.0, 0.16)
	Vivo.faiscas(self, Color(1.0, 0.82, 0.3, 0.9), Vector2.ZERO, 12)

func _entrou(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	GameState.set_planar(true)
	if body is Player:
		body.can_planar = true
	# a pena desperta uma lembranca da Lume (fade, estilo Nine Sols) que ensina o planar
	get_tree().call_group("hud", "mostrar_lembranca", [
		"Lume lembra de uma asa antiga,",
		"de um vento que a segurava sem peso.",
		"",
		"Segure o pulo no ar para planar.",
	], null, VIDEO)
	queue_free()
