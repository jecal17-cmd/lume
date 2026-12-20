extends Area2D
## Item que da um poder: a Gota-mestra (Mergulho) e a Brasa-mestra (Brasa), como a Raiz-mestra da o
## gancho. A lembranca da ave de luz vira video quando houver (flashback_<poder>).

const Vivo = preload("res://scripts/objects/vivo.gd")
const DADOS := {
	"mergulho": {"item": "gota_mestra", "cor": Color(0.4, 0.8, 1.0), "linhas": [
		"Lume lembra da ave de luz",
		"fechando as asas e entrando na água sem medo.",
		"",
		"{mergulho} leva para o fundo. As direções nadam. Suba antes que o ar acabe."]},
	"brasa": {"item": "brasa_mestra", "cor": Color(1.0, 0.6, 0.25), "linhas": [
		"Lume lembra da ave de luz",
		"abrindo caminho com a própria chama.",
		"",
		"{brasa} acende a lamparina e queima espinhos e teias."]},
}

var poder := "mergulho"
var _t := 0.0

func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	if GameState.data.get(poder, false):
		queue_free()
		return
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(70, 90)
	forma.shape = r
	forma.position = Vector2(0, -45)
	add_child(forma)
	body_entered.connect(_entrou)
	Vivo.faiscas(self, DADOS[poder]["cor"], Vector2(0, -45), 12)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var cor: Color = DADOS[poder]["cor"]
	var c := Vector2(0, -45.0 + sin(_t * 2.0) * 6.0)
	draw_circle(c, 30.0, Color(cor, 0.18 + 0.06 * sin(_t * 4.0)))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -24), c + Vector2(13, 0), c + Vector2(9, 14),
		c + Vector2(0, 18), c + Vector2(-9, 14), c + Vector2(-13, 0)]), cor)
	draw_circle(c + Vector2(-3, 4), 4.0, Color(1, 1, 1, 0.85))

func _entrou(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	GameState.data[poder] = true
	GameState.add_item(DADOS[poder]["item"])
	body.set("can_" + poder, true)
	get_tree().call_group("hud", "mostrar_gancho", true)   # atualiza os botoes de toque dos poderes
	var video := "res://assets/video/flashback_%s_placeholder.ogv" % poder
	get_tree().call_group("hud", "mostrar_lembranca", DADOS[poder]["linhas"], null,
		load(video) if ResourceLoader.exists(video) else null, poder)
	queue_free()
