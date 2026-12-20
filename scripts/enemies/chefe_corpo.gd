extends Node2D
## Corpo de chefe (Saci, Iara, Mapinguari, Boitata): poses, toque que fere e alvo da bicada. Quem conduz
## e a luta (scripts/objects/luta_chefe.gd). A posicao do no e o chao, entre os pes.
## Arte: assets/art/<pasta>/<nome>_<pose>_placeholder.png, olhando para a esquerda. Poses com ciclo
## ("gira_1", "gira_2") tocam sozinhas quando a pose pedida e so "gira".

signal bicado

var nome := "chefe"
var pasta := ""
var tam := Vector2(64, 118)
var altura_arte := 140.0          # altura da pose_ref na tela
var pose_ref := "parado"
var fps := 12.0
var cor := Color(0.5, 0.4, 0.35)
var passo_quadros := 1              # ciclos longos (<pose>_01..NN, tirados de video): usa 1 a cada N
var flutua := false               # nao alinha os pes (agua, ar)

var pose := "parado"
var olhando := -1.0
var vulneravel := false
var _t := 0.0
var _ciclo := {}
var _tex := {}
var _sprite: Sprite2D
var _toque: Area2D
var _corpo: Node2D

func _ready() -> void:
	if pasta == "":
		pasta = nome
	_sprite = Sprite2D.new()
	add_child(_sprite)
	_toque = Area2D.new()
	_toque.collision_layer = 4
	_toque.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tam
	f.shape = r
	f.position = Vector2(0, -tam.y / 2.0)
	_toque.add_child(f)
	add_child(_toque)
	_toque.body_entered.connect(_tocou)
	_corpo = preload("res://scripts/enemies/alvo_bicada.gd").new()
	_corpo.position = Vector2(0, -tam.y / 2.0)
	_corpo.tamanho = tam
	_corpo.dono = self
	add_child(_corpo)
	ferindo(false)

func ferindo(sim: bool) -> void:
	_toque.set_deferred("monitoring", sim)

## O corpo inteiro some do jogo (escondido nas folhas, debaixo da agua).
func presente(sim: bool) -> void:
	visible = sim
	_corpo.get_child(0).set_deferred("disabled", not sim)
	if not sim:
		ferindo(false)

func pode_levar_bicada() -> bool:
	return vulneravel

func levar_dano(_qtd: int, _de: Vector2) -> void:
	if vulneravel:
		vulneravel = false
		bicado.emit()

func _tocou(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("levar_dano"):
		body.levar_dano(1, global_position, _corpo)

func textura(p: String) -> Texture2D:
	if not _tex.has(p):
		var c := "res://assets/art/%s/%s_%s_placeholder.png" % [pasta, nome, p]
		_tex[p] = load(c) if ResourceLoader.exists(c) else null
	return _tex[p]

## Quantos quadros tem o ciclo da pose (0: pose de um quadro so).
func _quadros_de(p: String) -> int:
	if not _ciclo.has(p):
		var n := 0
		while textura("%s_%d" % [p, n + 1]) != null:
			n += 1
		if n == 0:
			while ResourceLoader.exists(_caminho_video(p, n)):
				n += 1
				_tex["%s_%d" % [p, n]] = load(_caminho_video(p, n - 1))
		_ciclo[p] = n
	return _ciclo[p]

func _caminho_video(p: String, i: int) -> String:
	return "res://assets/art/%s/%s_%02d_placeholder.png" % [pasta, p, 1 + i * passo_quadros]

func _process(delta: float) -> void:
	_t += delta
	var n := _quadros_de(pose)
	_sprite.texture = textura("%s_%d" % [pose, 1 + int(_t * fps) % n]) if n > 0 else textura(pose)
	if _sprite.texture == null:
		_sprite.texture = textura(pose_ref)
	if _sprite.texture != null:
		var ref := textura(pose_ref)
		var esc: float = altura_arte / (ref if ref != null else _sprite.texture).get_height()
		_sprite.scale = Vector2(esc, esc * (1.0 if n > 0 else 1.0 + 0.012 * sin(_t * 2.2)))
		_sprite.flip_h = olhando > 0.0
		_sprite.modulate = Color(1.25, 1.2, 1.0) if vulneravel else Color.WHITE
		if flutua:
			_sprite.position.y = -altura_arte / 2.0
		else:
			Pes.alinhar(_sprite, 0.0)
	queue_redraw()

func _draw() -> void:
	if vulneravel:      # estrelas em volta da cabeca: a hora de bicar
		for i in 3:
			var a := _t * 4.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * tam.x * 0.6, -tam.y - 8.0 + sin(a) * 9.0), 4.0, Color(1, 1, 0.7, 0.9))
	if _sprite.texture == null:      # provisorio
		draw_rect(Rect2(-tam.x / 2.0, -tam.y, tam.x, tam.y), cor)
		draw_circle(Vector2(tam.x * 0.2 * olhando, -tam.y * 0.8), tam.x * 0.14, Color(0.95, 0.9, 0.7))
