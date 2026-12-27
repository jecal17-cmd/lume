extends Node2D
## Corpo de chefe (Saci, Iara, Mapinguari, Boitata): poses, toque que fere e alvo da bicada. Quem conduz
## e a luta (scripts/objects/luta_chefe.gd). A posicao do no e o chao, entre os pes.
## Arte: assets/art/<pasta>/<nome>_<pose>_placeholder.png, olhando para a esquerda. Poses com ciclo
## ("gira_1", "gira_2") tocam sozinhas quando a pose pedida e so "gira", no ritmo de `ritmo`; as de `uma_vez`
## param no ultimo quadro.

signal bicado

var nome := "chefe"
var pasta := ""
var tam := Vector2(64, 118)
var altura_arte := 140.0          # altura da pose_ref na tela
var pose_ref := "parado"
var fps := 12.0
var ritmo := {}                    # quadros por segundo de cada pose (o resto usa fps)
var uma_vez: Array = []
var cor := Color(0.5, 0.4, 0.35)
var passo_quadros := 1              # ciclos longos (<pose>_01..NN, tirados de video): usa 1 a cada N
var flutua := false               # nao alinha os pes (agua, ar)

var pose := "parado"
var olhando := -1.0
var vulneravel := false
var _t := 0.0
var _x_ant := INF            # para medir quanto o corpo andou (balanco no ritmo do passo)
var _fase_passo := 0.0
var _t_pose := 0.0
var _pose_antes := ""
var _ciclo := {}
var _tex := {}
var _sprite: Sprite2D
var _toque: Area2D
var _corpo: Node2D
var _formas: Array = []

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
	_formas = [f]
	add_child(_toque)
	_toque.body_entered.connect(_tocou)
	_corpo = preload("res://scripts/enemies/alvo_bicada.gd").new()
	_corpo.position = Vector2(0, -tam.y / 2.0)
	_corpo.tamanho = tam
	_corpo.dono = self
	add_child(_corpo)
	ferindo(false)

## Caixa do toque (deitada quando ele nada, baixa quando corre).
func medir(t: Vector2) -> void:
	(_formas[0].shape as RectangleShape2D).size = t
	_formas[0].position = Vector2(0, -t.y / 2.0)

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

func _ref() -> Texture2D:
	var t := textura(pose_ref)
	return t if t != null else textura(pose_ref + "_1")

func _process(delta: float) -> void:
	_t += delta
	_t_pose = _t_pose + delta if pose == _pose_antes else 0.0
	_pose_antes = pose
	var n := _quadros_de(pose)
	if n > 0:
		var q := int(_t_pose * float(ritmo.get(pose, fps)))
		_sprite.texture = textura("%s_%d" % [pose, 1 + (mini(q, n - 1) if pose in uma_vez else q % n)])
	else:
		_sprite.texture = textura(pose)
	if _sprite.texture == null:
		_sprite.texture = _ref()
	if _sprite.texture != null:
		var ref := _ref()
		var esc: float = altura_arte / (ref if ref != null else _sprite.texture).get_height()
		_sprite.scale = Vector2(esc, esc) * _balanco(delta)
		_sprite.flip_h = olhando > 0.0
		_sprite.modulate = Color(1.25, 1.2, 1.0) if vulneravel else Color.WHITE
		if flutua:
			_sprite.position.y = -altura_arte / 2.0
		else:
			Pes.alinhar(_sprite, 0.0)
	queue_redraw()

## Movimento continuo por cima das poses (regra de todos os personagens, docs/01): respira sempre
## e, quando o corpo anda, balanca no ritmo do passo (fase pela distancia, para o pe nao patinar).
func _balanco(delta: float) -> Vector2:
	var dx := 0.0 if _x_ant == INF else absf(global_position.x - _x_ant)
	_x_ant = global_position.x
	var k := 1.0 + 0.018 * sin(_t * 2.2)
	if dx > 0.4 and delta > 0.0:
		_fase_passo += dx / (altura_arte * 0.3)
		k = 1.0 + 0.03 * absf(sin(_fase_passo * PI))
	return Vector2(2.0 - k, k)

func _draw() -> void:
	if vulneravel:      # estrelas em volta da cabeca: a hora de bicar
		for i in 3:
			var a := _t * 4.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * tam.x * 0.55, -altura_arte - 4.0 + sin(a) * altura_arte * 0.055), altura_arte * 0.028, Color(1, 1, 0.7, 0.95))
	if _sprite.texture == null:      # provisorio
		draw_rect(Rect2(-tam.x / 2.0, -tam.y, tam.x, tam.y), cor)
		draw_circle(Vector2(tam.x * 0.2 * olhando, -tam.y * 0.8), tam.x * 0.14, Color(0.95, 0.9, 0.7))
