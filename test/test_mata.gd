extends Node2D
## Area 4, Mata das Copas (docs/12): bichos novos e a luta do Saci.
## Uso: godot --headless res://test/test_mata.tscn

const CHAO := 600.0

var fails := 0
var player
var bichos := []
var game
var p

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Impacto.ligado = false
	GameState.save_path = "user://lume_save_teste_mata.json"
	GameState.new_game()
	await _bichos()
	await _jogo()
	print("mata falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

func _novo(tipo: String, pos: Vector2, props := {}):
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
	player.light = 5
	player._invuln = 0.0
	player._protegida.clear()
	await _quadros(20)

func _bichos() -> void:
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(8000, 40)
	cs.shape = s
	sb.add_child(cs)
	sb.position = Vector2(2000, CHAO + 20)
	add_child(sb)
	player = load("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	await _quadros(2)

	# louva-a-deus: folha, aviso, bote, recolhe
	await _preparar(400)
	var l = _novo("louva", Vector2(1000, CHAO - 36))
	await _quadros(40)
	ok(l.estado() == "folha" and not l.pode_levar_bicada() and not l.pode_ferir(), "louva parado e folha: nem fere nem leva bicada")
	player.global_position = Vector2(800, CHAO - 42)
	await _quadros(5)
	ok(l.estado() == "aviso" and player.light == 5, "louva avisa antes do bote")
	var x0: float = l.global_position.x
	await _quadros(44)
	ok(l.global_position.x < x0 - 90.0, "o bote avanca (%d)" % (l.global_position.x - x0))
	ok(l.estado() == "recolhe" and l.pode_levar_bicada() and not l.pode_ferir(), "depois do bote ele recolhe: hora de bicar")
	l.levar_dano(1, player.global_position)
	ok(l.hp == 1, "a bicada passa")
	l.atordoar(2.0)
	ok(l.estado() == "mole" and not l.pode_ferir(), "o Assobio o deixa mole")

	# cigarra: treme, voa reto, volta; o Assobio a trava
	await _preparar(700)
	var c = _novo("cigarra", Vector2(1000, CHAO - 180))
	await _quadros(62)
	ok(c.estado() == "treme" and player.light == 5, "cigarra treme antes de voar")
	await _quadros(40)
	ok(c.estado() == "voo", "cigarra voa (%s)" % c.estado())
	player.global_position = Vector2(200, CHAO - 42)
	var t := 0
	while c.estado() != "pousada" and t < 900:
		await _quadros(1)
		t += 1
	ok(c.global_position.distance_to(Vector2(1000, CHAO - 180)) < 4.0, "e volta ao pouso dela")
	c.atordoar(2.0)
	ok(c.estado() == "canta" and not c.pode_ferir(), "Assobio: tenta cantar e trava")

	# cobra-cipo: so ataca quem passa embaixo; o Assobio a enrola
	await _preparar(400)
	var k = _novo("cobra", Vector2(1000, CHAO - 320), {"fio": 260.0})
	await _quadros(50)
	ok(k.estado() == "cipo", "cobra quieta como cipo")
	player.global_position = Vector2(990, CHAO - 42)
	await _quadros(4)
	ok(k.estado() == "aviso" and player.light == 5, "cobra encolhe antes do bote")
	await _quadros(45)
	ok(player.light == 4, "o bote alcanca quem ficou embaixo (luz=%d)" % player.light)
	ok(k.estado() == "cansada", "depois ela pende cansada")
	k.atordoar(2.0)
	await _quadros(60)
	ok(k.estado() == "enrolada" and k.global_position.y < CHAO - 400, "Assobio: sobe e se enrola")
	for b in bichos:
		if is_instance_valid(b):
			b.queue_free()
	player.queue_free()
	sb.queue_free()
	await _quadros(3)

func _por(pos: Vector2) -> void:
	p.gancho.soltar(false)
	p.kill_y = 1e9
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p._last_safe = pos
	p.light = p.max_light
	await _quadros(14)

func _abrir_jogo() -> void:
	get_tree().paused = false
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _quadros(20)
	p = game.player
	p._invuln = 999.0

func _jogo() -> void:
	GameState.data["planar"] = true
	GameState.data["gancho"] = true
	GameState.data["grota_curada"] = true
	GameState.data["area"] = "grota"
	await _abrir_jogo()
	await _por(Vector2(48780, 1390))
	await _quadros(1)
	Input.action_press("move_up")
	await _quadros(4)
	Input.action_release("move_up")
	await _quadros(90)
	ok(GameState.area() == "mata", "a chamine leva a Mata das Copas")
	ok(p.is_on_floor() and p.global_position.x < 900, "chega na Boca das copas (%s)" % p.global_position)

	GameState.set_checkpoint("pouso_c8", Vector2(32300, -130))
	var luta = game.nivel.get_node("SaciLuta")
	await _por(Vector2(34760, -130))
	ok(luta.estado == "fase1" and luta._muros.size() == 2, "a luta comeca ao entrar na arena")
	Engine.time_scale = 4.0
	for fase in ["fase1", "fase2"]:
		for i in 3:
			ok(await _esperar_montes(luta), "%s, ciclo %d: tres montes, um verdadeiro" % [fase, i + 1])
			if i == 0:      # o errado so empurra
				var falso = luta.montes.filter(func(m): return not m.real)[0]
				falso.levar_dano(1, p.global_position)
				await _quadros(2)
				ok(luta.acertos == 0 and luta.estado == fase, "o monte errado nao conta")
			if fase == "fase2":
				p.assobiou.emit()
				ok(luta._revela > 0.0, "o Assobio faz o monte responder")
			luta.montes.filter(func(m): return m.real)[0].levar_dano(1, p.global_position)
			# os montes deste ciclo ainda ficam um instante: espera sumirem, para nao contar os velhos
			var sumir := 0
			while not luta.montes.is_empty() and sumir < 300:
				await _quadros(1)
				sumir += 1
	ok(luta.estado == "final", "seis acertos levam ao final (%s)" % luta.estado)
	var t := 0
	while luta._gorro.y < -120 - 30 and t < 600 or luta._gorro == Vector2.INF and t < 600:
		await _quadros(1)
		t += 1
	await _quadros(90)
	ok(not GameState.data["mata_curada"], "sem o gorro ele espera")
	await _por(Vector2(luta._gorro.x, -130))
	ok(luta._tem_gorro, "a Lume pega o gorro")
	await _por(Vector2(luta._saci.global_position.x - 60.0, -130))
	t = 0
	while not GameState.data["mata_curada"] and t < 3000:
		await _quadros(1)
		t += 1
	ok(GameState.data["mata_curada"], "devolvido o gorro, o vento baixa")
	Engine.time_scale = 1.0
	get_tree().paused = false
	await _quadros(60)
	ok(luta._muros.is_empty(), "a arena abre")

	# morrer zera a luta
	GameState.data["mata_curada"] = false
	game.queue_free()
	await _quadros(3)
	await _abrir_jogo()
	luta = game.nivel.get_node("SaciLuta")
	await _por(Vector2(34760, -130))
	luta.acertos = 2
	p._morrer()
	await _quadros(10)
	ok(luta.estado == "espera" and luta._muros.size() == 1 and luta.montes.is_empty(), "morrer abre a arena e zera a luta")
	await _quadros(130)
	ok(p.global_position.distance_to(Vector2(32300, -130)) < 140, "renasce no Pouso (%s)" % p.global_position)

func _esperar_montes(luta) -> bool:
	var t := 0
	while luta.montes.size() < 3 and t < 2400:
		await _quadros(1)
		t += 1
	if luta.estado == "fase2":
		await _quadros(40)
	return luta.montes.size() == 3 and luta.montes.filter(func(m): return m.real).size() == 1
