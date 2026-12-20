extends Node2D
## Brasa (Sertao de Brasa, docs/12): a lamparina vira fogo por alguns segundos e queima o que esta
## perto (grupo "queima": espinhos e teias). Cada uso apaga 1 de luz, que so volta bem depois:
## o custo se ve na lamparina e ninguem o explica. Com 1 de luz ela nao acende.

const DURA := 3.0
const RAIO := 110.0
const CUSTO := 1
const VOLTA := 10.0             # s ate a luz gasta voltar

var _t := 0.0
var _relogio := 0.0

@onready var lume: CharacterBody2D = get_parent()

func _ready() -> void:
	z_index = 3

func acesa() -> bool:
	return _t > 0.0

func acender() -> bool:
	if acesa() or not lume.gastar_luz(CUSTO, VOLTA):
		return false
	_t = DURA
	Sons.tocar(lume, "brasa", -3.0)
	Impacto.faiscas(lume.get_parent(), lume.global_position, Color(1.0, 0.6, 0.2), 14, 220.0)
	return true

func apagar() -> void:
	_t = 0.0
	queue_redraw()

func atualizar(delta: float) -> void:
	if not acesa():
		return
	_t -= delta
	_relogio += delta
	for n in get_tree().get_nodes_in_group("queima"):
		if n is Node2D and n.has_method("queimar") and _distancia(n) <= RAIO:
			n.queimar()
	queue_redraw()

## Ate a borda do objeto, quando ele diz o tamanho; senao, ate o centro.
func _distancia(n: Node2D) -> float:
	var p := lume.global_position
	if n.has_method("area_queima"):
		var r: Rect2 = n.area_queima()
		return p.distance_to(p.clamp(r.position, r.end))
	return p.distance_to(n.global_position)

func _draw() -> void:
	if not acesa():
		return
	var fim := clampf(_t / 0.5, 0.0, 1.0)
	for i in 10:
		var a := TAU * i / 10.0 + _relogio * 2.2
		var r := 34.0 + 10.0 * sin(_relogio * 9.0 + i * 1.7)
		var c := Vector2(cos(a) * r, sin(a) * r * 0.8 - 8.0)
		draw_circle(c, 9.0 + 4.0 * sin(_relogio * 12.0 + i), Color(1.0, 0.45, 0.1, 0.35 * fim))
		draw_circle(c, 4.5, Color(1.0, 0.85, 0.4, 0.8 * fim))
	draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 40, Color(1.0, 0.55, 0.2, 0.14 * fim), 4.0)
