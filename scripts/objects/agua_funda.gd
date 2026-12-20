extends Area2D
## Agua funda (regra nova da area 2, docs/07): cair nela devolve a Lume ao ultimo chao seguro e
## apaga 1 de luz (o mesmo que cair num vao). Sem cena pintada, desenha uma agua provisoria.
## O retangulo e [x, y, w, h]; y e a superficie. A Lume afunda um pouco antes de voltar.

const AFUNDA := 24.0     # px abaixo da superficie em que a agua pega (pe molhado nao conta)

var tamanho := Vector2(400, 200)
var desenhar := true
## Para onde a agua devolve a Lume (a mare do soco-boi: a raiz alta). INF: o ultimo chao seguro.
var volta := Vector2.INF
var _t := 0.0

func _ready() -> void:
	add_to_group("agua_funda")
	collision_layer = 16
	collision_mask = 2
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(tamanho.x, tamanho.y - AFUNDA)
	forma.shape = r
	forma.position = Vector2(tamanho.x / 2.0, AFUNDA + (tamanho.y - AFUNDA) / 2.0)
	add_child(forma)
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)
	z_index = 2

## y da superficie no mundo (o chefe socó-boi sobe a mare mudando o retangulo).
func superficie() -> float:
	return global_position.y

func _entrou(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("cair_na_agua"):
		body.na_agua += 1
		Impacto.faiscas(get_parent(), body.global_position, Color(0.7, 0.85, 0.9, 0.8), 8, 180.0)
		# a mare do soco-boi (volta definida) continua devolvendo; nas outras, o Mergulho nada
		if volta == Vector2.INF and body.has_method("entrar_na_agua") and body.entrar_na_agua(self):
			return
		body.cair_na_agua(volta)

func _saiu(body: Node) -> void:
	if body.is_in_group("player") and "na_agua" in body:
		body.na_agua = maxi(0, body.na_agua - 1)
		if body.get("nado") != null:
			body.nado.sair(self)

func _process(delta: float) -> void:
	if desenhar:
		_t += delta
		queue_redraw()

func _draw() -> void:
	if not desenhar:
		return
	draw_rect(Rect2(Vector2.ZERO, tamanho), Color(0.12, 0.2, 0.22, 0.72))
	var pts := PackedVector2Array()
	var n := int(tamanho.x / 40.0) + 1
	for i in range(n + 1):
		var x := minf(i * 40.0, tamanho.x)
		pts.append(Vector2(x, sin(_t * 2.0 + x * 0.03) * 3.0))
	draw_polyline(pts, Color(0.75, 0.88, 0.92, 0.6), 3.0)
