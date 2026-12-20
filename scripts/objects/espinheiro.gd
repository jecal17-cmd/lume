extends StaticBody2D
## Espinhos ou teias que fecham o caminho: so a Brasa os queima (docs/12). Encostar nos espinhos
## fere; a teia so segura. Queimado fica salvo em "segredos" e o caminho nao fecha de novo.

const QUEIMA_T := 0.9

var id := ""
var tipo := "espinhos"          # espinhos | teia
var tamanho := Vector2(80, 200)
var _queimando := false
var _t := 0.0
var _arte: Sprite2D = null
var _forma: CollisionShape2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	if id != "" and GameState.data["segredos"].has(id):
		queue_free()
		return
	add_to_group("queima")
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	_forma.shape = r
	_forma.position = tamanho / 2.0
	add_child(_forma)
	if tipo == "espinhos":
		var fere := Area2D.new()
		fere.collision_layer = 0
		fere.collision_mask = 2
		var f := CollisionShape2D.new()
		var r2 := RectangleShape2D.new()
		r2.size = tamanho + Vector2(8, 8)
		f.shape = r2
		f.position = tamanho / 2.0
		fere.add_child(f)
		add_child(fere)
		fere.body_entered.connect(_feriu)

func area_queima() -> Rect2:
	return Rect2(global_position, tamanho)

func usar_arte_da_cena(tex: Texture2D, pos: Vector2, escala: float) -> void:
	_arte = Sprite2D.new()
	_arte.texture = tex
	_arte.centered = false
	_arte.scale = Vector2(escala, escala)
	add_child(_arte)
	_arte.global_position = pos

func _feriu(body: Node) -> void:
	if not _queimando and body.is_in_group("player") and body.has_method("levar_dano"):
		body.levar_dano(1, Vector2(global_position.x + tamanho.x / 2.0, body.global_position.y))

func queimar() -> void:
	if _queimando:
		return
	_queimando = true
	Sons.tocar(self, "raizes", -5.0)
	if id != "":
		GameState.add_segredo(id)
	for i in 3:
		Impacto.faiscas(get_parent(), global_position + tamanho * Vector2(0.5, 0.2 + 0.3 * i), Color(1.0, 0.55, 0.15), 8, 160.0)
	_forma.set_deferred("disabled", true)
	var t := create_tween()
	t.tween_property(self, "modulate", Color(1.0, 0.45, 0.15, 0.0), QUEIMA_T)
	t.tween_callback(queue_free)

func _draw() -> void:
	if _arte != null:
		return
	if tipo == "teia":
		for i in 6:
			var y := tamanho.y * i / 5.0
			draw_line(Vector2(0, y), Vector2(tamanho.x, tamanho.y - y), Color(0.85, 0.85, 0.9, 0.6), 2.0)
			draw_line(Vector2(0, y), Vector2(tamanho.x, y), Color(0.85, 0.85, 0.9, 0.4), 2.0)
		return
	for i in int(tamanho.y / 22.0):
		var y := 11.0 + i * 22.0
		draw_line(Vector2(0, y), Vector2(tamanho.x, y + 8.0), Color(0.3, 0.2, 0.15), 7.0)
		draw_line(Vector2(tamanho.x * 0.3, y), Vector2(tamanho.x * 0.4, y - 14.0), Color(0.75, 0.65, 0.5), 3.0)
		draw_line(Vector2(tamanho.x * 0.7, y + 5.0), Vector2(tamanho.x * 0.6, y + 18.0), Color(0.75, 0.65, 0.5), 3.0)
