extends Node2D
## Regra do dano (docs/01): quem alcanca primeiro leva a vantagem.
## Uso: godot --headless res://test/test_dano.tscn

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

func _ready() -> void:
	GameState.data["planar"] = false
	var chao := StaticBody2D.new()
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(4000, 40)
	forma.shape = r
	chao.add_child(forma)
	chao.position = Vector2(0, CHAO + 20)
	add_child(chao)
	player = load("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	await _quadros(2)

	# A. a bicada alcanca primeiro: o bicho leva o dano e o contato dele nao fere
	await _preparar()
	var b = _besouro(70.0, -1.0)
	await _quadros(1)
	player._atacar()
	await _quadros(60)
	ok(b.hp == 1, "A: besouro bicado de frente perdeu 1 de vida (hp=%d)" % b.hp)
	ok(player.light == 5, "A: Lume bicou primeiro e nao perdeu luz (luz=%d)" % player.light)
	ok(b.global_position.x > player.global_position.x + 40.0, "A: besouro recuou de verdade")

	# B. mesmo quadro: o bico sai e o bicho encosta juntos, a bicada ganha
	await _preparar()
	player._atacar()
	b = _besouro(36.0, -1.0)
	await _quadros(40)
	ok(b.hp == 1, "B: empate no mesmo quadro, o besouro levou a bicada (hp=%d)" % b.hp)
	ok(player.light == 5, "B: empate no mesmo quadro, a Lume nao perdeu luz (luz=%d)" % player.light)

	# C. o bicho encosta primeiro (sem bicada): a Lume perde 1
	await _preparar()
	b = _besouro(36.0, -1.0)
	await _quadros(10)
	ok(player.light == 4, "C: besouro encostou primeiro, a Lume perdeu 1 (luz=%d)" % player.light)
	ok(player.attack_shape.disabled, "C: bico fechado depois de ser tocada")

	# D. bicou um, outro encosta pelas costas: esse outro fere
	await _preparar()
	b = _besouro(70.0, -1.0)
	await _quadros(1)
	player._atacar()
	await _quadros(4)
	var c = _besouro(-36.0, 1.0)
	await _quadros(30)
	ok(b.hp == 1, "D: o da frente levou a bicada")
	ok(player.light == 4, "D: o de tras encostou e tirou 1 (luz=%d)" % player.light)

	# E. morcego mergulhando no quadro da bicada leva o dano e nao fere
	await _preparar()
	var m = load("res://scenes/enemies/bat.tscn").instantiate()
	add_child(m)
	m.global_position = player.global_position + Vector2(34, -10)
	bichos.append(m)
	m.estado = "mergulho"
	m._p0 = m.global_position; m._p1 = m.global_position; m._p2 = m.global_position
	player._atacar()
	await _quadros(30)
	ok(m.hp == 1, "E: morcego no mergulho levou a bicada (hp=%d)" % m.hp)
	ok(player.light == 5, "E: morcego bicado nao feriu a Lume (luz=%d)" % player.light)

	print("TEST_DANO falhas=", fails)
	get_tree().quit(fails)

func _preparar() -> void:
	for x in bichos:
		if is_instance_valid(x):
			x.queue_free()
	bichos.clear()
	player.global_position = Vector2(1000, CHAO - 42)
	player.velocity = Vector2.ZERO
	player.facing = 1
	player.light = 5
	player._invuln = 0.0
	player._attack_cd = 0.0
	player._protegida.clear()
	player.attack_shape.disabled = true
	await _quadros(20)
	# os bichos do caso anterior so somem no fim do quadro: a luz e a protecao voltam
	# depois da espera, para cada caso comecar com a Lume inteira
	player.light = 5
	player._invuln = 0.0
	player._protegida.clear()

func _besouro(dx: float, dir: float):
	var b = load("res://scenes/enemies/beetle.tscn").instantiate()
	b.patrol_left = -2000.0
	b.patrol_right = 2000.0
	add_child(b)
	b.global_position = Vector2(player.global_position.x + dx, CHAO - 14)
	b._start_x = b.global_position.x
	b._dir = dir
	bichos.append(b)
	return b

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
