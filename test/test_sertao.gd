extends Node2D
## Area 6, Sertao de Brasa (docs/14): Brasa, teias e espinhos, vento quente, bichos e o Mapinguari.
## Uso: godot --headless res://test/test_sertao.tscn

var fails := 0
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
	GameState.save_path = "user://lume_save_teste_sertao.json"
	GameState.new_game()
	for f in ["planar", "gancho", "mergulho", "grota_curada", "mata_curada", "mares_curada"]:
		GameState.data[f] = true
	GameState.data["area"] = "mares"
	await _abrir_jogo()
	await _chegada()
	await _brasa()
	await _vento()
	await _bichos()
	Engine.time_scale = 3.0
	await _mapinguari()
	print("sertao falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

func _abrir_jogo() -> void:
	get_tree().paused = false
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _quadros(20)
	p = game.player
	p._invuln = 999.0

func _por(pos: Vector2, espera := 14) -> void:
	p.gancho.soltar(false)
	p.kill_y = 1e9
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p._last_safe = pos
	p.light = p.max_light
	await _quadros(espera)

func _bicho(nome: String, perto: Vector2):
	var melhor = null
	for b in get_tree().get_nodes_in_group("inimigos"):
		if b.get("nome") == nome and not b._dying and (melhor == null or b.global_position.distance_to(perto) < melhor.global_position.distance_to(perto)):
			melhor = b
	return melhor

func _chegada() -> void:
	await _por(Vector2(34250, 1590))
	Input.action_press("move_up")
	await _quadros(4)
	Input.action_release("move_up")
	await _quadros(90)
	ok(GameState.area() == "sertao", "o rio que seca leva ao Sertao de Brasa")
	ok(p.is_on_floor() and p.global_position.x < 600, "chega no Rio seco (%s)" % p.global_position)

func _brasa() -> void:
	ok(not p.brasa.acesa() and not p.can_brasa, "chega sem a Brasa")
	await _por(Vector2(10600, 930), 30)
	var t := 0
	while not GameState.data["brasa"] and t < 900:
		await _quadros(1)
		t += 1
	ok(GameState.data["brasa"] and p.can_brasa, "a Brasa-mestra da a Brasa")
	get_tree().paused = false
	await _quadros(30)
	get_tree().paused = false
	await _por(Vector2(12640, 940))
	ok(not GameState.data["segredos"].has("teia_s3"), "a teia fecha a saida")
	ok(p.brasa.acender() and p.light == p.max_light - 1, "a Brasa gasta 1 de luz")
	await _quadros(30)
	ok(GameState.data["segredos"].has("teia_s3"), "a teia queima e fica aberta")

func _vento() -> void:
	var s = null
	for v in get_tree().get_nodes_in_group("sopros"):
		if v.global_position.x < 16000:
			s = v
	await _por(Vector2(15900, -130))
	var t := 0
	while not s.soprando() and t < 600:
		await _quadros(1)
		t += 1
	var x0: float = p.global_position.x
	await _quadros(30)
	ok(p.global_position.x < x0 - 50.0, "a rajada empurra (%d)" % (p.global_position.x - x0))
	while s.intensidade() > 0.0:
		await _quadros(1)
	await _por(Vector2(15900, -130))
	x0 = p.global_position.x
	await _quadros(20)
	ok(absf(p.global_position.x - x0) < 2.0, "entre as rajadas o ar para")

func _bichos() -> void:
	# escorpiao: aviso, ferroada, preso
	var e = _bicho("escorpiao", Vector2(8700, 950))
	e.global_position = Vector2(8700, 950)
	p._invuln = 0.0
	p._protegida.clear()
	e._mudar("anda")
	e._dir = -1.0
	await _por(Vector2(8610, 940), 2)
	var viu := {}
	for i in 120:
		await _quadros(1)
		viu[e.estado()] = true
		if e.estado() == "crava":
			break
	ok(viu.has("aviso") and e.estado() == "crava", "escorpiao avisa e crava")
	ok(p.light == p.max_light - 1, "a ferroada alcanca quem ficou (luz %d)" % p.light)
	ok(e.pode_levar_bicada() and not e.pode_ferir(), "ferrao preso: hora de bicar")
	e._mudar("anda")
	e._dir = signf(p.global_position.x - e.global_position.x)
	ok(not e.pode_levar_bicada(), "de frente as pincas aparam")
	e._dir = -e._dir
	ok(e.pode_levar_bicada(), "por tras pega")
	e.atordoar(2.0)
	ok(e.estado() == "trava", "Assobio trava a cauda")
	p._invuln = 999.0

	# calango: pedra de frente, corre de costas
	var c = _bicho("calango", Vector2(31300, 960))
	await _por(Vector2(30900, 940), 4)
	p.facing = 1
	await _quadros(60)
	ok(c.estado() == "pedra" and not c.pode_levar_bicada(), "de frente o calango e pedra")
	p.facing = -1
	await _quadros(20)
	ok(c.estado() == "corre" and c.pode_levar_bicada(), "de costas ele corre")
	p.facing = 1
	await _quadros(10)
	ok(c.estado() == "corre", "virar o pega correndo")
	await _quadros(20)
	ok(c.estado() == "pedra", "e logo ele endurece")
	c.atordoar(2.0)
	ok(c.estado() == "foge" and not c.pode_ferir(), "Assobio: foge sem ferir")

	# traca: acorda com a luz, o Assobio derruba, a Brasa desfaz
	var t = _bicho("traca", Vector2(28900, 420))
	await _por(Vector2(28900, 700), 30)
	ok(t.estado() == "voa", "a traca acorda com a lamparina")
	t.atordoar(2.0)
	ok(t.estado() == "cai" and not t.pode_ferir(), "Assobio: ela fecha as asas e cai")
	t.global_position = p.global_position + Vector2(90, 0)
	p.brasa.acender()
	await _quadros(3)
	ok(not is_instance_valid(t) or t._dying, "perto da Brasa ela vira faisca")
	p.brasa.apagar()

func _mapinguari() -> void:
	GameState.set_checkpoint("pouso_s8", Vector2(32200, 930))
	var luta = game.nivel.get_node("MapinguariLuta")
	await _por(Vector2(34620, 940))
	ok(luta.estado == "fase1" and luta._muros.size() == 2, "a luta comeca ao entrar na clareira")
	ok(await _soco(luta), "ele soca o chao e o punho prende")
	ok(luta._ondas.size() == 2, "o soco solta duas ondas")
	ok(not luta._map.vulneravel, "coberto de espinhos a bicada resvala")
	await _queimar(luta)
	ok(not luta.coberto, "a Brasa queima os espinhos dele")
	await _bicar(luta, 4)
	ok(luta.estado == "fase2" and luta.coberto, "quatro bicadas: fase 2, e os espinhos voltam (%s)" % luta.estado)
	var t := 0
	while not luta._puxando and t < 1800:
		p.light = p.max_light
		await _quadros(1)
		t += 1
	await _por(Vector2(luta._map.global_position.x - 500.0, 940), 1)
	var x0: float = p.global_position.x
	await _quadros(30)
	ok(p.global_position.x > x0 + 40.0, "a boca da barriga puxa (%d)" % (p.global_position.x - x0))
	await _por(Vector2(34420, 940), 1)
	await _queimar(luta)
	await _bicar(luta, 3)
	ok(luta.coberto and luta.acertos == 3, "no terceiro acerto os espinhos voltam")
	await _queimar(luta)
	await _bicar(luta, 2)
	ok(luta.estado == "final", "mais duas: final (%s)" % luta.estado)
	await _quadros(120)
	ok(not GameState.data["sertao_curado"], "ele treme e espera")
	await _por(luta._map.global_position + Vector2(-100, -40))
	p.brasa.apagar()
	ok(p.brasa.acender(), "a Lume acende a Brasa perto dele")
	t = 0
	while not GameState.data["sertao_curado"] and t < 1800:
		await _quadros(1)
		t += 1
	ok(GameState.data["sertao_curado"], "a brasa do peito volta")
	get_tree().paused = false
	await _quadros(60)
	ok(luta._muros.is_empty(), "a clareira abre")

	GameState.data["sertao_curado"] = false
	game.queue_free()
	await _quadros(3)
	await _abrir_jogo()
	luta = game.nivel.get_node("MapinguariLuta")
	await _por(Vector2(34620, 940))
	luta.coberto = false
	p._morrer()
	await _quadros(10)
	ok(luta.estado == "espera" and luta.coberto and luta._muros.size() == 1, "morrer zera a luta")
	await _quadros(130)
	ok(p.global_position.distance_to(Vector2(32200, 930)) < 140, "renasce no Pouso (%s)" % p.global_position)

func _soco(luta) -> bool:
	var t := 0
	while luta._map.pose != "soca" and t < 2400:
		p.light = p.max_light
		await _quadros(1)
		t += 1
	await _quadros(3)
	return luta._map.pose == "soca"

func _queimar(luta) -> void:
	p.brasa.apagar()
	p.light = p.max_light
	p.global_position = luta._map.global_position + Vector2(-120, -40)
	p.brasa.acender()
	await _quadros(3)
	p.brasa.apagar()

func _bicar(luta, n: int) -> void:
	var feitos := 0
	var t := 0
	while feitos < n and t < 6000:
		p.light = p.max_light
		if luta._map.vulneravel:
			luta._map.levar_dano(1, p.global_position)
			feitos += 1
		await _quadros(1)
		t += 1
	await _quadros(3)
