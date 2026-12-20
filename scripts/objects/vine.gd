extends Area2D
## Cipo/raiz vertical: dentro dele, cima/baixo escala.

const ACIMA := 60.0

## Altura do cipo em px (o .tscn tem 288); o centro fica em position.
@export var altura := 288.0
## Cipo pintado na cena (docs/06): o Godot nao desenha outro por cima.
@export var pintado := false

func _ready() -> void:
	$Sprite2D.visible = false
	if not pintado:
		_desenhar_cipo()
	if altura != 288.0:
		var forma: CollisionShape2D = $CollisionShape2D
		var r := RectangleShape2D.new()
		r.size = Vector2(40, altura)
		forma.shape = r
	# a area passa um pouco do alto do cipo: de pe no galho, da para agarrar e descer
	var alta := RectangleShape2D.new()
	alta.size = Vector2(40, altura + ACIMA)
	$CollisionShape2D.shape = alta
	$CollisionShape2D.position.y = -ACIMA / 2.0
	body_entered.connect(func(b): _passou(b, true))
	body_exited.connect(func(b): _passou(b, false))

func _passou(b: Node, dentro: bool) -> void:
	if not b.is_in_group("player"):
		return
	if dentro:
		b.call("entrar_vine", self)
	else:
		b.call("sair_vine", self)
	get_tree().call_group("hud", "botao_cipo", dentro)

## Cipo com folhas, o desenho repetido na altura toda (nunca esticado).
func _desenhar_cipo() -> void:
	var tex: Texture2D = preload("res://assets/art/mangue_cipo_placeholder.png")
	var s := Sprite2D.new()
	s.texture = tex
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, tex.get_width(), altura)
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.modulate = Color(0.85, 0.95, 0.95)
	add_child(s)
