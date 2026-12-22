extends Area2D
## Agua funda (regra nova da area 2, docs/07): cair nela devolve a Lume ao ultimo chao seguro e
## apaga 1 de luz (o mesmo que cair num vao). Sem cena pintada, desenha uma agua provisoria.
## O retangulo e [x, y, w, h]; y e a superficie. A Lume afunda um pouco antes de voltar.

const AFUNDA := 24.0     # px abaixo da superficie em que a agua pega (pe molhado nao conta)

var tamanho := Vector2(400, 200)
var desenhar := true
## y do mundo a partir do qual a agua e desenhada (acima dele a area de nado vale, mas a pintura da sala vizinha aparece).
var desenho_de_y := -INF
## Para onde a agua devolve a Lume (a mare do soco-boi: a raiz alta). INF: o ultimo chao seguro.
var volta := Vector2.INF
var _t := 0.0
## Mare (Manguezal das mares, docs/13): [y da cheia, y da vazante]. Todas as aguas sobem e descem juntas.
var mare := []
## Com a mare (ou a Iara) mexendo na superficie, o fundo fica neste y.
var base_fixa := INF
var _forma: CollisionShape2D

const MARE_CHEIA := 12.0
const MARE_VAZIA := 9.0
const MARE_VIRA := 3.5

## 1 na cheia, 0 na vazante. Pelos quadros de fisica, para ser igual em todas as aguas.
static func cheia() -> float:
	var ciclo := MARE_CHEIA + MARE_VAZIA + MARE_VIRA * 2.0
	var t := fmod(Engine.get_physics_frames() / float(Engine.physics_ticks_per_second), ciclo)
	if t < MARE_CHEIA:
		return 1.0
	if t < MARE_CHEIA + MARE_VIRA:
		return smoothstep(1.0, 0.0, (t - MARE_CHEIA) / MARE_VIRA)
	if t < MARE_CHEIA + MARE_VIRA + MARE_VAZIA:
		return 0.0
	return smoothstep(0.0, 1.0, (t - MARE_CHEIA - MARE_VIRA - MARE_VAZIA) / MARE_VIRA)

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
	_forma = forma
	if not mare.is_empty():
		base_fixa = position.y + tamanho.y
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

func _physics_process(_delta: float) -> void:
	if base_fixa == INF:
		return
	if not mare.is_empty():
		position.y = lerpf(mare[1], mare[0], cheia())
	tamanho.y = maxf(base_fixa - position.y, AFUNDA + 2.0)
	_forma.shape.size.y = tamanho.y - AFUNDA
	_forma.position.y = AFUNDA + (tamanho.y - AFUNDA) / 2.0

func _process(delta: float) -> void:
	if desenhar:
		_t += delta
		queue_redraw()

func _draw() -> void:
	if not desenhar:
		return
	var topo := maxf(0.0, desenho_de_y - position.y)
	if topo >= tamanho.y:
		return
	draw_rect(Rect2(Vector2(0.0, topo), Vector2(tamanho.x, tamanho.y - topo)), Color(0.12, 0.2, 0.22, 0.72))
	var pts := PackedVector2Array()
	var n := int(tamanho.x / 40.0) + 1
	for i in range(n + 1):
		var x := minf(i * 40.0, tamanho.x)
		pts.append(Vector2(x, topo + sin(_t * 2.0 + x * 0.03) * 3.0))
	draw_polyline(pts, Color(0.75, 0.88, 0.92, 0.6), 3.0)
