extends Area2D
## Raiz-mestra (sala M4 do Mangue, docs/07): libera o Raiz-gancho, como a pena dourada libera o Planar.
## A lembranca da ave de luz se lancando de raiz em raiz vira video quando houver (flashback_gancho).
## Desenho provisorio ate a arte.

const Vivo = preload("res://scripts/objects/vivo.gd")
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
	# uma raiz enrolada que brilha por dentro
	var y := -45.0 + sin(_t * 2.0) * 6.0
	for i in range(3):
		var a := _t * 1.5 + TAU * i / 3.0
		draw_arc(Vector2(0, y), 18.0 + i * 6.0, a, a + PI * 1.3, 16, Color(0.42, 0.29, 0.17), 6.0)
	draw_circle(Vector2(0, y), 9.0, Color(0.45, 1.0, 0.9, 0.8 + 0.2 * sin(_t * 4.0)))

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
	], null, video)
	queue_free()
