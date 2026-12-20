extends Area2D
## Raiz-mestra (sala M4 do Mangue, docs/07): libera o Raiz-gancho, como a pena dourada libera o Planar.
## A lembranca da ave de luz se lancando de raiz em raiz vira video quando houver (flashback_gancho).

const Vivo = preload("res://scripts/objects/vivo.gd")
const TEX := preload("res://assets/art/mangue_raiz_mestra_placeholder.png")
const VIDEO := "res://assets/video/flashback_gancho_placeholder.ogv"

var _t := 0.0

func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(70, 90)
	forma.shape = r
	forma.position = Vector2(0, -45)
	add_child(forma)
	body_entered.connect(_entrou)
	if GameState.data.get("gancho", false):
		queue_free()
		return
	Vivo.faiscas(self, Color(0.45, 1.0, 0.9, 0.9), Vector2(0, -45), 12)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# a raiz viva nasce do chao; so a luz do meio respira
	draw_texture(TEX, Vector2(-TEX.get_width() / 2.0, -TEX.get_height() + 6.0))
	var pulso := 0.5 + 0.5 * sin(_t * 2.5)
	draw_circle(Vector2(-12, -78), 30.0 + 6.0 * pulso, Color(0.45, 1.0, 0.9, 0.08 + 0.08 * pulso))
	draw_circle(Vector2(-12, -78), 14.0 + 3.0 * pulso, Color(0.6, 1.0, 0.95, 0.15 + 0.15 * pulso))

func _entrou(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	GameState.data["gancho"] = true
	GameState.add_item("raiz_mestra")
	if body is Player:
		body.can_gancho = true
	get_tree().call_group("hud", "mostrar_gancho", true)
	var video: VideoStream = load(VIDEO) if ResourceLoader.exists(VIDEO) else null
	get_tree().call_group("hud", "mostrar_lembranca", [
		"Lume lembra da ave de luz",
		"se lançando de raiz em raiz, sem tocar o chão.",
		"",
		"{gancho} lança a raiz até um nó brilhante. Pule para se soltar.",
	], null, video, "gancho")
	queue_free()
