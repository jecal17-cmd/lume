extends Node2D
## Area 5, Manguezal das mares (docs/13): mare, bolhas, bichos d'agua e a luta da Iara.
## Uso: godot --headless res://test/test_mares.tscn

const Agua := preload("res://scripts/objects/agua_funda.gd")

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
	GameState.save_path = "user://lume_save_teste_mares.json"
	GameState.new_game()
	for f in ["planar", "gancho", "grota_curada", "mata_curada"]:
		GameState.data[f] = true
	GameState.data["area"] = "mata"
	await _abrir_jogo()
	await _chegada()
	await _mestra()
	await _bolhas()
	await _bichos()
	await _mare()
	await _iara()
	print("mares falhas=", fails)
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
		if b.get("nome") == nome and (melhor == null or b.global_position.distance_to(perto) < melhor.global_position.distance_to(perto)):
			melhor = b
	return melhor

func _chegada() -> void:
	await _por(Vector2(39150, 930))
	Input.action_press("move_up")
	await _quadros(4)
	Input.action_release("move_up")
	await _quadros(90)
	ok(GameState.area() == "mares", "a descida da Mata leva ao Manguezal das mares")
	ok(p.is_on_floor() and p.global_position.x < 600, "chega na Barra (%s)" % p.global_position)

func _mestra() -> void:
	await _por(Vector2(9300, 1070), 60)
	ok(not p.nado.ativo(), "sem o Mergulho a agua funda devolve")
	await _por(Vector2(8820, 930), 30)
	var t := 0
	while not GameState.data["mergulho"] and t < 900:
		await _quadros(1)
		t += 1
	ok(GameState.data["mergulho"], "a Gota-mestra da o Mergulho")
	get_tree().paused = false
	await _quadros(30)
	get_tree().paused = false

func _bolhas() -> void:
	await _por(Vector2(9000, 2700), 20)
	ok(p.nado.ativo(), "nada no Fundo claro")
	p.nado.folego = 3.0
	await _por(Vector2(9350, 2080), 6)
	ok(p.nado.folego > 10.0, "a bolsa de ar enche o folego (%.1f)" % p.nado.folego)
	p.nado.folego = 3.0
	await _quadros(20)
	ok(p.nado.folego < 4.0, "gasta, ela demora a voltar")
	p.nado.folego = 12.0

func _bichos() -> void:
	var m = _bicho("medusa", Vector2(9960, 1700))
	p._invuln = 0.0
	p._protegida.clear()
	await _por(m.global_position, 12)
	ok(p.light < p.max_light, "agua-viva fere quem encosta")
	m._ao_assobio(0.0)
	await _quadros(60)
	ok(m.murcha() and not m.pode_ferir(), "Assobio: ela murcha e desce")
	var o = _bicho("ostra", Vector2(9700, 3118))
	o._ao_assobio(0.0)
	await _quadros(2)
	ok(get_tree().get_nodes_in_group("bolhas_ar").any(func(b): return not b.fixa), "Assobio: a ostra solta uma bolha de ar")
	p._invuln = 999.0
	var r = _bicho("moreia", Vector2(12640, 2640))
	await _por(Vector2(12850, 2640), 10)
	var viu := {}
	for i in 150:
		p.global_position = Vector2(12850, 2640)
		await _quadros(1)
		viu[r.estado()] = true
		if r.estado() == "recolhe":
			break
	ok(viu.has("aviso") and viu.has("bote") and r.estado() == "recolhe", "moreia avisa, da o bote e recolhe (%s)" % [viu.keys()])
	ok(r.pode_levar_bicada() and not r.pode_ferir(), "recolhendo, leva bicada e nao fere")
	r._ao_assobio(0.0)
	ok(r.estado() == "some", "Assobio: ela some no buraco")

func _mare() -> void:
	var ag = null
	for a in get_tree().get_nodes_in_group("agua_funda"):
		if not a.mare.is_empty():
			ag = a
	ok(ag != null, "o salao tem mare")
	var menor := INF
	var maior := -INF
	Engine.time_scale = 3.0
	for i in 60 * 29:
		await _quadros(1)
		menor = minf(menor, ag.position.y)
		maior = maxf(maior, ag.position.y)
	ok(absf(menor - ag.mare[0]) < 2.0 and absf(maior - ag.mare[1]) < 2.0, "a mare vai de %d a %d" % [menor, maior])
	Engine.time_scale = 1.0
	ok(absf(ag.position.y + ag.tamanho.y - ag.base_fixa) < 2.0, "o fundo da agua nao sai do lugar")

func _iara() -> void:
	GameState.set_checkpoint("pouso_n8", Vector2(27500, 1570))
	var luta = game.nivel.get_node("IaraLuta")
	await _por(Vector2(28500, 1570))
	ok(luta.estado == "fase1" and luta._muros.size() == 2, "a luta comeca ao entrar na praia")
	# errar nao conta
	var n: int = await _vez(luta)
	ok(n == 2, "ela canta 2 notas (%d)" % n)
	p.assobiou.emit()
	await _quadros(10)
	p.assobiou.emit()
	await _quadros(4)
	ok(not luta._vez and luta.acertos == 0, "fora do ritmo nao conta")
	for fase in ["fase1", "fase2"]:
		for i in 3:
			n = await _vez(luta)
			ok(luta.estado == fase and n == luta.NOTAS[fase][i], "%s, resposta %d: %d notas" % [fase, i + 1, n])
			if fase == "fase2" and i == 0:
				ok(absf(luta._agua.position.y - luta._alta) < 2.0 and p.nado.ativo(), "a mare cobre a praia e a Lume nada")
			await _responder(luta, n)
	ok(luta.estado == "final", "seis respostas levam ao final (%s)" % luta.estado)
	var t := 0
	while not GameState.data["mares_curada"] and t < 1800:
		if t % 30 == 0:
			p.assobiou.emit()
		await _quadros(1)
		t += 1
	ok(GameState.data["mares_curada"], "a Iara larga o canto que nao era dela")
	get_tree().paused = false
	await _quadros(60)
	ok(luta._muros.is_empty(), "a praia abre")
	ok(absf(luta._agua.position.y - luta._baixa) < 4.0, "a mare baixa")

	GameState.data["mares_curada"] = false
	game.queue_free()
	await _quadros(3)
	await _abrir_jogo()
	luta = game.nivel.get_node("IaraLuta")
	await _por(Vector2(28500, 1570))
	luta.acertos = 2
	p._morrer()
	await _quadros(70)
	ok(luta.estado == "espera" and luta._muros.size() <= 1 and not luta._vez, "morrer abre a praia e zera a luta")
	await _quadros(80)
	ok(p.global_position.distance_to(Vector2(27500, 1570)) < 140, "renasce no Pouso (%s)" % p.global_position)

func _vez(luta) -> int:
	var t := 0
	while not luta._vez and t < 2400:
		p.light = p.max_light
		await _quadros(1)
		t += 1
	return luta._alvo

func _responder(luta, n: int) -> void:
	for i in n:
		p.assobiou.emit()
		if i < n - 1:
			await _quadros(int(luta.BATIDA * 60.0))
	await _quadros(4)
