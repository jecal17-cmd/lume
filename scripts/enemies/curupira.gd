extends Node2D
## O Curupira, guardiao da Grota (docs/11): pes virados para tras. So o corpo, as poses e a colisao;
## quem conduz a luta e scripts/objects/curupira_luta.gd. Nao morre: ele se engana sobre a Lume.
## A posicao do no e o chao, entre os pes.

signal bicado

const TAM := Vector2(64, 118)
const POSES := ["parado", "corre_1", "corre_2", "corre_3", "corre_4", "tonto", "assobia", "calmo"]

var pose := "parado"
var olhando := -1.0
var vulneravel := false
var acertou_lume := false
var _t := 0.0
var _tex := {}
var _sprite: Sprite2D
var _toque: Area2D
var _forma: CollisionShape2D
var _corpo: Node2D

func _ready() -> void:
	_sprite = Sprite2D.new()
	add_child(_sprite)
	for p in POSES:
		var c := "res://assets/art/curupira/curupira_%s_placeholder.png" % p
		if ResourceLoader.exists(c):
			_tex[p] = load(c)
	_toque = Area2D.new()
	_toque.collision_layer = 4
	_toque.collision_mask = 2
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = TAM
	_forma.shape = r
	_forma.position = Vector2(0, -TAM.y / 2.0)
	_toque.add_child(_forma)
	add_child(_toque)
	_toque.body_entered.connect(_tocou)
	_corpo = preload("res://scripts/enemies/alvo_bicada.gd").new()
	_corpo.position = Vector2(0, -TAM.y / 2.0)
	_corpo.tamanho = TAM
	_corpo.dono = self
	add_child(_corpo)
	ferindo(false)

func ferindo(sim: bool) -> void:
	_toque.set_deferred("monitoring", sim)

func pode_levar_bicada() -> bool:
	return vulneravel

func levar_dano(_qtd: int, _de: Vector2) -> void:
	if vulneravel:
		vulneravel = false
		bicado.emit()

func _tocou(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("levar_dano"):
		acertou_lume = body.levar_dano(1, global_position, _corpo) or acertou_lume

func _process(delta: float) -> void:
	_t += delta
	var p := pose
	if pose == "corre":
		p = "corre_%d" % (1 + int(_t * 12.0) % 4)
	_sprite.texture = _tex.get(p)
	if _sprite.texture != null:
		var esc: float = 132.0 / _tex["parado"].get_height() if _tex.has("parado") else 1.0
		_sprite.scale = Vector2(esc, esc * (1.0 + (0.012 * sin(_t * 2.2) if pose != "corre" else 0.0)))
		_sprite.flip_h = olhando > 0.0      # a arte olha para a esquerda
		_sprite.modulate = Color(1.25, 1.2, 1.0) if vulneravel else Color.WHITE
		Pes.alinhar(_sprite, 0.0)
	queue_redraw()

func _draw() -> void:
	if vulneravel:      # estrelas em volta da cabeca: a hora de bicar
		for i in 3:
			var a := _t * 4.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 38.0, -TAM.y - 8.0 + sin(a) * 9.0), 4.0, Color(1, 1, 0.7, 0.9))
	if _sprite.texture != null:
		return
	# provisorio: corpo, cabelo de fogo e os pes para tras
	draw_rect(Rect2(-20, -92, 40, 70), Color(0.35, 0.45, 0.3))
	draw_circle(Vector2(0, -100), 20.0, Color(0.55, 0.36, 0.24))
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -108), Vector2(0, -150), Vector2(20, -108)]), Color(0.75, 0.35, 0.15))
	for lado in [-10.0, 10.0]:
		draw_line(Vector2(lado, -22), Vector2(lado, 0), Color(0.55, 0.36, 0.24), 8.0)
		draw_line(Vector2(lado, -3), Vector2(lado - 18.0 * olhando, -3), Color(0.55, 0.36, 0.24), 6.0)
