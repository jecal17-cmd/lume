extends Node2D
## Onda da mare do soco-boi (pedido do Jean, 20/12): cobre as raizes altas; so quem esta pendurada num
## no fica acima dela. Cresce, atravessa a arena e morre na beira. A posicao e o pe da crista, na agua.

signal pegou

const FRENTE := 170.0       # do alto ate o pe da frente
const COSTAS := 420.0
const QUADROS := [preload("res://assets/art/soco/onda_1_placeholder.png"), preload("res://assets/art/soco/onda_2_placeholder.png"),
	preload("res://assets/art/soco/onda_3_placeholder.png"), preload("res://assets/art/soco/onda_4_placeholder.png")]
const CRISTA := Vector2(400.0, 44.0)      # o alto da onda no recorte
const NIVEL := 404.0                      # a linha da agua parada no recorte
const FPS := 7.0
const AFUNDA := 12.0        # so a espuma nao conta

var altura := 320.0         # da superficie da agua ate a crista
var fundo := 260.0          # quanto de agua ha embaixo
var dir := -1.0
var k := 0.0                # 0 nascendo, 1 inteira
var _t := 0.0
var _ja := false

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

## Altura da onda em x (relativo a ela): frente em pe, costas compridas.
func _alto(x: float) -> float:
	var f := x * dir        # > 0: na frente da crista
	var m := FRENTE if f > 0.0 else COSTAS
	return altura * k * pow(maxf(0.0, cos(clampf(f / m, -1.0, 1.0) * PI / 2.0)), 1.3)

func conferir(lume: Node2D) -> void:
	if _ja or k < 0.5:
		return
	var topo := position.y - _alto(lume.global_position.x - position.x)
	if topo < position.y - 20.0 and lume.global_position.y + 24.0 > topo + AFUNDA:
		_ja = true
		pegou.emit()

func _draw() -> void:
	var tex: Texture2D = QUADROS[int(_t * FPS) % QUADROS.size()]
	var esc := altura / (NIVEL - CRISTA.y)
	var alto := esc * maxf(0.05, k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-dir * esc, alto))      # a arte rola para a esquerda
	draw_texture(tex, Vector2(-CRISTA.x, -NIVEL), Color(0.82, 0.9, 0.92, minf(1.0, k * 2.0)))
	draw_set_transform(Vector2.ZERO)
