extends StaticBody2D
## Passagem secreta: um pedaco de parede que se abre e fica aberto (salvo em "segredos").
## modo "assobio": parede rachada, o pulso do Assobio a derruba.
## modo "bico": raizes, tres bicadas as quebram.

const TEX_PAREDE := preload("res://assets/art/tile_parede.png")
const TEX_RAIZES := preload("res://assets/art/tile_raizes_placeholder.png")

var id := ""
var modo := "assobio"
var tamanho := Vector2(32, 160)
var vida := 3
var _aberta := false

func _ready() -> void:
	if GameState.data.get("segredos", []).has(id):
		queue_free()
		return
	collision_layer = 1 if modo == "assobio" else 1 | 4   # 4: a bicada alcanca
	collision_mask = 0
	add_to_group("rachada" if modo == "assobio" else "inimigos")
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	cs.shape = r
	cs.position = tamanho / 2.0
	add_child(cs)
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([Vector2.ZERO, Vector2(tamanho.x, 0), tamanho, Vector2(0, tamanho.y)])
	poly.uv = poly.polygon
	poly.texture = TEX_PAREDE if modo == "assobio" else TEX_RAIZES
	poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	add_child(poly)
	if modo == "assobio":
		# a rachada: uma linha escura em zigue-zague, e a pista para assobiar perto
		var risco := Line2D.new()
		risco.width = 3.0
		risco.default_color = Color(0.05, 0.04, 0.03, 0.9)
		var n := 6
		for i in n + 1:
			risco.add_point(Vector2(tamanho.x / 2.0 + (8.0 if i % 2 else -8.0), tamanho.y * i / n))
		add_child(risco)

## Sala com cena pintada: a parede (rachada ou de raizes) vem desenhada pela IA no lugar
## exato; a pintura por tras ja mostra a passagem aberta.
func usar_arte_da_cena(tex: Texture2D, pos_mundo: Vector2, escala: float) -> void:
	for c in get_children():
		if c is Polygon2D or c is Line2D:
			c.queue_free()
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.scale = Vector2.ONE * escala
	sp.position = pos_mundo - position
	add_child(sp)

func abrir() -> void:
	if _aberta:
		return
	_aberta = true
	collision_layer = 0
	GameState.add_segredo(id)
	get_tree().call_group("hud", "mostrar_mensagem", "Uma passagem escondida se abriu.")
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.5)
	t.parallel().tween_property(self, "position:y", position.y + 20.0, 0.5)
	t.tween_callback(queue_free)

## Bicada (modo "bico").
func levar_dano(qtd: int, _de: Vector2) -> void:
	if modo != "bico" or _aberta:
		return
	vida -= qtd
	var x := position.x
	var t := create_tween()
	t.tween_property(self, "position:x", x + 5.0, 0.04)
	t.tween_property(self, "position:x", x - 5.0, 0.08)
	t.tween_property(self, "position:x", x, 0.04)
	if vida <= 0:
		abrir()

func aberta() -> bool:
	return _aberta
