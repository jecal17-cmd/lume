extends Node2D
## Bichos novos do Mangue Calado (docs/07): chama-mare, baiacu, maruim.
## Uso: godot --headless res://test/test_bichos_mangue.tscn

const CHAO := 600.0

var player
var fails := 0
var bichos := []

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _bloco(r: Rect2) -> void:
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	cs.shape = s
	sb.add_child(cs)
	sb.position = r.get_center()
	add_child(sb)

func _ready() -> void:
	Impacto.ligado = false
	GameState.data["planar"] = false
	GameState.data["gancho"] = false
	_bloco(Rect2(-2000, CHAO, 8000, 40))
	player = load("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	await _quadros(2)

	# chama-mare: escudo de frente, bicada por tras passa
	await _preparar(800)
	var c = _novo("chama_mare", Vector2(1000, CHAO - 15), {"patrol_left": 0.0, "patrol_right": 0.0})
	await _quadros(10)
	player.global_position = Vector2(930, CHAO - 42)
	await _quadros(10)
	ok(c.escudo(), "chama-mare ergue a garra com a Lume na frente")
	player._invuln = 2.0
	player._atacar()
	await _quadros(15)
	ok(c.hp == 2, "bicada de frente nao passa pela garra (hp=%d)" % c.hp)
	# pula por cima: atras dele, a bicada passa antes que ele se vire
	player.global_position = Vector2(1060, CHAO - 42)
	player.facing = -1
	player._attack_cd = 0.0
	player._invuln = 2.0
	await _quadros(4)
	ok(not c.escudo(), "por tras ele nao se protege")
	player._atacar()
	await _quadros(15)
	ok(c.hp == 1, "bicada por tras passa (hp=%d)" % c.hp)
	await _quadros(80)
	ok(c.escudo(), "depois de um tempo ele se vira")
	# Assobio: toca vira degrau
	c.atordoar(2.0)
	await _quadros(5)
	ok(c.na_toca() and not c.pode_ferir(), "Assobio: entra na toca e nao fere")
	player._invuln = 0.0
	player.light = 5
	player.global_position = Vector2(1000, CHAO - 120)
	player.velocity = Vector2.ZERO
	await _quadros(30)
	ok(player.is_on_floor() and player.global_position.y < CHAO - 26.0 - 15.0 and player.light == 5, "a toca e um degrau baixo (y=%d)" % player.global_position.y)
	await _quadros(130)
	ok(not c.na_toca(), "sai da toca depois de 2 s")
	# toca pintada por sala: com arte da sala o caranguejo (mesmo desenho) afunda no buraco e some
	c.sala = "m2"
	c._tem_arte = -1
	player.global_position = Vector2(300, CHAO - 42)
	c.atordoar(2.0)
	await _quadros(8)
	ok(c.na_toca() and c._cr != null and c._cr.visible, "buraco da sala: o caranguejo esta afundando")
	await _quadros(50)
	ok(not c._cr.visible, "buraco da sala: o caranguejo sumiu dentro dele")
	await _quadros(110)
	ok(not c.na_toca() and not c._cr.visible, "buraco da sala: ele saiu e o buraco acabou")
	# o buraco fica no chao; longe dele, o caranguejo corre ate la antes de afundar
	ok(c._buraco != null and is_equal_approx(c._buraco.global_position.x, c._x0), "o buraco da sala fica no lugar de origem")
	c.global_position.x += 90.0
	await _quadros(2)
	c.atordoar(2.0)
	await _quadros(6)
	ok(not c.na_toca(), "Assobio longe do buraco: ele corre primeiro")
	await _quadros(40)
	ok(c.na_toca() and is_equal_approx(c.global_position.x, c._x0), "chegou ao buraco e entrou nele")
	await _quadros(140)
	ok(not c.na_toca(), "saiu do buraco")
	# sala sem arte cai na toca padrao
	c.sala = "sala_sem_arte"
	ok(c._textura("toca") != null, "toca sem arte da sala usa a padrao")

	# baiacu: incha perto, quica a Lume; nao fere nem leva bicada
	await _preparar(200)
	var b = _novo("baiacu", Vector2(700, CHAO - 10), {})
	await _quadros(10)
	ok(not b.inchado(), "baiacu murcho com a Lume longe")
	player.global_position = Vector2(560, CHAO - 42)
	await _quadros(5)
	ok(b.inchado(), "baiacu incha com a Lume perto")
	player.global_position = Vector2(700, CHAO - 200)
	player.velocity = Vector2(0, 300)
	var menor := 0.0
	for i in 30:
		await _quadros(1)
		menor = minf(menor, player.velocity.y)
	ok(menor < -800.0, "pisar no baiacu inchado joga para cima (vy=%d)" % menor)
	ok(player.light == 5, "baiacu nao fere")
	player._attack_cd = 0.0
	player._atacar()
	await _quadros(5)
	ok(b.hp == 999 and is_instance_valid(b), "baiacu nao leva bicada")
	await _quadros(200)
	ok(not b.inchado(), "murcha depois de 3 s")
	b.atordoar(2.0)
	ok(b.inchado(), "Assobio: incha na hora")

	# maruim: segue, apaga 1 de luz a cada 1,5 s; bicada espalha 1 s, Assobio 3 s; nao morre
	await _preparar(1500)
	var m = _novo("maruim", Vector2(1700, CHAO - 80), {})
	await _quadros(10)
	var x0: float = m.global_position.x
	await _quadros(60)
	ok(m.global_position.x < x0 - 30.0, "maruim segue a Lume")
	player.global_position = m.global_position + Vector2(0, 30)
	await _quadros(10)
	var luz1: int = player.light
	ok(luz1 == 4, "contato apaga 1 de luz (%d)" % luz1)
	await _quadros(40)
	ok(player.light == luz1, "nao apaga de novo antes de 1,5 s")
	m.levar_dano(1, player.global_position)
	ok(m.espalhada(), "bicada espalha a nuvem")
	await _quadros(75)
	ok(not m.espalhada(), "volta depois de 1 s")
	m.atordoar(2.0)
	await _quadros(150)
	ok(m.espalhada(), "Assobio espalha por mais tempo")
	await _quadros(50)
	ok(not m.espalhada() and is_instance_valid(m) and m.is_in_group("inimigos"), "maruim nao morre")

	print("TEST_BICHOS_MANGUE falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

func _novo(tipo: String, pos: Vector2, props: Dictionary):
	var n = load("res://scripts/enemies/%s.gd" % tipo).new()
	n.position = pos
	for k in props:
		n.set(k, props[k])
	add_child(n)
	bichos.append(n)
	return n

func _preparar(x: float) -> void:
	for b in bichos:
		if is_instance_valid(b):
			b.queue_free()
	bichos.clear()
	player.global_position = Vector2(x, CHAO - 42)
	player.velocity = Vector2.ZERO
	player.facing = 1
	player.light = 5
	player._invuln = 0.0
	player._attack_cd = 0.0
	player._protegida.clear()
	player.attack_shape.disabled = true
	await _quadros(20)

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
