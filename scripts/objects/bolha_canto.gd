extends Area2D
## A bolha diferente (docs/15): o canto preso da presa da Fenda. Nao abre com nada. Tocada, passa a seguir a
## Lume (em qualquer area) ate a Fenda.

var seguindo := false
var _t := 0.0
var _lume: Node2D

func _ready() -> void:
	add_to_group("bolha_canto")
	collision_layer = 0
	collision_mask = 2
	z_index = 4
	if seguindo:
		return
	if GameState.data.get("bolha_canto", false):
		queue_free()
		return
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 70.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_tocou)

func _tocou(b: Node) -> void:
	if not b.is_in_group("player") or GameState.data.get("bolha_canto", false):
		return
	GameState.data["bolha_canto"] = true
	GameState.save_game()
	get_tree().call_group("hud", "mostrar_mensagem", "Esta não abre. Ela puxa para o lado da Fenda.")
	get_tree().call_group("jogo", "seguir_bolha", global_position)
	queue_free()

func _process(delta: float) -> void:
	_t += delta
	if seguindo:
		if _lume == null or not is_instance_valid(_lume):
			_lume = get_tree().get_first_node_in_group("player")
		elif not _lume.cena:
			var alvo: Vector2 = _lume.global_position + Vector2(-62.0 * _lume.facing, -74.0)
			var perto := global_position.distance_to(alvo) < 900.0
			global_position = global_position.lerp(alvo, 1.0 - exp(-4.0 * delta)) if perto else alvo
	queue_redraw()

func _draw() -> void:
	var r := (20.0 if seguindo else 44.0) * (1.0 + 0.04 * sin(_t * 3.0))
	draw_circle(Vector2.ZERO, r * 1.6, Color(0.6, 0.5, 1.0, 0.14))
	draw_circle(Vector2.ZERO, r, Color(0.55, 0.45, 0.95, 0.25))
	draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(0.8, 0.75, 1.0, 0.9), 2.5)
	draw_circle(Vector2(sin(_t * 1.7) * r * 0.2, cos(_t * 1.3) * r * 0.2), r * 0.28, Color(0.95, 0.9, 1.0, 0.95))
