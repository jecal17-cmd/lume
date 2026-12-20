extends Area2D
## Vento quente do Sertao (docs/14): rajadas que empurram a Lume enquanto ela esta no ar ou no chao.
## A cinza voando no mesmo sentido avisa antes (0,7 s) e mostra a hora de atravessar.

const AVISO := 0.7

var tamanho := Vector2(800, 600)
var forca := -190.0            # px/s; negativo empurra para a esquerda
var liga := 2.2
var desliga := 2.6
var _t := 0.0
var _lume: CharacterBody2D = null

func _ready() -> void:
	add_to_group("sopros")
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	cs.shape = r
	cs.position = tamanho / 2.0
	add_child(cs)
	z_index = 4
	body_entered.connect(func(b): if b.is_in_group("player"): _lume = b)
	body_exited.connect(func(b): if b == _lume: _lume = null)

## 0 parado, 0..1 avisando, 1 soprando.
func intensidade() -> float:
	var t := fmod(_t, liga + desliga)
	if t < desliga - AVISO:
		return 0.0
	if t < desliga:
		return 0.5 * (t - desliga + AVISO) / AVISO
	return 1.0

func soprando() -> bool:
	return intensidade() >= 1.0

func _physics_process(delta: float) -> void:
	_t += delta
	if soprando() and _lume != null and not _lume.cena:
		_lume.move_and_collide(Vector2(forca * delta, 0))
	queue_redraw()

func _draw() -> void:
	var f := intensidade()
	if f <= 0.0:
		return
	var n := int(tamanho.x * tamanho.y / 26000.0)
	for i in n:
		var y := fmod(i * 97.3, tamanho.y)
		var v := absf(forca) * (3.0 + fmod(i * 0.37, 1.6))
		var x := fmod(i * 211.7 + _t * v, tamanho.x)
		if forca < 0.0:
			x = tamanho.x - x
		y += sin(_t * 2.0 + i) * 12.0
		var c := 50.0 * f * signf(forca)
		draw_line(Vector2(x, y), Vector2(x - c, y + 2.0), Color(0.85, 0.72, 0.6, 0.35 * f), 2.5)
