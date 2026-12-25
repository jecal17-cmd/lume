extends "res://scripts/enemies/bicho.gd"
## Maruim (docs/07): nuvem de mosquitinhos perto de agua parada, lenta, que segue a Lume.
## O contato apaga 1 de luz a cada 1,5 s. A bicada espalha a nuvem por 1 s; o Assobio, por 3 s.
## Nao morre. Nao sai de perto da agua (raio em volta do lugar do layout).

const VEL := 70.0
const RAIO := 520.0           # ate onde segue a Lume, a partir de casa
const VE := 600.0
const PICADA := 1.5
const ESPALHA_BICADA := 1.0
const ESPALHA_ASSOBIO := 3.0
const N := 26

var _casa := Vector2.ZERO
var _espalhada := 0.0
var _picada := 0.0
var _t := 0.0
var _pontos := []
var _olha := 1.0             # +1 olha para a direita
var _caca := false           # esta indo atras da Lume

func _init() -> void:
	vida_corpo = false      # tem movimento proprio por cima das poses
	nome = "maruim"
	pose_ref = "voo_1"
	tamanho = Vector2(90, 70)
	cor = Color(0.2, 0.2, 0.18)
	hp = 999

func _iniciar() -> void:
	_casa = global_position
	collision_mask = 0          # nuvem: atravessa tudo
	hitbox.body_entered.disconnect(_tocou)
	for i in N:
		_pontos.append(Vector2(randf_range(-1, 1), randf_range(-1, 1)))
	sprite.visible = false

func _mover(delta: float) -> void:
	_t += delta
	_picada = maxf(0.0, _picada - delta)
	if _espalhada > 0.0:
		_espalhada -= delta
	var p := _jogador()
	var alvo := _casa
	if p != null and p.global_position.distance_to(_casa) < RAIO + VE * 0.3 \
			and p.global_position.distance_to(global_position) < VE:
		alvo = p.global_position + Vector2(0, -20)
	if alvo.distance_to(_casa) > RAIO:
		alvo = _casa + (alvo - _casa).limit_length(RAIO)
	_caca = alvo != _casa
	if absf(alvo.x - global_position.x) > 8.0:
		_olha = signf(alvo.x - global_position.x)
	global_position = global_position.move_toward(alvo, VEL * delta)
	# pica enquanto encosta (a regra do "quem alcanca primeiro" vale aqui tambem)
	if _espalhada <= 0.0 and _picada <= 0.0 and p != null and hitbox.overlaps_body(p):
		if p.has_method("levar_dano") and p.levar_dano(1, global_position, self):
			_picada = PICADA
	queue_redraw()

func espalhada() -> bool:
	return _espalhada > 0.0

func levar_dano(_qtd: int, _de: Vector2) -> void:
	_espalhar(ESPALHA_BICADA)

func pode_levar_bicada() -> bool:
	return _espalhada <= 0.0

func _ao_assobio(_s: float) -> void:
	_espalhar(ESPALHA_ASSOBIO)

func _espalhar(s: float) -> void:
	_espalhada = maxf(_espalhada, s)

func _mostrar(_p: String) -> void:
	queue_redraw()

func _draw() -> void:
	var abre := 1.0 + 3.0 * clampf(_espalhada, 0.0, 1.0)
	var a := 0.95 if _espalhada <= 0.0 else 0.45
	var picou := _picada > PICADA - 0.5
	for i in _pontos.size():
		var b: Vector2 = _pontos[i]
		var off := Vector2(sin(_t * 7.0 + i), cos(_t * 6.0 + i * 1.7)) * 6.0
		var pos := Vector2(b.x * tamanho.x / 2.0, b.y * tamanho.y / 2.0) * abre + off
		# cada mosquito bate as asas na sua fase; olha para onde a nuvem anda
		var pose_i := "voo_%d" % (1 + int(_t * 16.0 + i * 1.7) % 6)
		if _espalhada > 0.0:
			pose_i = "susto"
		elif picou and i % 3 == 0:
			pose_i = "picando"
		elif _caca and i % 4 == 0:
			pose_i = "mergulho"
		elif i % 5 == 0:
			pose_i = "voo_cima" if sin(_t * 2.0 + i) > 0.0 else "voo_baixo"
		var tex := _textura(pose_i)
		if tex == null:
			draw_circle(pos, 2.2, Color(cor, a))
			continue
		var larg := 24.0 if i % 3 != 0 else 19.0         # uns mais longe (menores)
		var alt := larg * tex.get_height() / tex.get_width()
		var dir := _olha if (i % 7 != 0) else -_olha
		draw_set_transform(pos, sin(_t * 3.0 + i) * 0.15, Vector2(dir, 1.0))
		draw_texture_rect(tex, Rect2(-larg / 2.0, -alt / 2.0, larg, alt), false, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)
